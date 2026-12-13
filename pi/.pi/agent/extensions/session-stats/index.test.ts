import assert from 'node:assert/strict'
import { EventEmitter } from 'node:events'
import test from 'node:test'
import type {
    ExtensionAPI,
    ExtensionCommandContext,
} from '@earendil-works/pi-coding-agent'
import sessionStatsExtension from './index.ts'
import {
    SUBAGENTS_STATE_CUSTOM_TYPE,
    SUBAGENTS_STATE_REQUEST_CHANNEL,
    type PersistedState,
    type SubagentStateRequest,
} from '../subagents/src/persistence/session-state.ts'

test('/stats requests live child usage for its root and falls back to the active branch', async () => {
    const bus = new EventEmitter()
    let command:
        | ((args: string, ctx: ExtensionCommandContext) => Promise<void>)
        | undefined
    let output = ''
    let rootSessionId = 'root-a'
    sessionStatsExtension({
        events: { emit: bus.emit.bind(bus) },
        registerCommand: (
            _name: string,
            definition: { handler: typeof command }
        ) => {
            command = definition.handler
        },
    } as unknown as ExtensionAPI)
    const ctx = {
        mode: 'rpc',
        hasUI: true,
        modelRegistry: { find: () => undefined },
        sessionManager: {
            getSessionId: () => rootSessionId,
            getSessionFile: () => undefined,
            getSessionName: () => undefined,
            getBranch: () => [
                {
                    type: 'message',
                    message: {
                        role: 'assistant',
                        provider: 'test',
                        model: 'parent',
                        usage: {
                            input: 10,
                            output: 10,
                            cacheRead: 0,
                            cacheWrite: 0,
                            cost: { total: 2 },
                        },
                    },
                },
                {
                    type: 'custom',
                    customType: SUBAGENTS_STATE_CUSTOM_TYPE,
                    data: {
                        ...snapshot,
                        agents: [
                            { ...worker, usage: { ...worker.usage!, cost: 1 } },
                        ],
                    },
                },
            ],
        },
        ui: {
            notify: (text: string) => {
                output = text
            },
        },
    } as unknown as ExtensionCommandContext
    const snapshot: PersistedState = {
        version: 3,
        tasks: [],
        rootSessionId: 'root-a',
        persistedAt: Date.now(),
        agents: [
            {
                id: 'worker',
                path: '/root/worker',
                parentPath: '/root',
                rootSessionId: 'root-a',
                model: { provider: 'test', id: 'worker' },
                status: 'Running',
                activeTools: [],
                createdAt: 1,
                lastActivityAt: 2,
                runSequence: 1,
                usage: {
                    provider: 'test',
                    modelId: 'worker',
                    input: 100,
                    output: 50,
                    cacheRead: 0,
                    cacheWrite: 0,
                    cost: 3,
                    userMessages: 1,
                    assistantMessages: 1,
                    toolResults: 0,
                    toolCalls: [],
                },
            },
        ],
    }
    const worker = snapshot.agents[0]!
    const respond = (request: SubagentStateRequest) => request.respond(snapshot)
    bus.on(SUBAGENTS_STATE_REQUEST_CHANNEL, respond)
    await command!('', ctx)
    assert.match(output, /1 subagent/)
    assert.match(output, /\$5\.00/)
    assert.match(output, /worker/)

    rootSessionId = 'root-b'
    await command!('', ctx)
    assert.doesNotMatch(output, /1 subagent/)
    assert.match(output, /\$2\.00/)

    rootSessionId = 'root-a'
    bus.off(SUBAGENTS_STATE_REQUEST_CHANNEL, respond)
    await command!('', ctx)
    assert.match(output, /1 subagent/)
    assert.match(output, /\$3\.00/)
})
