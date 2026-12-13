/**
 * Collaboration tool adapters. Shared by the root extension registration
 * and by child SDK sessions (recursive spawn). No orchestration lives
 * here; every handler delegates to SubagentCoordinator.
 */

import { Text } from '@earendil-works/pi-tui'
import type { Static } from 'typebox'
import type {
    AgentToolResult,
    Theme,
    ToolDefinition,
} from '@earendil-works/pi-coding-agent'
import type { AgentPath } from '../domain/ids.ts'
import type { ToolCallId } from '../domain/ids.ts'
import type { SubagentCoordinator } from '../core/coordinator.ts'
import {
    COLLABORATION_NAMESPACE,
    DeliveryOutput,
    FollowupTaskParams,
    InterruptAgentOutput,
    InterruptAgentParams,
    ListAgentsOutput,
    ListAgentsParams,
    SendMessageParams,
    SpawnAgentOutput,
    WaitAgentOutput,
    buildSpawnAgentParams,
    TOOL_FOLLOWUP_TASK,
    TOOL_INTERRUPT_AGENT,
    TOOL_LIST_AGENTS,
    TOOL_SEND_MESSAGE,
    TOOL_SPAWN_AGENT,
    TOOL_WAIT_AGENT,
    buildWaitAgentParams,
} from './tool-specs.ts'
import { COLLABORATION_TOOL_PROMPTS } from '../config/prompts.ts'

type WaitAgentInput = Static<ReturnType<typeof buildWaitAgentParams>>
type ListAgentsInput = Static<typeof ListAgentsParams>

/** Namespace shared by the whole collaboration tool family. */
const collaborationNamespace = {
    name: COLLABORATION_NAMESPACE,
    description: 'Subagent collaboration tools rooted at /root.',
    instructions:
        'One agent tree is rooted at /root. Spawn bounded tasks ' +
        'asynchronously, prefer canonical /root/... paths, coordinate ' +
        'through send_message and followup_task, and keep small work local.',
} as const

/**
 * MCP-style hints. Reads observe the tree; additive calls queue or spawn
 * work.
 */
const readOnlyHints: NonNullable<ToolDefinition['annotations']> = {
    readOnlyHint: true,
    destructiveHint: false,
    idempotentHint: true,
    openWorldHint: false,
}

const additiveHints: NonNullable<ToolDefinition['annotations']> = {
    readOnlyHint: false,
    destructiveHint: false,
    idempotentHint: false,
    openWorldHint: false,
}

/** Interrupting discards a running turn, so it is the destructive one. */
const interruptHints: NonNullable<ToolDefinition['annotations']> = {
    readOnlyHint: false,
    destructiveHint: true,
    idempotentHint: true,
    openWorldHint: false,
}

export interface ToolContextLike {
    readonly sessionManager: {
        getSessionId: () => string
    }
    readonly cwd: string
}

/**
 * Model-facing JSON text plus the same payload as `structuredContent`, so direct
 * calls and codemode scripts read one shape. Call sites build JSON values only;
 * the helper owns the single cast to the structured-content type.
 */
function structuredResult<T extends Record<string, unknown>>(
    details: T
): AgentToolResult<T> {
    return {
        content: [
            {
                type: 'text' as const,
                text: JSON.stringify(details),
            },
        ],
        details,
        structuredContent:
            details as unknown as AgentToolResult<T>['structuredContent'],
    }
}

/** Live manager source so root tools survive coordinator replacement. */
export type CollaborationManagerSource =
    SubagentCoordinator | (() => SubagentCoordinator)

function resolveManager(
    source: CollaborationManagerSource
): SubagentCoordinator {
    return typeof source === 'function' ? source() : source
}

function callerOf(
    manager: SubagentCoordinator,
    ctx: ToolContextLike | undefined
): AgentPath {
    const sessionId = ctx?.sessionManager.getSessionId()
    // A missing context is a host/test path with no identity to verify. A
    // present session id must resolve; callerFromSession fails closed there.
    if (sessionId === undefined) return '/root' as AgentPath
    return manager.callerFromSession(sessionId)
}

