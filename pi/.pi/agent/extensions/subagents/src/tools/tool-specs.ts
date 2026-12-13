/**
 * Behavioral port of:
 * openai/codex@a592c38c16cdd7623dacc9168926ebccedfb67d3
 * codex-rs/core/src/tools/handlers/multi_agents_spec.rs
 * codex-rs/core/src/tools/spec_plan.rs
 *
 * Exact six-tool V2 family. Forbidden V1 names are never registered:
 * send_input, resume_agent, close_agent, assign_task.
 */

import { Type } from 'typebox'
import {
    DEFAULT_SUBAGENTS_CONFIG,
    type CodexSubagentsConfig,
} from '../config/config.ts'

export const COLLABORATION_NAMESPACE = 'collaboration'

export const TOOL_SPAWN_AGENT = 'spawn_agent'
export const TOOL_SEND_MESSAGE = 'send_message'
export const TOOL_FOLLOWUP_TASK = 'followup_task'
export const TOOL_WAIT_AGENT = 'wait_agent'
export const TOOL_INTERRUPT_AGENT = 'interrupt_agent'
export const TOOL_LIST_AGENTS = 'list_agents'

type SpawnSchemaConfig = Pick<
    CodexSubagentsConfig,
    'exposeSpawnAgentModelOverrides' | 'hideSpawnAgentMetadata' | 'roles'
>

export const SpawnAgentParams = createSpawnAgentParams({
    exposeSpawnAgentModelOverrides: true,
    hideSpawnAgentMetadata: false,
    roles: {},
})

/** Build the model-visible spawn schema from the resolved extension config. */
export function buildSpawnAgentParams(config: SpawnSchemaConfig) {
    const properties: Record<string, unknown> = {
        message: Type.String({
            minLength: 1,
            pattern: '\\S',
            description:
                'One bounded task for the new agent: objective; inputs and paths; deliverable; constraints; how to verify; when to stop.',
        }),
        task_name: Type.String({
            minLength: 1,
            pattern: '^[a-z0-9_]+$',
            description:
                'One nonempty path segment: lowercase letters, digits, and underscores only.',
        }),
        fork_turns: Type.Optional(
            Type.Union(
                [
                    Type.Literal('all'),
                    Type.Literal('none'),
                    Type.String({ pattern: '^[1-9][0-9]*$' }),
                ],
                {
                    description:
                        'Inherit all turns, no turns, or the most recent N turns. Defaults to none unless the role specifies otherwise.',
                }
            )
        ),
    }
    if (!config.hideSpawnAgentMetadata) {
        const customNames = Object.keys(config.roles)
            .filter((name) => name !== 'default')
            .sort()
        const names = customNames.length > 0 ? ['default', ...customNames] : []
        if (names.length > 0) {
            const agentType =
                names.length === 1
                    ? Type.Literal(names[0]!)
                    : Type.Union(names.map((name) => Type.Literal(name)))
            properties.agent_type = Type.Optional(agentType)
        }
    }
    if (config.exposeSpawnAgentModelOverrides) {
        properties.model = Type.Optional(
            Type.String({
                minLength: 3,
                pattern: '^[^/\\s]+/[^/\\s]+$',
                description: 'Child model in provider/model-id form.',
            })
        )
        properties.reasoning_effort = Type.Optional(
            Type.Union(
                [
                    Type.Literal('off'),
                    Type.Literal('minimal'),
                    Type.Literal('low'),
                    Type.Literal('medium'),
                    Type.Literal('high'),
                    Type.Literal('xhigh'),
                    Type.Literal('max'),
                ],
                {
                    description:
                        'Child reasoning effort: off, minimal, low, medium, high, xhigh, or max.',
                }
            )
        )
    }
    return Type.Object(properties as never, { additionalProperties: false })
}

function createSpawnAgentParams(config: SpawnSchemaConfig) {
    return buildSpawnAgentParams(config)
}

const targetSchema = () =>
    Type.String({
        minLength: 1,
        pattern:
            '^(?:/root(?:/[a-z0-9_]+)*|(?:\\./|\\.\\./)?[a-z0-9_]+(?:/[a-z0-9_]+)*)$',
        description:
            'Valid agent target. Prefer the canonical /root/... path returned by spawn_agent or list_agents because relative names resolve from the caller.',
    })

const messageSchema = (description: string) =>
    Type.String({ minLength: 1, pattern: '\\S', description })

export const SendMessageParams = Type.Object(
    {
        target: targetSchema(),
        message: messageSchema(
            'Nonempty context payload; send_message queues it without starting a turn.'
        ),
    },
    { additionalProperties: false }
)

export const FollowupTaskParams = Type.Object(
    {
        target: targetSchema(),
        message: messageSchema(
            'Nonempty task payload; followup_task queues NEW_TASK, steering an active run or starting one when idle.'
        ),
    },
    { additionalProperties: false }
)

export interface WaitSchemaConfig {
    readonly wait: CodexSubagentsConfig['wait']
}

