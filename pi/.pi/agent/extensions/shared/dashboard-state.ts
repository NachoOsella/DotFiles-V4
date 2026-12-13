export const MODEL_INFO_CHANNEL = "dashboard:model-info";
export const GIT_INFO_CHANNEL = "dashboard:git-info";
export const DISCORD_ACTIVITY_CHANNEL = "dashboard:discord-activity";
export const SUBAGENTS_INFO_CHANNEL = "dashboard:subagents";
export const SUBAGENTS_DESK_CHANNEL = "dashboard:subagents-desk";
export const SUBAGENT_ACTIVITY_CHANNEL = "dashboard:subagent-activity";
export const GOAL_CHANNEL = "dashboard:goal";
export const REFRESH_CHANNEL = "dashboard:refresh";

export interface ModelInfoState {
  provider: string;
  modelId: string;
  modelName: string;
  thinking: string;
  contextTokens: number | null;
  contextWindow: number;
  contextPercent: number | null;
  cost: number;
  /** Parent-only prompt-token buckets backing the session cache share. */
  promptTokens?: PromptTokens;
  tokensPerSecond: number | null;
  generating: boolean;
  // Optional: true when tokensPerSecond is a live streaming estimate,
  // false/undefined when it is a measured final cadence. Footer renders
  // estimates with a `~` prefix. Absent means "derive from generating".
  throughputIsEstimate?: boolean;
}

export interface PromptTokens {
  input: number;
  cacheRead: number;
  cacheWrite: number;
}

export interface PullRequestInfo {
  number: number;
  url: string;
  isDraft: boolean;
}

export interface GitInfoState {
  isRepository: boolean;
  branch: string | null;
  changedFiles: number;
  pullRequest: PullRequestInfo | null;
  // Optional freshness channel (P11 follow-up, producer side not yet wired:
  // git-info preserves last-known data on transient failure but does not
  // emit these fields yet). Absent/undefined means fresh. Footer renders
  // stale snapshots with a "(stale)" suffix instead of presenting them
  // as fresh.
  stale?: boolean;
  refreshError?: string | null;
}

export interface DiscordActivityState {
  active: boolean;
}

export interface SubagentLimitState {
  /** Configured shared tree limit, absent when unlimited. */
  limit?: number;
  consumed: number;
  reserved: number;
  remaining: number;
  exhausted: boolean;
  warning: boolean;
  unlimited: boolean;
}

export interface SubagentInfoState {
  running: number;
  /** Cumulative child cost, excluding the parent. */
  cost?: number;
  /** Cumulative child prompt-token buckets, excluding the parent. */
  promptTokens?: PromptTokens;
  /** Shared tree limit state; absent when no limits are configured. */
  limits?: SubagentLimitState;
}

export function emptyModelInfoState(): ModelInfoState {
  return {
    provider: "",
    modelId: "no-model",
    modelName: "No model",
    thinking: "off",
    contextTokens: null,
    contextWindow: 0,
    contextPercent: null,
    cost: 0,
    promptTokens: { input: 0, cacheRead: 0, cacheWrite: 0 },
    tokensPerSecond: null,
    generating: false,
  };
}

export function emptyGitInfoState(): GitInfoState {
  return {
    isRepository: false,
    branch: null,
    changedFiles: 0,
    pullRequest: null,
  };
}

export function emptySubagentInfoState(): SubagentInfoState {
  return { running: 0 };
}

function isPromptTokens(value: unknown): value is PromptTokens {
  return (
    isRecord(value) &&
    typeof value.input === "number" &&
    typeof value.cacheRead === "number" &&
    typeof value.cacheWrite === "number"
  );
}

export function sanitizePromptTokens(
  value: PromptTokens | undefined,
): PromptTokens {
  return {
    input: Math.max(0, finiteOr(value?.input, 0)),
    cacheRead: Math.max(0, finiteOr(value?.cacheRead, 0)),
    cacheWrite: Math.max(0, finiteOr(value?.cacheWrite, 0)),
  };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null;
}

function isNullableNumber(value: unknown) {
  return value === null || typeof value === "number";
}

