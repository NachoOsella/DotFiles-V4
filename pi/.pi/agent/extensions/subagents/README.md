# pi-subagents

Third-party Pi extension: Codex MultiAgentV2-style subagents
(`spawn_agent`, `send_message`, `followup_task`, `wait_agent`,
`interrupt_agent`, `list_agents`).

Pi adaptation informed by `openai/codex@a592c38c16cdd7623dacc9168926ebccedfb67d3`
(see `CODEX_SOURCE_MANIFEST.md` and `docs/CODEX_PARITY.md`). The revision is a
behavioral reference, not a complete parity claim. Not an OpenAI product.

Use the latest stable Pi release. The minimum is Pi 1.4: older hosts start
custom-message turns without preparing the child's system instructions, so the
extension disables itself with a diagnostic.

## Use

```text
spawn_agent(task_name="check_tests", message="Run the focused suite.")
send_message(target="/root/check_tests", message="Still working.")
followup_task(target="/root/check_tests", message="Also check Windows.")
wait_agent(target="/root/check_tests", timeout_ms=60000)
interrupt_agent(target="/root/check_tests")
list_agents(path_prefix="/root")
```

Children run in persistent independent Pi sessions and report each completed
turn to their direct parent with `FINAL_ANSWER`. Child transcripts stay in their
own sessions; a bounded final summary enters the parent model context. Empty
successful results produce an explicit outcome. Truncated results reference the
full child transcript when one is available.

Final-answer delivery persists an outbox intent before dispatch and acknowledges
insertion only after finding that communication ID in the recipient transcript.
Confirming one result never clears a different result. Dispatch is not proof
that a model read or processed the result. Retries require
a known-absent envelope and a safe native idle boundary. This is not an
exactly-once delivery guarantee.

## Child capabilities

A child inherits the caller's active tools, cwd, skills, context files, and the
`codemode` and `tool_search` built-ins, so it can orchestrate local tools and
filter large results the same way the parent can. MCP is deliberately not
loaded: no child opens an MCP server, and `-builtin:<name>` still disables a
built-in for children too.

Role `tools` remains additive for compatibility. Optional `allowTools` filters
inherited and role-added tools; `denyTools` then removes names and takes
precedence. `allowTools: []` allows no inherited tools. Collaboration tools use
the depth/wait limits and `denyTools`, not `allowTools`. These filters do not
sandbox the filesystem or suppress trusted extension startup hooks.

The six collaboration tools declare an `outputSchema` and return
`structuredContent`, so codemode scripts read their fields directly instead of
parsing text:

```js
const child = await tools.spawn_agent({
    task_name: 'review',
    message: 'Review the pending diff.',
})
text(child.task_name)
```

Pass `target` or `task_id` to `wait_agent` to check a direct child or its task.
A settled target returns immediately. Other mail or steering may wake a pending
wait; check `target.settled` to see whether the selected work ended. A settled
task can return `result_ref` for its transcript and `task_ids` for the
submissions that share its run. It never copies the result text. Omit both
selectors to wait for any activity.

Escape, a cancelled tool call, or a codemode deadline ends the wait without
interrupting the child. Use `interrupt_agent` to stop the child itself.

Turns started by child extensions, such as background-terminal notifications,
are also tracked and report their outcome to the parent. If execution capacity
is full, an extension-triggered turn is aborted and becomes `Interrupted`.
Its message remains in the child session for a later `followup_task`. Providers
must honor Pi's abort signal.

## Inspect and follow

`/agents`, or `alt+a`, opens a live inspector: agent rows with status, thinking
level and quiet time, plus a per-agent timeline of tool calls, durations and
nested calls. `tab` switches panels, `1`-`5` filter kinds, `g`/`G` jump, `^u`/`^d`
page, the wheel scrolls, and `q` closes. It reads state only: interrupting or
messaging an agent stays in the conversation, through the collaboration tools.
The timeline keeps the latest 500 committed activity entries per agent; full
conversation history remains in the native session.

