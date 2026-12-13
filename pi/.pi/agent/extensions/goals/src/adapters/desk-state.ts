/**
 * Compact goal projection for the GUI chip.
 *
 * The terminal widget renders its own lines; the host only receives the flat
 * fields it shows above the composer (`null` clears the chip). Kept pure so it
 * can be tested without a Pi session.
 */

import type { GoalState } from '../../../shared/dashboard-state.ts'
import type { GoalView } from '../domain/goal.ts'

export function toGoalDeskState(view: GoalView | null): GoalState | null {
    if (!view) return null
    const { snapshot, metrics } = view
    return {
        active: snapshot.status === 'active',
        goalId: snapshot.goalId,
        objective: snapshot.objective,
        status: snapshot.status,
        budgetTokens: snapshot.budgetTokens,
        tokensUsed: metrics.usage.tokensUsed,
        remainingTokens: metrics.remainingTokens,
        turns: metrics.goalTurns,
        continuationCount: metrics.continuationCount,
        activeMs: snapshot.activeMs,
        ...(snapshot.pause
            ? {
                  pauseReason: snapshot.pause.reason,
                  ...(snapshot.pause.detail
                      ? { pauseDetail: snapshot.pause.detail }
                      : {}),
              }
            : {}),
        ...(snapshot.block ? { blockReason: snapshot.block.reason } : {}),
    }
}