export function buildToolHandlers() {
    return {
        async spawn(
            manager: SubagentCoordinator,
            caller: AgentPath,
            params: {
                message: string
                task_name: string
                agent_type?: string
                model?: string
                reasoning_effort?: string
                fork_turns?: string
            },
            _ctx: ToolContextLike | undefined,
            toolCallId: string
        ) {
            const result = await manager.spawn({
                caller,
                taskName: params.task_name,
                message: params.message,
                forkTurns: params.fork_turns,
                agentType: params.agent_type,
                model: params.model,
                reasoningEffort: params.reasoning_effort,
                callId: toolCallId as ToolCallId,
            })
            if (manager.getConfig().hideSpawnAgentMetadata) {
                return structuredResult({
                    task_name: result.path,
                    task_id: result.taskId,
                })
            }
            const record = manager.getRecordByPath(result.path)
            return structuredResult({
                task_name: result.path,
                ...(record?.role ? { agent_type: record.role } : {}),
                ...(record ? { model: record.model } : {}),
                ...(record?.thinkingLevel
                    ? { thinking_level: record.thinkingLevel }
                    : {}),
                ...(params.fork_turns ? { fork_turns: params.fork_turns } : {}),
                task_id: result.taskId,
            })
        },
        async send(
            manager: SubagentCoordinator,
            caller: AgentPath,
            params: { target: string; message: string },
            toolCallId: string
        ) {
            await manager.sendMessage({
                caller,
                target: params.target,
                message: params.message,
                callId: toolCallId as ToolCallId,
            })
            return structuredResult({ delivered: true })
        },
        async followup(
            manager: SubagentCoordinator,
            caller: AgentPath,
            params: { target: string; message: string },
            toolCallId: string
        ) {
            const result = await manager.followup({
                caller,
                target: params.target,
                message: params.message,
                callId: toolCallId as ToolCallId,
            })
            return structuredResult({
                delivered: true,
                task_id: result.taskId,
            })
        },
        async wait(
            manager: SubagentCoordinator,
            caller: AgentPath,
            params: WaitAgentInput,
            signal?: AbortSignal
        ) {
            const result = await manager.wait({
                caller,
                target: params.target,
                taskId: params.task_id,
                timeoutMs: params.timeout_ms,
                signal,
            })
            const target = result.target
            return structuredResult({
                message: result.message,
                timed_out: result.timedOut,
                ...(result.wakeReason === undefined
                    ? {}
                    : { wake_reason: result.wakeReason }),
                ...(target
                    ? {
                          target: {
                              agent_name: target.path,
                              agent_status: target.status,
                              settled: target.settled,
                              task_id: target.taskId,
                              task_status: target.taskStatus,
                              task_ids: target.taskIds,
                              run_sequence: target.runSequence,
                              result_ref: target.resultRef,
                          },
                      }
                    : {}),
            })
        },
        async interrupt(
            manager: SubagentCoordinator,
            caller: AgentPath,
            params: { target: string },
            toolCallId: string
        ) {
            const status = await manager.interrupt({
                caller,
                target: params.target,
                callId: toolCallId as ToolCallId,
            })
            return structuredResult({ status: status._tag })
        },
        list(
            manager: SubagentCoordinator,
            caller: AgentPath,
            params: ListAgentsInput
        ) {
            const agents = manager.list(caller, params.path_prefix, {
                includeArchived: params.include_archived === true,
            })
            return structuredResult({
                agents: agents.map((agent) => ({
                    agent_name: agent.path,
                    agent_status: agent.status,
                    residency: agent.residency,
                    role: agent.role,
                    model: agent.model,
                    thinking_level: manager.getRecordByPath(agent.path)
                        ?.thinkingLevel,
                    parent_path: agent.parentPath,
                    has_pending_mail: agent.hasPendingMail,
                    ...(agent.hasPendingActivity === undefined
                        ? {}
                        : { has_pending_activity: agent.hasPendingActivity }),
                    ...(agent.blockedReason === undefined
                        ? {}
                        : { blocked_reason: agent.blockedReason }),
                    ...(agent.archived === undefined
                        ? {}
                        : { archived: agent.archived }),
                    ...(agent.currentTask === undefined
                        ? {}
                        : {
                              current_task: {
                                  task_id: agent.currentTask.id,
                                  kind: agent.currentTask.kind,
                                  status: agent.currentTask.status,
                                  ...(params.include_task_details
                                      ? { objective: agent.currentTask.objective }
                                      : {}),
                                  ...(agent.currentTask.runSequence ===
                                  undefined
                                      ? {}
                                      : {
                                            run_sequence:
                                                agent.currentTask.runSequence,
                                        }),
                              },
                          }),
                    running: agent.running,
                    waiting: agent.waiting,
                })),
            })
        },
    }
}

