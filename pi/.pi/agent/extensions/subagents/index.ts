import {
    VERSION,
    type ExtensionAPI,
    type ExtensionContext,
} from '@earendil-works/pi-coding-agent'
import { showAgentsModal } from './src/ui/agents-modal.ts'
import type { CodexSubagentsConfig } from './src/config/config.ts'
import { loadSubagentsConfig } from './src/config/entry-config.ts'
import { assertSupportedHost } from './src/config/host-compatibility.ts'
import { SubagentCoordinator } from './src/core/coordinator.ts'
import {
    buildRootToolDefinitions,
    buildChildToolDefinitions,
} from './src/tools/extension-tools.ts'
import {
    rootEndpoint,
    SUBAGENTS_COMMUNICATION_CUSTOM_TYPE,
} from './src/core/transport.ts'
import { renderSubagentCommunication } from './src/ui/final-answer-renderer.ts'
import { resolveConfiguredMode } from './src/config/mode.ts'
import { plannedToolNames } from './src/tools/tool-specs.ts'
import {
    findLatestState,
    SUBAGENTS_STATE_CUSTOM_TYPE,
    SUBAGENTS_STATE_REQUEST_CHANNEL,
    type SubagentStateRequest,
} from './src/persistence/session-state.ts'
import { assembleRootPrompt } from './src/config/prompts.ts'
import {
    BACKGROUND_TERMINAL_SETTLED_CHANNEL,
    SUBAGENTS_DESK_CHANNEL,
    SUBAGENTS_INFO_CHANNEL,
    SUBAGENT_ACTIVITY_CHANNEL,
    REFRESH_CHANNEL,
    sanitizeSubagentActivityState,
    sanitizeSubagentsDeskState,
} from '../shared/dashboard-state.ts'
import { toSubagentsDeskState } from './src/ui/desk-projection.ts'
import type { AgentPath } from './src/domain/ids.ts'
import type { ParentExecutionSnapshot } from './src/domain/parent-snapshot.ts'
import type { SubagentLimitsSnapshot } from './src/domain/events.ts'

export { loadSubagentsConfig } from './src/config/entry-config.ts'

const ROOT_PATH = '/root' as AgentPath

const DESK_AGENT_ACTIONS = [
    'focus',
    'interrupt',
    'followup',
    'message',
    'archive',
    'unarchive',
] as const

type DeskAgentAction = (typeof DESK_AGENT_ACTIONS)[number]

function isDeskAgentAction(value: string): value is DeskAgentAction {
    return (DESK_AGENT_ACTIONS as readonly string[]).includes(value)
}

interface DeskAgentArgs {
    readonly action: DeskAgentAction
    readonly target: string
    readonly message: string
}

/** `/desk-agent <action> <path> [message]`; paths never contain spaces. */
function parseDeskAgentArgs(args: string): DeskAgentArgs | undefined {
    const match = /^(\S+)(?:\s+(\S+))?(?:\s+([\s\S]*))?$/.exec(args.trim())
    if (!match) return undefined
    const action = match[1]
    const target = match[2]
    if (!isDeskAgentAction(action) || target === undefined) return undefined
    return { action, target, message: (match[3] ?? '').trim() }
}

/** Runtime budget state; the static configured limits live in the prompt. */
function remainingLimitsLine(limits: SubagentLimitsSnapshot): string {
    if (limits.unlimited || limits.limit === undefined) return ''
    const state = limits.exhausted
        ? 'Budget exhausted; new child runs are refused.'
        : limits.warning
          ? 'Budget is near exhaustion.'
          : ''
    return `Remaining shared tree tokens: ${limits.remaining} of ${limits.limit}.${state ? ` ${state}` : ''}`
}

function reportDiagnostic(
    ctx: ExtensionContext,
    operation: string,
    error: unknown
): void {
    const reason = error instanceof Error ? error.message : String(error)
    const message = `${operation}: ${reason}`
    try {
        if (ctx.hasUI) {
            ctx.ui.notify(message, 'error')
            return
        }
    } catch {
        // A failed asynchronous operation may outlive its extension context.
    }
    console.error(`[subagents] ${message}`)
}

