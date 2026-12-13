/**
 * Codex-style goals for Pi.
 *
 * `/goal <objective>` sets a persistent goal. The engine continues working at
 * Pi's settlement boundary until the goal is genuinely complete, blocked, the
 * user stops it, or a configured budget is spent.
 */
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import {
    GOAL_CHANNEL,
    REFRESH_CHANNEL,
    sanitizeGoalState,
} from "../../shared/dashboard-state.ts";
import { loadGoalsConfig, GoalRuntime } from "./runtime.ts";
import { registerGoalEvents } from "./adapters/pi-events.ts";
import { registerGoalCommands } from "./adapters/pi-commands.ts";
import { registerGoalTools } from "./adapters/pi-tools.ts";
import { toGoalDeskState } from "./adapters/desk-state.ts";
import {
    refreshGoalDeskState,
    setGoalDeskPublisher,
} from "./adapters/pi-ui.ts";

export default function goalsExtension(pi: ExtensionAPI): void {
    const runtime = new GoalRuntime(pi, loadGoalsConfig());
    setGoalDeskPublisher((view) => {
        try {
            const state = toGoalDeskState(view);
            pi.events.emit(
                GOAL_CHANNEL,
                state === null ? null : sanitizeGoalState(state),
            );
        } catch {
            // Host projections are advisory; goal bookkeeping must continue.
        }
    });
    const stopRefresh = pi.events.on(REFRESH_CHANNEL, refreshGoalDeskState);
    pi.on("session_shutdown", () => {
        stopRefresh();
        setGoalDeskPublisher(undefined);
    });
    registerGoalEvents(pi, runtime);
    registerGoalCommands(pi, runtime);
    registerGoalTools(pi, runtime);
}

export { loadGoalsConfig } from "./runtime.ts";
export { GOAL_USAGE } from "./services/goal-controller.ts";