/** How a collaboration tool family is wired for its host session. */
export interface CollaborationToolOptions {
    /** Resolves the calling agent with the manager active for this call. */
    readonly resolveCaller: (
        manager: SubagentCoordinator,
        ctx: ToolContextLike | undefined
    ) => AgentPath
    /** Root tools render their calls and results in the transcript. */
    readonly renderers?: boolean
}

/** Collaboration tools for pi.registerTool or an SDK child session. */
export function buildToolDefinitions(
    managerSource: CollaborationManagerSource,
    options: CollaborationToolOptions
): ToolDefinition[] {
    const handlers = buildToolHandlers()
    // Schemas are built once from the manager active at registration. Root
    // handlers resolve the current manager per call so branch replacement does
    // not require re-registering tools.
    const config = resolveManager(managerSource).getConfig()
    const spawnAgentParams = buildSpawnAgentParams(config)
    const waitAgentParams = buildWaitAgentParams(config)
    const resolveCaller = options.resolveCaller
    const renderers = options.renderers === true

    /** Pi's theme type, aliased to keep the renderer signatures short. */
    type ThemeLike = Theme

    interface RenderContext {
        args?: unknown
    }

    interface RenderOptions {
        expanded?: boolean
        isPartial?: boolean
        isError?: boolean
    }

    interface RenderResultValue {
        content?: ReadonlyArray<{ type: string; text?: string }>
        details?: unknown
    }

    const asRecord = (value: unknown): Record<string, unknown> =>
        value && typeof value === 'object'
            ? (value as Record<string, unknown>)
            : {}

    const oneLine = (value: unknown, max: number): string => {
        const text = String(value ?? '')
            .replace(/\s+/g, ' ')
            .trim()
        return text.length > max ? `${text.slice(0, max)}…` : text
    }

    const shortName = (path: unknown): string => {
        const text = String(path ?? '')
        const idx = text.lastIndexOf('/')
        return idx >= 0 ? text.slice(idx + 1) : text
    }

    const shortModel = (model: unknown): string => {
        const text = String(model ?? '')
        const idx = text.lastIndexOf('/')
        return idx >= 0 ? text.slice(idx + 1) : text
    }

    const statusGlyph = (status: unknown, theme: ThemeLike): string => {
        switch (status) {
            case 'Running':
                return theme.fg('accent', '●')
            case 'Completed':
                return theme.fg('success', '✓')
            case 'Errored':
                return theme.fg('error', '!')
            case 'Interrupted':
                return theme.fg('warning', '◐')
            default:
                return theme.fg('dim', '○')
        }
    }

    const errorText = (
        result: RenderResultValue,
        theme: ThemeLike
    ): string | null => {
        const content = result.content
            ?.map((part) => String(part?.text ?? ''))
            .join(' ')
            .trim()
        return content ? theme.fg('error', oneLine(content, 160)) : null
    }

    const renderSpawnCall = (args: unknown, theme: ThemeLike) => {
        const params = asRecord(args)
        const head = `${theme.fg('toolTitle', theme.bold('spawn_agent '))}${theme.fg('accent', theme.bold(String(params.task_name ?? '')))}`
        const meta = [
            params.agent_type ? String(params.agent_type) : '',
            params.model ? shortModel(params.model) : '',
            params.reasoning_effort
                ? `reasoning:${params.reasoning_effort}`
                : '',
            params.fork_turns ? `fork:${params.fork_turns}` : '',
        ]
            .filter(Boolean)
            .join(' · ')
        const preview = oneLine(params.message, 90)
        const lines = meta ? [head, theme.fg('dim', `  ${meta}`)] : [head]
        if (preview) lines.push(theme.fg('muted', `  “${preview}”`))
        return new Text(lines.join('\n'), 0, 0)
    }

    const renderSpawnResult = (
        result: RenderResultValue,
        options: RenderOptions,
        theme: ThemeLike,
        context: RenderContext
    ) => {
        if (options.isPartial)
            return new Text(theme.fg('dim', '◌ spawning…'), 0, 0)
        if (options.isError)
            return new Text(
                errorText(result, theme) ?? theme.fg('error', 'spawn failed'),
                0,
                0
            )
        const details = asRecord(result.details)
        const params = asRecord(context.args)
        const head = `${theme.fg('success', '✓')} ${details.task_name ? String(details.task_name) : oneLine(params.task_name, 60)}`
        if (!options.expanded) return new Text(head, 0, 0)
        const meta = [
            details.agent_type ? `type:${details.agent_type}` : '',
            details.model ? shortModel(details.model) : '',
            details.thinking_level ? `thinking:${details.thinking_level}` : '',
            details.fork_turns ? `fork:${details.fork_turns}` : '',
        ]
            .filter(Boolean)
            .join(' · ')
        return new Text(
            [
                head,
                meta ? theme.fg('dim', `  ${meta}`) : '',
                theme.fg('dim', '  inspect with /agents'),
            ]
                .filter(Boolean)
                .join('\n'),
            0,
            0
        )
    }

    const renderMessageCall =
        (title: string) => (args: unknown, theme: ThemeLike) => {
            const params = asRecord(args)
            const head = `${theme.fg('toolTitle', theme.bold(`${title} `))}${theme.fg('accent', oneLine(params.target, 48))}`
            const preview = oneLine(params.message, 90)
            return new Text(
                preview
                    ? `${head}\n${theme.fg('muted', `  “${preview}”`)}`
                    : head,
                0,
                0
            )
        }

    const renderMessageResult = (
        result: RenderResultValue,
        options: RenderOptions,
        theme: ThemeLike,
        context: RenderContext
    ) => {
        if (options.isPartial)
            return new Text(theme.fg('dim', '◌ delivering…'), 0, 0)
        if (options.isError)
            return new Text(
                errorText(result, theme) ??
                    theme.fg('error', 'delivery failed'),
                0,
                0
            )
        const target = oneLine(asRecord(context.args).target, 48)
        return new Text(
            `${theme.fg('success', '✓ delivered')} ${theme.fg('dim', `→ ${target}`)}`,
            0,
            0
        )
    }

    const formatTimeout = (timeoutMs: unknown): string => {
        if (typeof timeoutMs !== 'number' || !Number.isFinite(timeoutMs))
            return 'default timeout'
        return timeoutMs >= 1000
            ? `${Math.round(timeoutMs / 1000)}s`
            : `${timeoutMs}ms`
    }

    const renderWaitResult = (
        result: RenderResultValue,
        options: RenderOptions,
        theme: ThemeLike,
        context: RenderContext
    ) => {
        if (options.isPartial)
            return new Text(theme.fg('dim', '◌ waiting for agents…'), 0, 0)
        if (options.isError)
            return new Text(
                errorText(result, theme) ?? theme.fg('error', 'wait failed'),
                0,
                0
            )
        const details = asRecord(result.details)
        const message = String(details.message ?? '')
        const after = formatTimeout(asRecord(context.args).timeout_ms)
        if (details.timed_out)
            return new Text(
                `${theme.fg('warning', '○ timed out')} ${theme.fg('dim', `· ${after}`)}`,
                0,
                0
            )
        if (/interrupted/i.test(message)) {
            const note = message.replace(/^[^.]*\.\s*/, '')
            const head = `${theme.fg('warning', '◐ interrupted')} ${theme.fg('dim', 'by new input')}`
            return new Text(
                note && note !== message
                    ? `${head}\n${theme.fg('dim', `  ${oneLine(note, 120)}`)}`
                    : head,
                0,
                0
            )
        }
        if (details.wake_reason === 'target') {
            const target = asRecord(details.target)
            const status = target.task_status ?? target.agent_status
            return new Text(
                `${shortName(target.agent_name)} ${String(status ?? '')}`.trim(),
                0,
                0
            )
        }
        const note = message.replace(/^Wait completed\.\s*/, '')
        const head = theme.fg('success', '✓ activity')
        return new Text(
            note && note !== message
                ? `${head}\n${theme.fg('dim', `  ${oneLine(note, 120)}`)}`
                : head,
            0,
            0
        )
    }

    const renderInterruptResult = (
        result: RenderResultValue,
        options: RenderOptions,
        theme: ThemeLike,
        context: RenderContext
    ) => {
        if (options.isPartial)
            return new Text(theme.fg('dim', '◌ interrupting…'), 0, 0)
        if (options.isError)
            return new Text(
                errorText(result, theme) ??
                    theme.fg('error', 'interrupt failed'),
                0,
                0
            )
        const details = asRecord(result.details)
        const target = oneLine(asRecord(context.args).target, 48)
        const status = String(details.status ?? '')
        return new Text(
            `${theme.fg('warning', '■ interrupt')} ${theme.fg('accent', target)} ${theme.fg('dim', `· now ${status || 'unknown'}`)}`,
            0,
            0
        )
    }

    const renderListResult = (
        result: RenderResultValue,
        options: RenderOptions,
        theme: ThemeLike
    ) => {
        if (options.isPartial)
            return new Text(theme.fg('dim', '◌ listing agents…'), 0, 0)
        if (options.isError)
            return new Text(
                errorText(result, theme) ?? theme.fg('error', 'list failed'),
                0,
                0
            )
        const agents = asRecord(result.details).agents
        const rows = Array.isArray(agents) ? agents : []
        const head = theme.fg(
            'muted',
            `${rows.length} agent${rows.length === 1 ? '' : 's'}`
        )
        if (rows.length === 0) return new Text(head, 0, 0)
        const lines = rows.map((entry) => {
            const agent = asRecord(entry)
            const name = theme.fg('accent', oneLine(agent.agent_name, 40))
            const status = String(agent.agent_status ?? '')
            const extra = options.expanded
                ? [
                      agent.role ? String(agent.role) : '',
                      agent.model ? shortModel(agent.model) : '',
                      agent.thinking_level
                          ? `thinking:${agent.thinking_level}`
                          : '',
                      agent.residency ? String(agent.residency) : '',
                  ]
                      .filter(Boolean)
                      .join(' · ')
                : [
                      agent.thinking_level
                          ? `thinking:${agent.thinking_level}`
                          : '',
                      String(agent.residency ?? ''),
                  ]
                      .filter(Boolean)
                      .join(' · ')
            const meta = extra ? theme.fg('dim', ` · ${extra}`) : ''
            const mail = agent.has_pending_mail ? theme.fg('warning', ' ✉') : ''
            return `${statusGlyph(status, theme)} ${name}${mail} ${theme.fg('dim', status)}${meta}`
        })
        return new Text(`${head}\n${lines.join('\n')}`, 0, 0)
    }

    const renderWaitCall = (args: unknown, theme: ThemeLike) =>
        new Text(
            `${theme.fg('toolTitle', theme.bold('wait_agent '))}${theme.fg('muted', formatTimeout(asRecord(args).timeout_ms))}`,
            0,
            0
        )

    const renderInterruptCall = (args: unknown, theme: ThemeLike) =>
        new Text(
            `${theme.fg('toolTitle', theme.bold('interrupt_agent '))}${theme.fg('accent', oneLine(asRecord(args).target, 48))}`,
            0,
            0
        )

    const renderListCall = (args: unknown, theme: ThemeLike) => {
        const prefix = oneLine(asRecord(args).path_prefix, 40)
        const head = theme.fg('toolTitle', theme.bold('list_agents'))
        return new Text(
            prefix
                ? `${head} ${theme.fg('muted', `prefix “${prefix}”`)}`
                : head,
            0,
            0
        )
    }

    const tools: ToolDefinition[] = [
        {
            name: TOOL_SPAWN_AGENT,
            label: 'Spawn Agent',
            ...COLLABORATION_TOOL_PROMPTS.spawn_agent,
            exposure: 'direct',
            namespace: collaborationNamespace,
            annotations: additiveHints,
            parameters: spawnAgentParams,
            async execute(
                toolCallId: string,
                params: {
                    message: string
                    task_name: string
                    agent_type?: string
                    model?: string
                    reasoning_effort?: string
                    fork_turns?: string
                },
                _signal: AbortSignal | undefined,
                _onUpdate: undefined,
                ctx: ToolContextLike
            ) {
                const manager = resolveManager(managerSource)
                return handlers.spawn(
                    manager,
                    resolveCaller(manager, ctx),
                    params,
                    ctx,
                    toolCallId
                )
            },
            outputSchema: SpawnAgentOutput,
            ...(renderers
                ? {
                      renderCall: renderSpawnCall,
                      renderResult: renderSpawnResult,
                  }
                : {}),
        },
        {
            name: TOOL_SEND_MESSAGE,
            label: 'Send Message',
            ...COLLABORATION_TOOL_PROMPTS.send_message,
            exposure: 'direct',
            namespace: collaborationNamespace,
            annotations: additiveHints,
            parameters: SendMessageParams,
            async execute(
                toolCallId: string,
                params: { target: string; message: string },
                _signal: AbortSignal | undefined,
                _onUpdate: undefined,
                ctx: ToolContextLike
            ) {
                const manager = resolveManager(managerSource)
                return handlers.send(
                    manager,
                    resolveCaller(manager, ctx),
                    params,
                    toolCallId
                )
            },
            outputSchema: DeliveryOutput,
            ...(renderers
                ? {
                      renderCall: renderMessageCall('send_message'),
                      renderResult: renderMessageResult,
                  }
                : {}),
        },
        {
            name: TOOL_FOLLOWUP_TASK,
            label: 'Followup Task',
            ...COLLABORATION_TOOL_PROMPTS.followup_task,
            exposure: 'direct',
            namespace: collaborationNamespace,
            annotations: additiveHints,
            parameters: FollowupTaskParams,
            async execute(
                toolCallId: string,
                params: { target: string; message: string },
                _signal: AbortSignal | undefined,
                _onUpdate: undefined,
                ctx: ToolContextLike
            ) {
                const manager = resolveManager(managerSource)
                return handlers.followup(
                    manager,
                    resolveCaller(manager, ctx),
                    params,
                    toolCallId
                )
            },
            outputSchema: DeliveryOutput,
            ...(renderers
                ? {
                      renderCall: renderMessageCall('followup_task'),
                      renderResult: renderMessageResult,
                  }
                : {}),
        },
        {
            name: TOOL_WAIT_AGENT,
            label: 'Wait Agent',
            ...COLLABORATION_TOOL_PROMPTS.wait_agent,
            exposure: 'direct',
            namespace: collaborationNamespace,
            annotations: readOnlyHints,
            parameters: waitAgentParams,
            outputSchema: WaitAgentOutput,
            async execute(
                _toolCallId: string,
                params: WaitAgentInput,
                signal: AbortSignal | undefined,
                _onUpdate: undefined,
                ctx: ToolContextLike
            ) {
                const manager = resolveManager(managerSource)
                return handlers.wait(
                    manager,
                    resolveCaller(manager, ctx),
                    params,
                    signal
                )
            },
            ...(renderers
                ? {
                      renderCall: renderWaitCall,
                      renderResult: renderWaitResult,
                  }
                : {}),
        },
        {
            name: TOOL_INTERRUPT_AGENT,
            label: 'Interrupt Agent',
            ...COLLABORATION_TOOL_PROMPTS.interrupt_agent,
            exposure: 'direct',
            namespace: collaborationNamespace,
            annotations: interruptHints,
            parameters: InterruptAgentParams,
            async execute(
                toolCallId: string,
                params: { target: string },
                _signal: AbortSignal | undefined,
                _onUpdate: undefined,
                ctx: ToolContextLike
            ) {
                const manager = resolveManager(managerSource)
                return handlers.interrupt(
                    manager,
                    resolveCaller(manager, ctx),
                    params,
                    toolCallId
                )
            },
            outputSchema: InterruptAgentOutput,
            ...(renderers
                ? {
                      renderCall: renderInterruptCall,
                      renderResult: renderInterruptResult,
                  }
                : {}),
        },
        {
            name: TOOL_LIST_AGENTS,
            label: 'List Agents',
            ...COLLABORATION_TOOL_PROMPTS.list_agents,
            exposure: 'direct',
            namespace: collaborationNamespace,
            annotations: readOnlyHints,
            parameters: ListAgentsParams,
            async execute(
                _toolCallId: string,
                params: ListAgentsInput,
                _signal: AbortSignal | undefined,
                _onUpdate: undefined,
                ctx: ToolContextLike
            ) {
                const manager = resolveManager(managerSource)
                return handlers.list(
                    manager,
                    resolveCaller(manager, ctx),
                    params
                )
            },
            outputSchema: ListAgentsOutput,
            ...(renderers
                ? { renderCall: renderListCall, renderResult: renderListResult }
                : {}),
        },
    ]
    return config.waitAgentEnabled
        ? tools
        : tools.filter((tool) => tool.name !== TOOL_WAIT_AGENT)
}

/** Root tool definitions for pi.registerTool (caller from the session). */
export function buildRootToolDefinitions(manager: CollaborationManagerSource) {
    return buildToolDefinitions(manager, {
        resolveCaller: (current, ctx) => callerOf(current, ctx),
        renderers: true,
    })
}

/** Child SDK tools with a fixed caller (recursive spawn support). */
export function buildChildToolDefinitions(
    manager: SubagentCoordinator,
    caller: AgentPath
) {
    return buildToolDefinitions(manager, { resolveCaller: () => caller })
}
