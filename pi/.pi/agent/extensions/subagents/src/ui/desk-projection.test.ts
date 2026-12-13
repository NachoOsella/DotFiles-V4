import assert from 'node:assert/strict'
import test from 'node:test'
import type { ListedAgent } from '../core/coordinator.ts'
import type { AgentRecord } from '../domain/agent-record.ts'
import type { AgentId, AgentPath } from '../domain/ids.ts'
import { toDeskAgent, toSubagentsDeskState } from './desk-projection.ts'

const path = '/root/reviewer' as AgentPath

function listed(overrides: Partial<ListedAgent> = {}): ListedAgent {
    return {
        path,
        status: 'Running',
        residency: 'loaded',
        role: 'reviewer',
        model: 'opencode-go/deepseek-v4.1-flash',
        parentPath: '/root' as AgentPath,
        archived: false,
        hasPendingMail: false,
        hasPendingActivity: false,
        running: true,
        waiting: false,
        ...overrides,
    }
}

function record(overrides: Partial<AgentRecord> = {}): AgentRecord {
    return {
        id: 'agent-1' as AgentId,
        path,
        parentId: null,
        parentPath: '/root' as AgentPath,
        status: { _tag: 'Running' },
        residency: 'loaded',
        role: 'reviewer',
        model: 'opencode-go/deepseek-v4.1-flash',
        createdAt: 100,
        lastActivityAt: 200,
        thinkingLevel: 'high',
        task: 'Review the change',
        sessionFile: '/tmp/reviewer.jsonl',
        usage: {
            provider: 'opencode-go',
            modelId: 'deepseek-v4.1-flash',
            input: 11,
            output: 22,
            cacheRead: 3,
            cacheWrite: 4,
            cost: 0.25,
            userMessages: 1,
            assistantMessages: 1,
            toolResults: 2,
            toolCalls: [],
        },
        ...overrides,
    }
}

test('projects one compact entry per agent', () => {
    const agent = toDeskAgent({ listed: listed(), record: record() })
    assert.equal(agent.path, path)
    assert.equal(agent.parentPath, '/root')
    assert.equal(agent.status, 'Running')
    assert.equal(agent.model, 'opencode-go/deepseek-v4.1-flash')
    assert.equal(agent.thinkingLevel, 'high')
    assert.equal(agent.task, 'Review the change')
    assert.equal(agent.sessionFile, '/tmp/reviewer.jsonl')
    assert.deepEqual(agent.usage, { input: 11, output: 22, cost: 0.25 })
    assert.equal(agent.running, true)
})

test('terminal status message comes from the record status', () => {
    const agent = toDeskAgent({
        listed: listed({ status: 'Completed', running: false }),
        record: record({ status: { _tag: 'Completed', message: 'All good' } }),
    })
    assert.equal(agent.statusMessage, 'All good')

    const errored = toDeskAgent({
        listed: listed({ status: 'Errored', running: false }),
        record: record({ status: { _tag: 'Errored', error: 'boom' } }),
    })
    assert.equal(errored.statusMessage, 'boom')
})

test('a restored record still projects without a matching live agent', () => {
    const agent = toDeskAgent({
        listed: listed({ role: undefined }),
        record: undefined,
    })
    assert.equal(agent.role, undefined)
    assert.equal(agent.createdAt, 0)
    assert.equal(agent.usage, undefined)
})

test('state maps every source in order', () => {
    const state = toSubagentsDeskState([
        { listed: listed(), record: record() },
        {
            listed: listed({
                path: '/root/reviewer/child' as AgentPath,
                parentPath: path,
                running: false,
                waiting: true,
            }),
            record: record({
                path: '/root/reviewer/child' as AgentPath,
                parentPath: path,
            }),
        },
    ])
    assert.deepEqual(
        state.agents.map((agent) => agent.path),
        [path, '/root/reviewer/child'],
    )
    assert.equal(state.running, 1)
})
