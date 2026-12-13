/**
 * Compact per-agent projection for the GUI's Agents tab.
 *
 * The full `serialize()` snapshot is an internal persistence format: it
 * carries task history and the delivery outbox. The host only needs
 * enough to draw the tree, the status row and the task preview, so this module
 * maps logical records onto the small `dashboard:subagents-desk` contract.
 */

import type {
    SubagentDeskAgent,
    SubagentsDeskState,
} from '../../../shared/dashboard-state.ts'
import type { AgentRecord } from '../domain/agent-record.ts'
import type { ListedAgent } from '../core/coordinator.ts'

export interface DeskAgentSource {
    readonly listed: ListedAgent
    readonly record: AgentRecord | undefined
}

function terminalMessage(record: AgentRecord | undefined): string | undefined {
    if (!record) return undefined
    if (record.blocked) return record.blocked.reason
    if (record.limitReached) return record.limitReached.detail
    if (record.status._tag === 'Completed') {
        return record.status.message ?? undefined
    }
    if (record.status._tag === 'Errored') return record.status.error
    return undefined
}

/** One entry of `dashboard:subagents-desk`. */
export function toDeskAgent(source: DeskAgentSource): SubagentDeskAgent {
    const { listed, record } = source
    const statusMessage = terminalMessage(record)
    return {
        path: listed.path,
        parentPath: listed.parentPath,
        ...(listed.role !== undefined ? { role: listed.role } : {}),
        model: listed.model,
        ...(record?.thinkingLevel !== undefined
            ? { thinkingLevel: record.thinkingLevel }
            : {}),
        status: listed.status,
        ...(statusMessage !== undefined ? { statusMessage } : {}),
        ...(record?.task !== undefined ? { task: record.task } : {}),
        running: listed.running,
        waiting: listed.waiting,
        createdAt: record?.createdAt ?? 0,
        lastActivityAt: record?.lastActivityAt ?? 0,
        ...(record?.usage
            ? {
                  usage: {
                      input: record.usage.input,
                      output: record.usage.output,
                      cost: record.usage.cost,
                  },
              }
            : {}),
        ...(record?.sessionFile !== undefined
            ? { sessionFile: record.sessionFile }
            : {}),
        ...(listed.archived ? { archived: true } : {}),
    }
}

export function toSubagentsDeskState(
    sources: ReadonlyArray<DeskAgentSource>,
): SubagentsDeskState {
    return {
        running: sources.filter((source) => source.listed.running).length,
        agents: sources.map(toDeskAgent),
    }
}