export function isDiscordActivityState(
  value: unknown,
): value is DiscordActivityState {
  return isRecord(value) && typeof value.active === "boolean";
}

export function isSubagentInfoState(
  value: unknown,
): value is SubagentInfoState {
  return (
    isRecord(value) &&
    typeof value.running === "number" &&
    (value.cost === undefined || typeof value.cost === "number") &&
    (value.promptTokens === undefined || isPromptTokens(value.promptTokens))
  );
}

export function isModelInfoState(value: unknown): value is ModelInfoState {
  if (!isRecord(value)) return false;

  return (
    typeof value.provider === "string" &&
    typeof value.modelId === "string" &&
    typeof value.modelName === "string" &&
    typeof value.thinking === "string" &&
    isNullableNumber(value.contextTokens) &&
    typeof value.contextWindow === "number" &&
    isNullableNumber(value.contextPercent) &&
    typeof value.cost === "number" &&
    (value.promptTokens === undefined || isPromptTokens(value.promptTokens)) &&
    isNullableNumber(value.tokensPerSecond) &&
    typeof value.generating === "boolean" &&
    (value.throughputIsEstimate === undefined ||
      typeof value.throughputIsEstimate === "boolean")
  );
}

function isPullRequestInfo(value: unknown): value is PullRequestInfo {
  if (!isRecord(value)) return false;

  return (
    typeof value.number === "number" &&
    typeof value.url === "string" &&
    typeof value.isDraft === "boolean"
  );
}

export function isGitInfoState(value: unknown): value is GitInfoState {
  if (!isRecord(value)) return false;

  return (
    typeof value.isRepository === "boolean" &&
    (value.branch === null || typeof value.branch === "string") &&
    typeof value.changedFiles === "number" &&
    (value.pullRequest === null || isPullRequestInfo(value.pullRequest)) &&
    (value.stale === undefined || typeof value.stale === "boolean") &&
    (value.refreshError === undefined ||
      value.refreshError === null ||
      typeof value.refreshError === "string")
  );
}

// Finite-number sanitizers for dashboard consumers (P11 step 9).
// The is*State validators above intentionally keep accepting any typeof
// "number" (including NaN/Infinity) so existing external event contracts
// remain accepted as-is. Consumers must pass received state through these
// sanitizers before storing/rendering so NaN/Infinity never reach the UI.
export function isFiniteNumber(value: unknown): value is number {
  return typeof value === "number" && Number.isFinite(value);
}

function finiteOrNull(value: unknown): number | null {
  if (value === null) return null;
  return isFiniteNumber(value) ? value : null;
}

function finiteOr(value: unknown, fallback: number): number {
  return isFiniteNumber(value) ? value : fallback;
}

export function sanitizeModelInfoState(value: ModelInfoState): ModelInfoState {
  return {
    ...value,
    contextTokens: finiteOrNull(value.contextTokens),
    contextWindow: finiteOr(value.contextWindow, 0),
    contextPercent: finiteOrNull(value.contextPercent),
    cost: finiteOr(value.cost, 0),
    promptTokens: sanitizePromptTokens(value.promptTokens),
    tokensPerSecond: finiteOrNull(value.tokensPerSecond),
  };
}

export function sanitizeGitInfoState(value: GitInfoState): GitInfoState {
  const changedFiles = isFiniteNumber(value.changedFiles)
    ? Math.max(0, Math.floor(value.changedFiles))
    : 0;
  return { ...value, changedFiles };
}

export function sanitizeSubagentInfoState(
  value: SubagentInfoState,
): SubagentInfoState {
  const running = isFiniteNumber(value.running)
    ? Math.max(0, Math.floor(value.running))
    : 0;
  return {
    ...value,
    running,
    cost: Math.max(0, finiteOr(value.cost, 0)),
    promptTokens: sanitizePromptTokens(value.promptTokens),
    ...(value.limits ? { limits: sanitizeSubagentLimits(value.limits) } : {}),
  };
}