export default function subagentsExtension(pi: ExtensionAPI) {
    let config: CodexSubagentsConfig
    try {
        config = loadSubagentsConfig()
        if (config.enabled) assertSupportedHost(VERSION)
    } catch (error) {
        pi.on('session_start', (_event, ctx) => {
            reportDiagnostic(ctx, 'Subagents disabled', error)
        })
        return
    }
    if (!config.enabled) return

    pi.registerMessageRenderer(
        SUBAGENTS_COMMUNICATION_CUSTOM_TYPE,
        renderSubagentCommunication
    )

    let coordinator: SubagentCoordinator | undefined
    let latestCtx: ExtensionContext | undefined
    let generation = 0
    let retiring = false
    let retirement: Promise<void> | undefined
    let receiptTimer: ReturnType<typeof setTimeout> | undefined
    let publishScheduled = false
    const initialized = new WeakSet<SubagentCoordinator>()
    const checkpoints = new WeakMap<SubagentCoordinator, string>()

    const publishSubagentInfo = (manager: SubagentCoordinator): void => {
        const agents = manager.list(ROOT_PATH, undefined, {
            includeArchived: true,
        })
        const running = agents.filter(
            (agent) => agent.status === 'Running'
        ).length
        const { cost, ...promptTokens } = manager.usageTotals()
        const limits = manager.limits()
        // Only a token budget has a meaningful remaining count. A deadline or
        // request limit is static configuration already described in the prompt.
        const budget =
            limits.limit === undefined
                ? undefined
                : {
                      limit: limits.limit,
                      consumed: limits.consumed,
                      reserved: limits.reserved,
                      remaining: limits.remaining,
                      exhausted: limits.exhausted,
                      warning: limits.warning,
                      unlimited: false,
                  }
        pi.events.emit(SUBAGENTS_INFO_CHANNEL, {
            running,
            cost,
            promptTokens,
            ...(budget ? { limits: budget } : {}),
        })
        pi.events.emit(
            SUBAGENTS_DESK_CHANNEL,
            sanitizeSubagentsDeskState(
                toSubagentsDeskState(
                    agents.map((listed) => ({
                        listed,
                        record: manager.getRecordByPath(listed.path),
                    })),
                ),
            ),
        )
    }

    /** Publish the focused agent's recent activity for the GUI detail pane. */
    const publishActivity = (path: AgentPath): void => {
        const manager = coordinator
        if (!manager) return
        pi.events.emit(
            SUBAGENT_ACTIVITY_CHANNEL,
            sanitizeSubagentActivityState({
                path,
                entries: [...manager.getActivity(path)],
            }),
        )
    }

    const rootSnapshot = (): ParentExecutionSnapshot => {
        const ctx = latestCtx
        const model = ctx?.model
        if (!ctx || !model) throw new Error('Root Pi session is not ready.')
        return {
            path: ROOT_PATH,
            cwd: ctx.cwd,
            model: { provider: model.provider, id: model.id },
            thinkingLevel: ctx.thinkingLevel ?? pi.getThinkingLevel(),
            activeTools: pi.getActiveTools(),
            contextEntries: ctx.sessionManager.getBranch(),
            sessionFile: ctx.sessionManager.getSessionFile(),
            sessionId: ctx.sessionManager.getSessionId(),
        }
    }

    const getCoordinator = (): SubagentCoordinator => {
        if (retiring) {
            throw new Error(
                'The subagent team is closing. If checkpoint persistence failed, resolve the error and retry navigation or reload.'
            )
        }
        if (!coordinator) {
            const currentGeneration = generation
            const checkpointOwnedBranch = () => {
                if (
                    generation !== currentGeneration ||
                    coordinator !== manager ||
                    !latestCtx
                ) {
                    throw new Error('The checkpoint branch is detached.')
                }
                persistCheckpoint(manager, latestCtx)
            }
            const manager: SubagentCoordinator = new SubagentCoordinator({
                config,
                getRootSnapshot: rootSnapshot,
                deliveryReceipts: true,
                checkpointArchive: checkpointOwnedBranch,
                onLoaderDiagnostics: (diagnostics) => {
                    if (
                        latestCtx &&
                        generation === currentGeneration &&
                        !retiring
                    ) {
                        reportDiagnostic(
                            latestCtx,
                            'Child resource loading',
                            diagnostics.join('\n')
                        )
                    }
                },
                rootEndpoint: rootEndpoint(
                    ROOT_PATH,
                    (message, options) => {
                        if (
                            generation !== currentGeneration ||
                            coordinator !== manager ||
                            retiring
                        ) {
                            throw new Error('The recipient branch is detached.')
                        }
                        pi.sendMessage(message, options)
                    },
                    (communicationId) => {
                        if (
                            generation !== currentGeneration ||
                            coordinator !== manager ||
                            !latestCtx
                        ) {
                            return 'unknown'
                        }
                        return latestCtx.sessionManager
                            .getBranch()
                            .some(
                                (entry) =>
                                    entry.type === 'custom_message' &&
                                    entry.customType ===
                                        SUBAGENTS_COMMUNICATION_CUSTOM_TYPE &&
                                    typeof entry.details === 'object' &&
                                    entry.details !== null &&
                                    (entry.details as { id?: unknown }).id ===
                                        communicationId
                            )
                            ? 'accepted'
                            : 'absent'
                    }
                ),
                rootSessionId: () =>
                    latestCtx?.sessionManager.getSessionId() ?? 'unknown-root',
                isRootStreaming: () => {
                    const ctx = latestCtx
                    return ctx ? !ctx.isIdle() : false
                },
                rootSessionDir: () =>
                    latestCtx?.sessionManager.getSessionDir() ?? '',
                getModelRegistry: () => {
                    if (!latestCtx)
                        throw new Error('Root Pi session is not ready.')
                    return latestCtx.modelRegistry
                },
                buildTools: (caller) =>
                    buildChildToolDefinitions(manager, caller),
            })
            coordinator = manager
            manager.onDeliveryCheckpoint(checkpointOwnedBranch)
            manager.onEvent((event) => {
                if (
                    generation !== currentGeneration ||
                    coordinator !== manager
                ) {
                    return
                }
                if (
                    event._tag === 'StatusChanged' ||
                    event._tag === 'UsageUpdated' ||
                    event._tag === 'LimitsChanged'
                ) {
                    // Usage capture can also change limits. Publish both once.
                    if (!publishScheduled) {
                        publishScheduled = true
                        queueMicrotask(() => {
                            publishScheduled = false
                            if (
                                generation === currentGeneration &&
                                coordinator === manager
                            ) {
                                publishSubagentInfo(manager)
                            }
                        })
                    }
                }
                if (
                    event._tag === 'StatusChanged' ||
                    event._tag === 'ResidencyChanged' ||
                    event._tag === 'ActivityCompleted' ||
                    event._tag === 'ActivityInterrupted'
                ) {
                    persistSafely()
                }
            })
        }
        if (latestCtx && !initialized.has(coordinator)) {
            initialized.add(coordinator)
            coordinator.bindSession(
                latestCtx.sessionManager.getSessionId(),
                ROOT_PATH
            )
            const persisted = findLatestState(
                latestCtx.sessionManager.getBranch()
            )
            if (persisted) coordinator.restore(persisted)
        }
        return coordinator
    }

    const toolNames = plannedToolNames(config.waitAgentEnabled)
    for (const tool of buildRootToolDefinitions(getCoordinator)) {
        if (toolNames.includes(tool.name)) pi.registerTool(tool as never)
    }

    pi.registerCommand('agents', {
        description: 'Inspect subagents, or archive/unarchive one',
        handler: async (args, ctx) => {
            const words = args.trim().split(/\s+/).filter(Boolean)
            const action = words[0]?.toLowerCase()
            const target = words[1]
            if (action === 'archive' || action === 'unarchive') {
                if (words.length > 2) {
                    reportDiagnostic(
                        ctx,
                        'Usage',
                        new Error(`${action} takes one agent path`)
                    )
                    return
                }
                if (!target) {
                    reportDiagnostic(
                        ctx,
                        action === 'archive'
                            ? 'Usage: /agents archive <path>'
                            : 'Usage: /agents unarchive <path>',
                        new Error('a canonical agent path is required')
                    )
                    return
                }
                try {
                    const manager = getCoordinator()
                    const result =
                        action === 'archive'
                            ? await manager.archive(ROOT_PATH, target)
                            : await manager.unarchive(ROOT_PATH, target)
                    publishSubagentInfo(manager)
                    if (ctx.hasUI) {
                        ctx.ui.notify(
                            `${result.path} ${result.archived ? 'archived' : 'restored'}.`,
                            'info'
                        )
                    }
                } catch (error) {
                    reportDiagnostic(ctx, `Cannot ${action} agent`, error)
                }
                return
            }
            await showAgentsModal(getCoordinator(), ctx)
        },
    })

    if (process.env.PI_DESK === '1') {
        pi.registerCommand('desk-agent', {
            description:
                'GUI host command for subagents: focus, interrupt, followup, message, archive, unarchive',
            getArgumentCompletions: (prefix) => {
                const text = prefix
                if (!text.includes(' ')) {
                    const actions = DESK_AGENT_ACTIONS.filter((action) =>
                        action.startsWith(text)
                    ).map((action) => ({ value: action, label: action }))
                    return actions.length > 0 ? actions : null
                }
                const space = text.indexOf(' ')
                const action = text.slice(0, space)
                if (!isDeskAgentAction(action)) return null
                const rest = text.slice(space + 1)
                if (rest.includes(' ')) return null
                const manager = coordinator
                if (!manager) return null
                const items = manager
                    .list(ROOT_PATH)
                    .map((agent) => agent.path as string)
                    .filter((path) => path.startsWith(rest))
                    .map((path) => ({
                        value: `${action} ${path}`,
                        label: path,
                    }))
                return items.length > 0 ? items : null
            },
            handler: async (args, ctx) => {
                const parsed = parseDeskAgentArgs(args)
                if (!parsed) {
                    reportDiagnostic(
                        ctx,
                        'Usage: /desk-agent focus|interrupt|followup|message|archive|unarchive <path> [message]',
                        new Error('invalid action or agent path')
                    )
                    return
                }
                const { action, target, message } = parsed
                if (
                    (action === 'followup' || action === 'message') &&
                    message.length === 0
                ) {
                    reportDiagnostic(
                        ctx,
                        `Usage: /desk-agent ${action} <path> <message>`,
                        new Error('a message is required')
                    )
                    return
                }
                if (
                    action !== 'followup' &&
                    action !== 'message' &&
                    message.length > 0
                ) {
                    reportDiagnostic(
                        ctx,
                        'Usage',
                        new Error(`${action} takes only an agent path`)
                    )
                    return
                }
                try {
                    const manager = getCoordinator()
                    if (action === 'focus') {
                        const record = manager.resolve(ROOT_PATH, target)
                        publishActivity(record.path)
                        return
                    }
                    if (action === 'interrupt') {
                        const status = await manager.interrupt({
                            caller: ROOT_PATH,
                            target,
                        })
                        publishSubagentInfo(manager)
                        if (ctx.hasUI) {
                            ctx.ui.notify(
                                `Interrupted ${target} (${status._tag}).`,
                                'info'
                            )
                        }
                        return
                    }
                    if (action === 'followup') {
                        await manager.followup({
                            caller: ROOT_PATH,
                            target,
                            message,
                        })
                        publishSubagentInfo(manager)
                        if (ctx.hasUI) {
                            ctx.ui.notify(`Follow-up queued for ${target}.`, 'info')
                        }
                        return
                    }
                    if (action === 'message') {
                        await manager.sendMessage({
                            caller: ROOT_PATH,
                            target,
                            message,
                        })
                        publishSubagentInfo(manager)
                        if (ctx.hasUI) {
                            ctx.ui.notify(`Message sent to ${target}.`, 'info')
                        }
                        return
                    }
                    const result =
                        action === 'archive'
                            ? await manager.archive(ROOT_PATH, target)
                            : await manager.unarchive(ROOT_PATH, target)
                    publishSubagentInfo(manager)
                    if (ctx.hasUI) {
                        ctx.ui.notify(
                            `${result.path} ${result.archived ? 'archived' : 'restored'}.`,
                            'info'
                        )
                    }
                } catch (error) {
                    reportDiagnostic(ctx, `Cannot ${action} agent`, error)
                }
            },
        })
    }

    pi.registerShortcut('alt+a', {
        description: 'Inspect subagents',
        handler: async (ctx) => {
            await showAgentsModal(getCoordinator(), ctx)
        },
    })

    const stopRefresh = pi.events.on(REFRESH_CHANNEL, () => {
        if (coordinator && latestCtx) publishSubagentInfo(coordinator)
    })
    const stopStateRequests = pi.events.on(
        SUBAGENTS_STATE_REQUEST_CHANNEL,
        (value) => {
            const request = value as Partial<SubagentStateRequest> | undefined
            if (
                !coordinator ||
                !latestCtx ||
                retiring ||
                request?.rootSessionId !==
                    latestCtx.sessionManager.getSessionId() ||
                typeof request.respond !== 'function'
            ) {
                return
            }
            request.respond(coordinator.serialize(request.rootSessionId))
        }
    )

    // A finished background terminal steers its result into this session; a
    // blocked wait_agent would hold it back until timeout, so end the wait.
    const stopTerminalSettled = pi.events.on(
        BACKGROUND_TERMINAL_SETTLED_CHANNEL,
        () => {
            if (coordinator && !retiring) coordinator.notifySteer(ROOT_PATH)
        }
    )

    pi.on('session_start', async (_event, ctx) => {
        latestCtx = ctx
        const manager = getCoordinator()
        publishSubagentInfo(manager)
        await observeReceipts(ctx)
        scheduleReceiptCheck(ctx)
    })

    pi.on('session_before_tree', async (event, ctx) => {
        if (event.signal.aborted) return { cancel: true }
        latestCtx = ctx
        try {
            await retireCoordinator(ctx)
            if (event.signal.aborted) {
                getCoordinator()
                return { cancel: true }
            }
        } catch (error) {
            reportDiagnostic(ctx, 'Cannot detach subagent team', error)
            return { cancel: true }
        }
    })

    pi.on('session_tree', async (_event, ctx) => {
        // Hosts emitting only the post-navigation event must not checkpoint
        // the abandoned team's graph into the already-selected branch.
        await retireCoordinator(ctx, false)
        latestCtx = ctx
        publishSubagentInfo(getCoordinator())
        await observeReceipts(ctx)
        scheduleReceiptCheck(ctx)
    })

    pi.on('input', (_event, ctx) => {
        latestCtx = ctx
        // Only mid-run input interrupts waits. A fresh prompt from idle would
        // otherwise leave a stale steer signal that instantly aborts the
        // run's first wait_agent with "interrupted by new input".
        if (ctx.isIdle()) return
        getCoordinator().notifySteer(
            getCoordinator().callerFromSession(
                ctx.sessionManager.getSessionId()
            )
        )
    })

    pi.on('agent_settled', async (_event, ctx) => {
        latestCtx = ctx
        await observeReceipts(ctx)
        persistSafely()
        scheduleReceiptCheck(ctx)
    })

    pi.on('tool_result', async (_event, ctx) => {
        latestCtx = ctx
        await observeReceipts(ctx)
        scheduleReceiptCheck(ctx)
    })

    pi.on('message_end', async (_event, ctx) => {
        latestCtx = ctx
        await observeReceipts(ctx)
        scheduleReceiptCheck(ctx)
    })

    pi.on('context', async (_event, ctx) => {
        latestCtx = ctx
        await observeReceipts(ctx)
    })

    pi.on('before_agent_start', (event, ctx) => {
        latestCtx = ctx
        const thinking = ctx.thinkingLevel ?? pi.getThinkingLevel()
        const fragment = assembleRootPrompt({
            config,
            mode: resolveConfiguredMode(config, thinking),
            activeSlotCount: config.maxConcurrentExecutions,
        })
        const remaining = coordinator
            ? remainingLimitsLine(coordinator.limits())
            : ''
        event.systemPromptOptions.sections.subagents = remaining
            ? `${fragment}\n\n${remaining}`
            : fragment
    })

    pi.on('session_shutdown', async (_event, ctx) => {
        stopRefresh()
        stopStateRequests()
        stopTerminalSettled()
        try {
            await retireCoordinator(ctx)
        } catch (error) {
            reportDiagnostic(ctx, 'Cannot persist closed subagent team', error)
        } finally {
            latestCtx = undefined
            pi.events.emit(SUBAGENTS_INFO_CHANNEL, { running: 0 })
            pi.events.emit(SUBAGENTS_DESK_CHANNEL, {
                running: 0,
                agents: [],
            })
        }
    })

    function persistCheckpoint(
        manager: SubagentCoordinator,
        ctx: ExtensionContext
    ): void {
        const snapshot = manager.serialize(ctx.sessionManager.getSessionId())
        const { persistedAt: _persistedAt, ...state } = snapshot
        const fingerprint = JSON.stringify(state)
        if (checkpoints.get(manager) === fingerprint) return
        try {
            pi.appendEntry(SUBAGENTS_STATE_CUSTOM_TYPE, snapshot)
            checkpoints.set(manager, fingerprint)
        } catch (error) {
            // The host may have updated its in-memory branch before writing.
            checkpoints.delete(manager)
            throw error
        }
    }

    function persistSafely(): void {
        const ctx = latestCtx
        const manager = coordinator
        if (!ctx || !manager || retiring) return
        try {
            persistCheckpoint(manager, ctx)
        } catch (error) {
            reportDiagnostic(ctx, 'Cannot checkpoint subagent team', error)
        }
    }

    async function observeReceipts(ctx: ExtensionContext): Promise<void> {
        const manager = coordinator
        if (!manager || retiring) return
        try {
            await manager.reconcileDeliveryReceipts(ROOT_PATH)
        } catch (error) {
            reportDiagnostic(ctx, 'Cannot reconcile subagent delivery', error)
        }
    }

    function scheduleReceiptCheck(ctx: ExtensionContext): void {
        if (receiptTimer || !coordinator || retiring) return
        const manager = coordinator
        const pending = manager
            .list(ROOT_PATH)
            .some((agent) =>
                manager
                    .getRecordByPath(agent.path)
                    ?.pendingCompletions?.some(
                        (completion) => completion.recipient === ROOT_PATH
                    )
            )
        if (!pending) return
        const scheduledGeneration = generation
        receiptTimer = setTimeout(() => {
            receiptTimer = undefined
            if (
                scheduledGeneration !== generation ||
                manager !== coordinator ||
                retiring
            ) {
                return
            }
            // A native terminal event precedes deferred turn processing. Only
            // an idle check on the next tick can authorize resubmission.
            let idle: boolean
            try {
                idle = ctx.isIdle()
            } catch {
                // Session.dispose can invalidate a context without emitting
                // extension shutdown. Never reuse it from a deferred check.
                return
            }
            void manager
                .reconcileDeliveryReceipts(ROOT_PATH, {
                    forceRetry: idle,
                })
                .catch((error) => {
                    reportDiagnostic(
                        ctx,
                        'Cannot retry subagent delivery',
                        error
                    )
                })
        }, 0)
        receiptTimer.unref()
    }

    async function retireCoordinator(
        ctx: ExtensionContext,
        persist = true
    ): Promise<void> {
        if (retirement) return await retirement
        const manager = coordinator
        if (!manager) return
        retiring = true
        generation += 1
        if (receiptTimer) clearTimeout(receiptTimer)
        receiptTimer = undefined
        manager.detachDelivery()
        const closing = (async () => {
            if (persist) {
                try {
                    persistCheckpoint(manager, ctx)
                } catch (error) {
                    reportDiagnostic(
                        ctx,
                        'Cannot checkpoint before shutdown',
                        error
                    )
                }
            }
            try {
                await manager.shutdown()
            } catch (error) {
                // Shutdown attempts every disposal and clears runtime handles
                // even when a child finalizer fails. Preserve the graph below.
                reportDiagnostic(ctx, 'Subagent cleanup failed', error)
            }
            if (persist) persistCheckpoint(manager, ctx)
            // A failed checkpoint keeps the fenced manager available for the
            // next retirement attempt, including its final usage and outbox.
            if (coordinator === manager) coordinator = undefined
            retiring = false
        })()
        retirement = closing
        try {
            await closing
        } finally {
            if (retirement === closing) retirement = undefined
        }
    }
}
