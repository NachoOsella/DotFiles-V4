import { ROOT_PATH } from '../domain/agent-path.ts'
import type { AgentRecord } from '../domain/agent-record.ts'
import { AgentStatus } from '../domain/agent-status.ts'
import type { AgentId, AgentPath } from '../domain/ids.ts'
import { parsePersistedState } from './session-state.ts'
import type { PersistedSubagentStateV3, PersistedTaskV3 } from './schema.ts'

/**
 * Snapshot logical identities only, never live sessions or execution state.
 * @param records Registry records; the root is omitted.
 * @param rootSessionId Root identity for records without an explicit root.
 * @param tasks Durable task assignments to persist with the identities.
 * @returns A V3 snapshot compatible with native session custom entries.
 * @throws If a child record has an invalid provider/model identity.
 */
export function serializeAgentRecords(
    records: Iterable<AgentRecord>,
    rootSessionId: string,
    tasks: Iterable<PersistedTaskV3> = []
): PersistedSubagentStateV3 {
    return {
        version: 3,
        rootSessionId,
        persistedAt: Date.now(),
        agents: [...records]
            .filter((record) => record.path !== ROOT_PATH)
            .map((record) => ({
                id: record.id,
                path: record.path,
                parentPath: record.parentPath,
                rootSessionId: record.rootSessionId ?? rootSessionId,
                sessionId: record.sessionId,
                sessionFile: record.sessionFile,
                cwd: record.cwd,
                role: record.role,
                model: parseModel(record.model),
                thinkingLevel: record.thinkingLevel,
                activeTools: record.activeTools ?? [],
                status: record.status._tag,
                statusMessage: checkpointPreview(terminalMessage(record.status)),
                createdAt: record.createdAt,
                lastActivityAt: record.lastActivityAt,
                runSequence: record.runSequence ?? 0,
                lastDeliveredRunSequence: record.lastDeliveredRunSequence,
                pendingCompletions: record.pendingCompletions,
                limitReached: record.limitReached,
                blocked: record.blocked,
                task: checkpointPreview(record.task),
                usage: record.usage,
                ...(archivedAtOf(record) !== undefined
                    ? { archivedAt: archivedAtOf(record) }
                    : {}),
            })),
        tasks: [...tasks].map((task) => ({
            id: task.id,
            agentPath: task.agentPath,
            objective: task.objective,
            kind: task.kind,
            submittedBy: task.submittedBy,
            communicationId: task.communicationId,
            ...(task.runSequence !== undefined
                ? { runSequence: task.runSequence }
                : {}),
            status: task.status,
            createdAt: task.createdAt,
            ...(task.completedAt !== undefined
                ? { completedAt: task.completedAt }
                : {}),
            ...(task.resultRef !== undefined
                ? { resultRef: task.resultRef }
                : {}),
        })),
    }
}

/**
 * Normalize saved data into unloaded, non-running records.
 * @param value A saved V2 snapshot, possibly malformed.
 * @param rootSessionId Active root, or 'unknown-root' before root discovery.
 * @returns Recovered identities, or an empty array for unusable/foreign data.
 */
export function restoreAgentRecords(
    value: unknown,
    rootSessionId: string
): AgentRecord[] {
    const state = parsePersistedState(value)
    if (
        !state ||
        (rootSessionId !== 'unknown-root' &&
            state.rootSessionId !== rootSessionId)
    ) {
        return []
    }
    return state.agents.map((persisted) => ({
        id: persisted.id as AgentId,
        path: persisted.path as AgentPath,
        parentId: null,
        parentPath: persisted.parentPath as AgentPath | null,
        rootSessionId: persisted.rootSessionId,
        sessionId: persisted.sessionId,
        sessionFile: persisted.sessionFile,
        cwd: persisted.cwd,
        role: persisted.role,
        model: `${persisted.model.provider}/${persisted.model.id}`,
        thinkingLevel: persisted.thinkingLevel,
        activeTools: persisted.activeTools,
        status: restoredStatus(
            persisted.status,
            persisted.statusMessage ??
                (persisted.status === 'Completed' ? persisted.lastResult : undefined)
        ),
        residency: 'unloaded',
        createdAt: persisted.createdAt,
        lastActivityAt: persisted.lastActivityAt,
        runSequence: persisted.runSequence,
        lastDeliveredRunSequence: persisted.lastDeliveredRunSequence,
        pendingCompletions: persisted.pendingCompletions,
        limitReached: persisted.limitReached,
        blocked: persisted.blocked,
        task: persisted.task,
        usage: persisted.usage,
        ...(persisted.archivedAt !== undefined
            ? { archivedAt: persisted.archivedAt }
            : {}),
    }))
}

/**
 * Restore durable task assignments alongside records.
 * @param value A saved V2 or V3 snapshot, possibly malformed.
 * @param rootSessionId Active root, or 'unknown-root' before root discovery.
 * @returns Recovered tasks, or an empty array for unusable/foreign data.
 */
export function restoreAgentTasks(
    value: unknown,
    rootSessionId: string
): PersistedTaskV3[] {
    const state = parsePersistedState(value)
    if (
        !state ||
        (rootSessionId !== 'unknown-root' &&
            state.rootSessionId !== rootSessionId)
    ) {
        return []
    }
    return [...state.tasks]
}

function archivedAtOf(record: AgentRecord): number | undefined {
    const value = (record as { archivedAt?: unknown }).archivedAt
    return typeof value === 'number' && Number.isFinite(value) && value >= 0
        ? value
        : undefined
}

const CHECKPOINT_PREVIEW_CHARS = 1200

function checkpointPreview(value: string | undefined): string | undefined {
    if (value === undefined || value.length <= CHECKPOINT_PREVIEW_CHARS)
        return value
    const prefix = value
        .slice(0, CHECKPOINT_PREVIEW_CHARS - 1)
        .replace(/[\ud800-\udbff]$/, '')
    return `${prefix}…`
}

function terminalMessage(status: AgentStatus): string | undefined {
    if (status._tag === 'Completed') return status.message ?? undefined
    if (status._tag === 'Errored') return status.error
    return undefined
}

function restoredStatus(tag: string, message?: string): AgentStatus {
    switch (tag) {
        case 'Completed':
            return AgentStatus.completed(message ?? null)
        case 'Errored':
            return AgentStatus.errored(message ?? 'unknown error')
        case 'Interrupted':
        case 'Running':
            return AgentStatus.interrupted()
        case 'Shutdown':
            return AgentStatus.shutdown()
        case 'NotFound':
            return AgentStatus.notFound()
        default:
            return AgentStatus.pendingInit()
    }
}

function parseModel(value: string): { provider: string; id: string } {
    const separator = value.indexOf('/')
    if (separator <= 0 || separator === value.length - 1) {
        throw new Error(`Invalid model identity "${value}".`)
    }
    return {
        provider: value.slice(0, separator),
        id: value.slice(separator + 1),
    }
}