A child's final answer arrives in the parent transcript as a card with its role,
model, tokens, cost and duration, and the `followup_task` path to continue that
agent. Failed runs render as `FINAL ERROR` with the error text.

## Configure (environment)

| Variable                     | Effect                                                                                                                                   |
| ---------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `SUBAGENTS_DISABLED=1`       | Register no tools                                                                                                                        |
| `SUBAGENTS_DISABLE_WAIT=1`   | Hide `wait_agent`                                                                                                                        |
| `SUBAGENTS_MAX_CONCURRENT=N` | Active child-run slots (default 4)                                                                                                       |
| `SUBAGENTS_MAX_AGENTS=N`     | Logical child identities (default 6)                                                                                                     |
| `SUBAGENTS_MAX_LOADED=N`     | Loaded child sessions (default 16)                                                                                                       |
| `SUBAGENTS_MAX_DEPTH=N`      | Allowed nesting after a direct child; direct children are depth 0 (default 1). This is a Pi safety limit that Codex V2 does not enforce. |

Resource limits are opt-in through `subagents.limits`:

| Setting | Effect |
| --- | --- |
| `runDeadlineMs` | Wall-clock ceiling for one child run; expiry aborts it |
| `maxModelRequestsPerRun` | Native model requests allowed in one run |
| `maxTreeTokens` | Shared child token budget for the whole root tree |
| `warnAtRatio` | Fraction of the token budget that marks the warning state (default 0.8) |

Absent limits are unlimited. An exhausted token budget refuses new `spawn_agent`
and `followup_task` calls with `budget_exhausted_tokens`. A limit termination
reports an error status with guidance, so the parent still receives a bounded
result. The budget counts child usage only, not root model spending.

`model` uses `provider/model-id`. `reasoning_effort` accepts `off`, `minimal`,
`low`, `medium`, `high`, `xhigh`, or `max`. Overrides are valid with
`fork_turns=none` or a bounded N. Full-history forks reject direct model and
reasoning overrides; they inherit caller execution defaults unless `agent_type`
selects configured role defaults.

Optional extension settings can be placed under `subagents` in `settings.json`,
or supplied as JSON through `SUBAGENTS_CONFIG` / `SUBAGENTS_CONFIG_PATH`.
Configured `roles` are exposed as `agent_type` choices in the spawn schema. A
role may also choose spawn context with `context: { mode: "inherit" | "none" |
"lastN", turns: N }`. An explicit `fork_turns` argument always wins, then the
role policy, then `none`. Use `all` or the role's `inherit` mode to opt in to
full history. Starting fresh still loads tools and project instructions.
Explicit JSON and files accept either the raw extension configuration or an
object containing `subagents`. Malformed JSON, unreadable explicit files, and
invalid integer overrides disable the extension with a diagnostic rather than
silently enabling defaults. `SUBAGENTS_DISABLED=1` takes precedence.

## Tasks and archival

Each `spawn_agent` and `followup_task` creates a task record with a bounded
objective, its submitting agent, the run it started, and a result reference.
`spawn_agent` and `followup_task` return `task_id`. A follow-up can join a
running turn, so several tasks can share one result. Match the `run_sequence`
from the task wait to the run sequence in that agent's `FINAL_ANSWER`.

Archive a settled agent to free an identity slot without losing its record,
usage, or transcript:

```text
/agents archive /root/reviewer
/agents unarchive /root/reviewer
```

Archived agents stay hidden from `list_agents` unless `include_archived` is set,
reject message, follow-up, interrupt, and load with `agent_archived`, and never
release their path for a different identity. Archival is refused while a run is
still settling or a completion is undelivered. Both commands checkpoint the
change before reporting success. Unarchiving requires a free identity slot.