function sanitizeSubagentLimits(
  value: SubagentLimitState,
): SubagentLimitState {
  return {
    ...(isFiniteNumber(value.limit)
      ? { limit: Math.max(0, Math.floor(value.limit)) }
      : {}),
    consumed: Math.max(0, finiteOr(value.consumed, 0)),
    reserved: Math.max(0, finiteOr(value.reserved, 0)),
    remaining: Math.max(0, finiteOr(value.remaining, 0)),
    exhausted: value.exhausted === true,
    warning: value.warning === true,
    unlimited: value.unlimited !== false,
  };
}

// ---------------------------------------------------------------------------
// Channels added for GUI hosts (pi-desk). Producers emit them unconditionally;
// with no listener (plain TUI) an emit is a no-op, so TUI behavior is unchanged.

export const BACKGROUND_TERMINALS_CHANNEL = "dashboard:background-terminals";
/** Emitted once per settled terminal whose result is steered to the model, so
 * blocking waits (subagents' wait_agent) can return and let it through. */
export const BACKGROUND_TERMINAL_SETTLED_CHANNEL =
  "background-terminals:settled";
export const FAST_MODE_CHANNEL = "dashboard:fast-mode";

export interface BackgroundTerminalStreamInfo {
  totalBytes: number;
  truncatedBytes: number;
  /** Full on-disk capture, when spilling works. Hosts may tail it. */
  spillPath?: string;
}

export interface BackgroundTerminalInfo {
  id: string;
  title: string;
  command: string;
  cwd: string;
  pid?: number;
  status: string;
  createdAt: number;
  settledAt?: number;
  exitCode?: number;
  signal?: string;
  errorText?: string;
  stdout: BackgroundTerminalStreamInfo;
  stderr: BackgroundTerminalStreamInfo;
}

export interface BackgroundTerminalsState {
  running: number;
  terminals: BackgroundTerminalInfo[];
}

export interface FastModeState {
  active: boolean;
}

export function emptyBackgroundTerminalsState(): BackgroundTerminalsState {
  return { running: 0, terminals: [] };
}

function isStreamInfo(value: unknown): value is BackgroundTerminalStreamInfo {
  return (
    isRecord(value) &&
    typeof value.totalBytes === "number" &&
    typeof value.truncatedBytes === "number" &&
    (value.spillPath === undefined || typeof value.spillPath === "string")
  );
}

export function isBackgroundTerminalsState(
  value: unknown,
): value is BackgroundTerminalsState {
  return (
    isRecord(value) &&
    typeof value.running === "number" &&
    Array.isArray(value.terminals) &&
    value.terminals.every(
      (t) =>
        isRecord(t) &&
        typeof t.id === "string" &&
        typeof t.title === "string" &&
        typeof t.command === "string" &&
        typeof t.cwd === "string" &&
        typeof t.status === "string" &&
        typeof t.createdAt === "number" &&
        isStreamInfo(t.stdout) &&
        isStreamInfo(t.stderr),
    )
  );
}

export function isFastModeState(value: unknown): value is FastModeState {
  return isRecord(value) && typeof value.active === "boolean";
}

// ---------------------------------------------------------------------------
// Compact GUI projections. The full subagent snapshot is an internal
// persistence shape; the desk tab and the goal chip consume these small,
// stable payloads instead. Producers sanitize before emitting; pi-desk also
// applies per-channel bounds before forwarding.

export const MAX_DESK_AGENTS = 200;
export const MAX_DESK_ACTIVITY_ENTRIES = 500;
const MAX_ACTIVITY_SUMMARY = 1000;
const MAX_GOAL_OBJECTIVE = 400;
const MAX_STATUS_MESSAGE = 200;
const MAX_TASK_PREVIEW = 300;

