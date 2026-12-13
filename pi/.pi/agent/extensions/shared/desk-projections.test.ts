import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  MAX_DESK_ACTIVITY_ENTRIES,
  MAX_DESK_AGENTS,
  emptySubagentsDeskState,
  isGoalState,
  isSubagentActivityState,
  isSubagentsDeskState,
  sanitizeGoalState,
  sanitizeSubagentActivityState,
  sanitizeSubagentsDeskState,
} from "./dashboard-state.ts";
import type {
  GoalState,
  SubagentActivityState,
  SubagentsDeskState,
} from "./dashboard-state.ts";

const agent = {
  path: "/root/reviewer",
  parentPath: "/root",
  role: "reviewer",
  model: "opencode-go/deepseek-v4.1-flash",
  thinkingLevel: "high",
  status: "Running",
  statusMessage: "working",
  task: "Review the change",
  running: true,
  waiting: false,
  createdAt: 10,
  lastActivityAt: 20,
  usage: { input: 1, output: 2, cost: 0.5 },
  sessionFile: "/tmp/reviewer.jsonl",
};

describe("subagents desk contract", () => {
  it("accepts the compact projection and rejects mistypes", () => {
    assert.equal(isSubagentsDeskState(emptySubagentsDeskState()), true);
    assert.equal(isSubagentsDeskState({ agents: [agent] }), true);
    assert.equal(isSubagentsDeskState({ agents: [{ ...agent, running: 1 }] }), false);
    assert.equal(
      isSubagentsDeskState({ agents: [{ ...agent, parentPath: 42 }] }),
      false,
    );
    assert.equal(
      isSubagentsDeskState({ agents: [{ ...agent, usage: { input: 1 } }] }),
      false,
    );
    assert.equal(isSubagentsDeskState({ running: 1 }), false);
  });

  it("caps the list at maxAgents and sanitizes text and usage", () => {
    const agents = Array.from({ length: MAX_DESK_AGENTS + 10 }, (_, index) => ({
      ...agent,
      path: `/root/a${index}`,
      statusMessage: `\u001b[31mworking\u001b[0m\n${"x".repeat(400)}`,
      task: `task ${index}\u0000`,
      createdAt: -1,
      usage: { input: -5, output: Infinity, cost: NaN },
    }));
    const sanitized = sanitizeSubagentsDeskState({ agents });
    assert.equal(sanitized.agents.length, MAX_DESK_AGENTS);
    assert.equal(sanitized.running, MAX_DESK_AGENTS);
    assert.equal(sanitized.agents[0].createdAt, 0);
    assert.equal(sanitized.agents[0].usage?.input, 0);
    assert.equal(sanitized.agents[0].usage?.output, 0);
    assert.equal(sanitized.agents[0].usage?.cost, 0);
    assert.equal(sanitized.agents[0].statusMessage?.includes("\u001b"), false);
    assert.equal(
      (sanitized.agents[0].statusMessage?.length ?? 0) <= 200,
      true,
    );
    assert.equal(sanitized.agents[0].task, "task 0");
  });
});

describe("subagent activity contract", () => {
  const state: SubagentActivityState = {
    path: "/root/reviewer",
    entries: [
      { id: 1, at: 10, kind: "tool", summary: "read src/a.ts" },
      { id: 2, at: 20, kind: "message", summary: "\u001b[32mthinking\u001b[0m", live: true },
    ],
  };

  it("accepts valid activity and rejects malformed entries", () => {
    assert.equal(isSubagentActivityState(state), true);
    assert.equal(
      isSubagentActivityState({ path: "/root/a", entries: [{ id: 1 }] }),
      false,
    );
    assert.equal(isSubagentActivityState({ path: "/root/a" }), false);
  });

  it("caps entries and strips terminal escapes", () => {
    const entries = Array.from(
      { length: MAX_DESK_ACTIVITY_ENTRIES + 10 },
      (_, index) => ({
        id: index,
        at: index,
        kind: "tool",
        summary: `\u001b[31mresult ${index}\u001b[0m`,
      }),
    );
    const sanitized = sanitizeSubagentActivityState({
      path: "/root/a",
      entries,
    });
    assert.equal(sanitized.entries.length, MAX_DESK_ACTIVITY_ENTRIES);
    assert.equal(sanitized.entries[0].summary, "result 0");
  });
});

describe("goal dashboard contract", () => {
  const goal: GoalState = {
    active: true,
    goalId: "goal-1",
    objective: "Ship it",
    status: "active",
    budgetTokens: 1000,
    tokensUsed: 250,
    remainingTokens: 750,
    turns: 3,
    continuationCount: 2,
    activeMs: 5000,
    pauseReason: "user",
    pauseDetail: "paused",
  };

  it("accepts a flat goal and rejects mistypes", () => {
    assert.equal(isGoalState(goal), true);
    assert.equal(isGoalState({ ...goal, budgetTokens: "1000" }), false);
    assert.equal(isGoalState({ ...goal, turns: undefined }), false);
    assert.equal(isGoalState(null), false);
  });

  it("sanitizes objective, counters and reasons", () => {
    const sanitized = sanitizeGoalState({
      ...goal,
      objective: `\u001b[1mShip it\u001b[0m\n${"y".repeat(600)}`,
      tokensUsed: Infinity,
      remainingTokens: -10,
      turns: 2.7,
      activeMs: NaN,
      pauseReason: "user\n",
      pauseDetail: undefined,
    });
    assert.equal(sanitized.objective.startsWith("Ship it"), true);
    assert.equal(sanitized.objective.length <= 400, true);
    assert.equal(sanitized.tokensUsed, 0);
    assert.equal(sanitized.remainingTokens, 0);
    assert.equal(sanitized.turns, 2);
    assert.equal(sanitized.activeMs, 0);
    assert.equal(sanitized.pauseReason, "user");
    assert.equal(sanitized.pauseDetail, undefined);
  });
});