Execution and identity limits are separate. For `execution_capacity_reached`,
wait for a running agent. For `agent_capacity_reached`, reuse or archive an
existing agent.

## Recovery and inspection

A saved child is reopened only when its session file, header, and persisted
identity match the expected root, directory, and agent path. A removed role or
an unresolvable model blocks that agent with `agent_blocked` and actionable
guidance. There is no silent fallback to another role, model, or new session.

`list_agents` separates `has_pending_mail` (an undelivered completion in the
outbox) from `has_pending_activity` (unobserved activity since the last wait).
Use `include_task_details: true` if you need task objectives in the listing.
`wait_agent` returns `wake_reason` of `target`, `mailbox`, `steer`, or `timeout`.
A wake does not imply that a particular result was inserted or read.

## Branch ownership and shutdown

Teams belong to the selected root branch. Tree navigation detaches and settles
the old team, writes its final graph to the old branch, and restores the selected
branch's membership. It never deletes child transcripts or merges unrelated
branch teams. Cancellation after quiescing restores the old membership, but
cannot resume an already interrupted run.

Shutdown attempts every child finalizer before writing the final checkpoint.
A failed final checkpoint retains the detached graph for a navigation retry.
Resolve the storage error before retrying or reloading. A process exit while
storage remains unavailable cannot guarantee persistence.

## Source layout

```text
subagents/
  index.ts           Pi registration and session hooks
  src/
    core/            Coordinator, native sessions, delivery and run limits
    domain/          Identities, paths, statuses, records and message contracts
    config/          Settings, roles, delegation modes and prompts
    persistence/     Snapshot schema, recovery, record mapping and forks
    tools/           Collaboration tool schemas, execution and rendering
    ui/              Dashboard, activity feed and transcript cards
  docs/              Architecture, Pi bindings and Codex reference
```

Tests sit beside the modules they exercise. Start with `index.ts` for Pi wiring,
`src/core/coordinator.ts` for execution, and `src/persistence/schema.ts` for the
saved-data contract.

Snapshot schema `version: 3` is written under `subagents-v3-state`. Version 2
checkpoints are still read and migrated in memory, then rewritten as version 3;
unknown versions are rejected rather than guessed. New checkpoints keep short
outcome and task previews. Full results stay in the child transcripts. The
extension does not rewrite earlier checkpoints.

Old settings aliases are ignored. Use `maxConcurrentExecutions`,
`maxLoadedAgents`, and `wait.{minTimeoutMs,defaultTimeoutMs,maxTimeoutMs}` under
`settings.json.subagents`.

## Session billing

The footer cost and cache share include the parent and all logical children,
including nested agents. `CH` reports cache reads over prompt tokens with the
same formula as `/stats`, not the latest single response. Context percentage and
window remain specific to the parent. Child usage updates after finalized
responses, without waiting for full settlement.
`/stats` shows the thread and physical-model breakdown; `/stats all` includes
linked child transcripts without separately adding their snapshots. Unavailable
child files use persisted usage instead. Free-model reference estimates stay
separate from billed or catalog-calculated cost.

## Develop

Run from the agent workspace:

```bash
npm run check:extensions
npm run test:subagents
```

Refresh the shared SDK packages after updating Pi so the tests use its current
release:

```bash
npm update @earendil-works/pi-ai @earendil-works/pi-coding-agent @earendil-works/pi-tui
```

The workspace follows the `latest` tag for these packages. The extension-local
`npm test` runs `src/*/*.test.ts`.

Docs: `docs/PI_API_BINDINGS.md`, `docs/ARCHITECTURE.md`,
`docs/CODEX_PARITY.md`, `docs/HARNESS_REVIEW.md`,
`docs/IMPLEMENTATION_PLAN.md`, `docs/M1_IMPLEMENTATION.md`, and
`docs/M2_IMPLEMENTATION.md`, `docs/M3_IMPLEMENTATION.md`, and
`docs/EVALUATIONS.md`.