const ANSI_OSC = /\u001b\][^\u0007]*(?:\u0007|\u001b\\)/g;
const ANSI_CSI = /\u001b\[[0-?]*[ -/]*[@-~]/g;
const ANSI_ESCAPE = /\u001b[@-_]/g;
const CONTROL_CHARS = /[\u0000-\u0008\u000b-\u001f\u007f-\u009f]/g;

/** One-line display text: no terminal escapes or control characters. */
export function sanitizeDashboardText(
  value: string,
  maxLength: number,
): string {
  const clean = value
    .replace(ANSI_OSC, "")
    .replace(ANSI_CSI, "")
    .replace(ANSI_ESCAPE, "")
    .replace(CONTROL_CHARS, "")
    .replace(/\s+/g, " ")
    .trim();
  const limit = Math.max(1, maxLength);
  if (clean.length <= limit) return clean;
  // Count code points so truncation never leaves half a surrogate pair.
  let end = 0;
  let count = 0;
  for (const char of clean) {
    if (count === limit - 1) break;
    end += char.length;
    count += 1;
  }
  return `${clean.slice(0, end)}…`;
}

export interface SubagentUsageProjection {
  input: number;
  output: number;
  cost: number;
}

export interface SubagentDeskAgent {
  path: string;
  parentPath: string | null;
  role?: string;
  model: string;
  thinkingLevel?: string;
  status: string;
  statusMessage?: string;
  task?: string;
  running: boolean;
  waiting: boolean;
  createdAt: number;
  lastActivityAt: number;
  usage?: SubagentUsageProjection;
  sessionFile?: string;
  /** Archived agents only appear in the desk projection, so hosts can restore them. */
  archived?: boolean;
}

export interface SubagentsDeskState {
  /** Convenience count; hosts may also derive it from `agents`. */
  running?: number;
  agents: SubagentDeskAgent[];
}

export interface SubagentActivityEntry {
  id: number;
  at: number;
  kind: string;
  summary: string;
  live?: boolean;
  toolCallId?: string;
  nested?: boolean;
}

export interface SubagentActivityState {
  path: string;
  entries: SubagentActivityEntry[];
}

export interface GoalState {
  active: boolean;
  goalId: string;
  objective: string;
  status: string;
  budgetTokens: number | null;
  tokensUsed: number;
  remainingTokens: number | null;
  turns: number;
  continuationCount: number;
  activeMs: number;
  pauseReason?: string;
  pauseDetail?: string;
  blockReason?: string;
}

export function emptySubagentsDeskState(): SubagentsDeskState {
  return { running: 0, agents: [] };
}

function isUsageProjection(value: unknown): value is SubagentUsageProjection {
  return (
    isRecord(value) &&
    typeof value.input === "number" &&
    typeof value.output === "number" &&
    typeof value.cost === "number"
  );
}

function isOptionalString(value: unknown): boolean {
  return value === undefined || typeof value === "string";
}

export function isSubagentDeskAgent(
  value: unknown,
): value is SubagentDeskAgent {
  return (
    isRecord(value) &&
    typeof value.path === "string" &&
    (value.parentPath === null || typeof value.parentPath === "string") &&
    typeof value.model === "string" &&
    typeof value.status === "string" &&
    typeof value.running === "boolean" &&
    typeof value.waiting === "boolean" &&
    typeof value.createdAt === "number" &&
    typeof value.lastActivityAt === "number" &&
    isOptionalString(value.role) &&
    isOptionalString(value.thinkingLevel) &&
    isOptionalString(value.statusMessage) &&
    isOptionalString(value.task) &&
    isOptionalString(value.sessionFile) &&
    (value.archived === undefined || typeof value.archived === "boolean") &&
    (value.usage === undefined || isUsageProjection(value.usage))
  );
}

export function isSubagentsDeskState(
  value: unknown,
): value is SubagentsDeskState {
  return (
    isRecord(value) &&
    (value.running === undefined || typeof value.running === "number") &&
    Array.isArray(value.agents) &&
    value.agents.every(isSubagentDeskAgent)
  );
}

function isActivityEntry(value: unknown): value is SubagentActivityEntry {
  return (
    isRecord(value) &&
    typeof value.id === "number" &&
    typeof value.at === "number" &&
    typeof value.kind === "string" &&
    typeof value.summary === "string" &&
    (value.live === undefined || typeof value.live === "boolean") &&
    isOptionalString(value.toolCallId) &&
    (value.nested === undefined || typeof value.nested === "boolean")
  );
}

export function isSubagentActivityState(
  value: unknown,
): value is SubagentActivityState {
  return (
    isRecord(value) &&
    typeof value.path === "string" &&
    Array.isArray(value.entries) &&
    value.entries.every(isActivityEntry)
  );
}

function isNullableFinite(value: unknown): boolean {
  return value === null || typeof value === "number";
}

export function isGoalState(value: unknown): value is GoalState {
  return (
    isRecord(value) &&
    typeof value.active === "boolean" &&
    typeof value.goalId === "string" &&
    typeof value.objective === "string" &&
    typeof value.status === "string" &&
    isNullableFinite(value.budgetTokens) &&
    typeof value.tokensUsed === "number" &&
    isNullableFinite(value.remainingTokens) &&
    typeof value.turns === "number" &&
    typeof value.continuationCount === "number" &&
    typeof value.activeMs === "number" &&
    isOptionalString(value.pauseReason) &&
    isOptionalString(value.pauseDetail) &&
    isOptionalString(value.blockReason)
  );
}

function nonNegative(value: number): number {
  return Math.max(0, finiteOr(value, 0));
}

function nonNegativeInt(value: number): number {
  return Math.max(0, Math.floor(finiteOr(value, 0)));
}

function sanitizeDeskAgent(value: SubagentDeskAgent): SubagentDeskAgent {
  const statusMessage = value.statusMessage
    ? sanitizeDashboardText(value.statusMessage, MAX_STATUS_MESSAGE)
    : "";
  const task = value.task
    ? sanitizeDashboardText(value.task, MAX_TASK_PREVIEW)
    : "";
  return {
    ...value,
    ...(statusMessage ? { statusMessage } : { statusMessage: undefined }),
    ...(task ? { task } : { task: undefined }),
    createdAt: nonNegativeInt(value.createdAt),
    lastActivityAt: nonNegativeInt(value.lastActivityAt),
    ...(value.usage
      ? {
          usage: {
            input: nonNegativeInt(value.usage.input),
            output: nonNegativeInt(value.usage.output),
            cost: nonNegative(value.usage.cost),
          },
        }
      : {}),
  };
}

export function sanitizeSubagentsDeskState(
  value: SubagentsDeskState,
): SubagentsDeskState {
  const agents = value.agents.slice(0, MAX_DESK_AGENTS).map(sanitizeDeskAgent);
  return {
    running: nonNegativeInt(
      value.running !== undefined && isFiniteNumber(value.running)
        ? value.running
        : agents.filter((agent) => agent.running).length,
    ),
    agents,
  };
}

export function sanitizeSubagentActivityState(
  value: SubagentActivityState,
): SubagentActivityState {
  return {
    path: value.path,
    entries: value.entries
      .slice(0, MAX_DESK_ACTIVITY_ENTRIES)
      .map((entry) => ({
        ...entry,
        id: nonNegativeInt(entry.id),
        at: nonNegativeInt(entry.at),
        summary: sanitizeDashboardText(entry.summary, MAX_ACTIVITY_SUMMARY),
      }))
      .filter((entry) => entry.summary.length > 0),
  };
}

export function sanitizeGoalState(value: GoalState): GoalState {
  const pauseReason = value.pauseReason
    ? sanitizeDashboardText(value.pauseReason, 40)
    : "";
  const pauseDetail = value.pauseDetail
    ? sanitizeDashboardText(value.pauseDetail, MAX_STATUS_MESSAGE)
    : "";
  const blockReason = value.blockReason
    ? sanitizeDashboardText(value.blockReason, MAX_STATUS_MESSAGE)
    : "";
  return {
    ...value,
    objective: sanitizeDashboardText(value.objective, MAX_GOAL_OBJECTIVE),
    budgetTokens:
      value.budgetTokens === null ? null : nonNegativeInt(value.budgetTokens),
    tokensUsed: nonNegativeInt(value.tokensUsed),
    remainingTokens:
      value.remainingTokens === null
        ? null
        : nonNegativeInt(value.remainingTokens),
    turns: nonNegativeInt(value.turns),
    continuationCount: nonNegativeInt(value.continuationCount),
    activeMs: nonNegativeInt(value.activeMs),
    ...(pauseReason ? { pauseReason } : { pauseReason: undefined }),
    ...(pauseDetail ? { pauseDetail } : { pauseDetail: undefined }),
    ...(blockReason ? { blockReason } : { blockReason: undefined }),
  };
}
