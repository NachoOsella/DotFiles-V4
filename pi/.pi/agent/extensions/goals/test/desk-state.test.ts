import assert from "node:assert/strict";
import { test } from "node:test";
import type {
    GoalMetrics,
    GoalSnapshot,
    GoalUsageTotals,
    GoalView,
} from "../src/domain/goal.ts";
import { toGoalDeskState } from "../src/adapters/desk-state.ts";

function usage(overrides: Partial<GoalUsageTotals> = {}): GoalUsageTotals {
    return {
        input: 800,
        output: 400,
        cacheRead: 100,
        cacheWrite: 50,
        reasoning: 0,
        tokensUsed: 1250,
        allTokens: 1350,
        costTotal: 0,
        ...overrides,
    };
}

function metrics(overrides: Partial<GoalMetrics> = {}): GoalMetrics {
    return {
        usage: usage(),
        remainingTokens: null,
        goalTurns: 4,
        auditedTurns: 0,
        continuationCount: 3,
        wrapupCount: 0,
        toolCalls: 9,
        failedToolCalls: 1,
        currentTurnEvidence: 2,
        currentTurnMutated: true,
        idleTurns: 0,
        activeMs: 90_500,
        directivePending: false,
        lastDirectiveEntryId: "entry-3",
        lastDirectiveAnchorId: "entry-2",
        ...overrides,
    };
}

function snapshot(overrides: Partial<GoalSnapshot> = {}): GoalSnapshot {
    return {
        version: 1,
        goalId: "goal-1",
        sessionId: "session-1",
        revision: 3,
        status: "active",
        objective: "Make the parser handle nested lists",
        budgetTokens: 100_000,
        usageStartEntryId: "entry-0",
        createdAt: 1_700_000_000_000,
        updatedAt: 1_700_000_100_000,
        statusChangedAt: 1_700_000_000_000,
        activeMs: 90_500,
        turnBaseline: 0,
        pause: null,
        block: null,
        completion: { attempts: 0, lastRequestedAt: null, verifiedAt: null },
        history: [],
        ...overrides,
    };
}

function view(overrides: Partial<GoalSnapshot> = {}): GoalView {
    return { snapshot: snapshot(overrides), metrics: metrics() };
}

test("publishes the flat fields the host chip renders", () => {
    assert.deepEqual(toGoalDeskState(view()), {
        active: true,
        goalId: "goal-1",
        objective: "Make the parser handle nested lists",
        status: "active",
        budgetTokens: 100_000,
        tokensUsed: 1250,
        remainingTokens: null,
        turns: 4,
        continuationCount: 3,
        activeMs: 90_500,
    });
});

test("carries pause and block reasons", () => {
    const paused = toGoalDeskState(
        view({
            status: "paused",
            pause: { reason: "user", detail: "paused from /goal", at: 1 },
        }),
    );
    assert.equal(paused?.active, false);
    assert.equal(paused?.pauseReason, "user");
    assert.equal(paused?.pauseDetail, "paused from /goal");

    const blocked = toGoalDeskState(
        view({
            status: "blocked",
            block: { reason: "missing access", evidence: ["x"], at: 1 },
        }),
    );
    assert.equal(blocked?.blockReason, "missing access");
});

test("no goal publishes null so the host clears the chip", () => {
    assert.equal(toGoalDeskState(null), null);
});