/** Build the wait schema using the resolved V3 timeout bounds. */
export function buildWaitAgentParams(config: WaitSchemaConfig) {
    return Type.Object(
        {
            target: Type.Optional(targetSchema()),
            task_id: Type.Optional(
                Type.String({
                    minLength: 1,
                    description: 'A direct child task ID. Omit target when using task_id.',
                })
            ),
            timeout_ms: Type.Optional(
                Type.Integer({
                    minimum: config.wait.minTimeoutMs,
                    maximum: config.wait.maxTimeoutMs,
                    description: `Optional integer timeout in milliseconds (${config.wait.minTimeoutMs}-${config.wait.maxTimeoutMs}); defaults to ${config.wait.defaultTimeoutMs}.`,
                })
            ),
        },
        { additionalProperties: false }
    )
}

export const WaitAgentParams = buildWaitAgentParams(DEFAULT_SUBAGENTS_CONFIG)

export const InterruptAgentParams = Type.Object(
    {
        target: targetSchema(),
    },
    { additionalProperties: false }
)

export const ListAgentsParams = Type.Object(
    {
        path_prefix: Type.Optional(
            Type.String({
                minLength: 5,
                pattern: '^/root(?:/[a-z0-9_]+)*$',
                description: 'Canonical /root/... subtree prefix.',
            })
        ),
        include_archived: Type.Optional(
            Type.Boolean({
                description:
                    'Include archived agents, which keep their record but accept no work.',
            })
        ),
        include_task_details: Type.Optional(
            Type.Boolean({ description: 'Include current task objectives.' })
        ),
    },
    { additionalProperties: false }
)

export const SpawnAgentOutput = Type.Object(
    {
        task_name: Type.String({
            description: 'Canonical path of the new agent.',
        }),
        agent_type: Type.Optional(Type.String()),
        model: Type.Optional(
            Type.String({ description: 'Resolved provider/model-id.' })
        ),
        thinking_level: Type.Optional(Type.String()),
        fork_turns: Type.Optional(Type.String()),
        task_id: Type.Optional(
            Type.String({
                description:
                    'Identity of the task submitted for this spawn; completion metadata echoes it.',
            })
        ),
    },
    { additionalProperties: false }
)

export const DeliveryOutput = Type.Object(
    {
        delivered: Type.Boolean(),
        task_id: Type.Optional(
            Type.String({
                description:
                    'Identity of the task submitted by this call; completion metadata echoes it.',
            })
        ),
    },
    { additionalProperties: false }
)

export const WaitAgentOutput = Type.Object(
    {
        message: Type.String({
            description:
                'Synchronization note; child output arrives through the transcript.',
        }),
        timed_out: Type.Boolean(),
        wake_reason: Type.Optional(
            Type.String({
                description:
                    'Why the wait ended: target settled, mailbox activity, steering input, or timeout.',
            })
        ),
        target: Type.Optional(
            Type.Object(
                {
                    agent_name: Type.String(),
                    agent_status: Type.String(),
                    settled: Type.Boolean(),
                    task_id: Type.Optional(Type.String()),
                    task_status: Type.Optional(Type.String()),
                    task_ids: Type.Optional(Type.Array(Type.String())),
                    run_sequence: Type.Optional(Type.Number()),
                    result_ref: Type.Optional(Type.String()),
                },
                { additionalProperties: false }
            )
        ),
    },
    { additionalProperties: false }
)

export const InterruptAgentOutput = Type.Object(
    {
        status: Type.String({
            description: 'Agent status after the interrupt.',
        }),
    },
    { additionalProperties: false }
)

export const ListAgentsOutput = Type.Object(
    {
        agents: Type.Array(
            Type.Object(
                {
                    agent_name: Type.String(),
                    agent_status: Type.String(),
                    residency: Type.String(),
                    role: Type.Optional(Type.String()),
                    model: Type.String(),
                    thinking_level: Type.Optional(Type.String()),
                    parent_path: Type.Union([Type.String(), Type.Null()]),
                    has_pending_mail: Type.Boolean({
                        description:
                            'An undelivered completion for this agent is waiting in the outbox.',
                    }),
                    archived: Type.Optional(
                        Type.Boolean({
                            description:
                                'Archived agents keep identity, usage and transcript but accept no work.',
                        })
                    ),
                    current_task: Type.Optional(
                        Type.Object(
                            {
                                task_id: Type.String(),
                                kind: Type.String(),
                                status: Type.String(),
                                objective: Type.Optional(Type.String()),
                                run_sequence: Type.Optional(Type.Number()),
                            },
                            { additionalProperties: false }
                        )
                    ),
                    has_pending_activity: Type.Optional(
                        Type.Boolean({
                            description:
                                'Unobserved activity since the last wait_agent, independent of undelivered completions.',
                        })
                    ),
                    blocked_reason: Type.Optional(
                        Type.String({
                            description:
                                'Why this saved agent cannot be reopened; it stays listed but unusable.',
                        })
                    ),
                    running: Type.Boolean(),
                    waiting: Type.Boolean({
                        description:
                            'Blocked in wait_agent right now, waiting for activity.',
                    }),
                },
                { additionalProperties: false }
            )
        ),
    },
    { additionalProperties: false }
)

/** Names of the collaboration tools exposed for the current wait setting. */
export function plannedToolNames(waitAgentEnabled: boolean): string[] {
    const tools = [TOOL_SPAWN_AGENT, TOOL_SEND_MESSAGE, TOOL_FOLLOWUP_TASK]
    if (waitAgentEnabled) tools.push(TOOL_WAIT_AGENT)
    tools.push(TOOL_INTERRUPT_AGENT, TOOL_LIST_AGENTS)
    return tools
}
