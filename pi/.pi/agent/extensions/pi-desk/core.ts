/**
 * Pure logic for the pi-desk host bridge. No Pi imports: testable with
 * `node --test --experimental-strip-types`.
 */

import {
    SUBAGENTS_DESK_CHANNEL,
    SUBAGENT_ACTIVITY_CHANNEL,
    SUBAGENTS_INFO_CHANNEL,
} from '../shared/dashboard-state.ts'

// ------------------------------------------------------------------ bounded payloads

/**
 * Copies a JSON-like value with long strings clipped and long arrays cut, so a
 * status payload stays small (subagent snapshots carry final answers).
 */
export function bounded(value: unknown, maxString = 600, maxArray = 100, depth = 0): unknown {
    if (depth > 8) return undefined
    if (typeof value === 'string') {
        return value.length > maxString ? `${value.slice(0, maxString)}…` : value
    }
    if (Array.isArray(value)) {
        return value.slice(0, maxArray).map((v) => bounded(v, maxString, maxArray, depth + 1))
    }
    if (value && typeof value === 'object') {
        const out: Record<string, unknown> = {}
        for (const [k, v] of Object.entries(value)) {
            const next = bounded(v, maxString, maxArray, depth + 1)
            if (next !== undefined) out[k] = next
        }
        return out
    }
    return value
}

// ------------------------------------------------------------------ channel forwarding

export const STATUS_PREFIX = 'pi-desk:'

/** Per-channel bound overrides; everything else keeps the legacy 600/100. */
const CHANNEL_BOUNDS: Record<string, { maxString: number; maxArray: number }> = {
    [SUBAGENTS_DESK_CHANNEL]: { maxString: 600, maxArray: 200 },
    [SUBAGENT_ACTIVITY_CHANNEL]: { maxString: 1200, maxArray: 500 },
    // The full snapshot is still forwarded for consumers that inspect it;
    // maxAgents is 200, so clipping its agent array at 100 is lossy.
    [SUBAGENTS_INFO_CHANNEL]: { maxString: 600, maxArray: 200 },
}

export function boundsFor(channel: string) {
    return CHANNEL_BOUNDS[channel] ?? { maxString: 600, maxArray: 100 }
}

/**
 * Trailing-edge throttle per channel with de-duplication. `sink` receives the
 * status key and the JSON text to send with `ctx.ui.setStatus`.
 */
export function createForwarder(
    sink: (key: string, text: string) => void,
    intervalMs = 150,
    schedule: (fn: () => void, ms: number) => unknown = setTimeout
) {
    const pending = new Map<string, unknown>()
    const last = new Map<string, string>()
    const timers = new Map<string, unknown>()
    const flush = (channel: string) => {
        timers.delete(channel)
        if (!pending.has(channel)) return
        const value = pending.get(channel)
        pending.delete(channel)
        const bounds = boundsFor(channel)
        const text = JSON.stringify({
            v: 1,
            channel,
            data: bounded(value, bounds.maxString, bounds.maxArray),
        })
        if (last.get(channel) === text) return
        last.set(channel, text)
        sink(`${STATUS_PREFIX}${channel}`, text)
    }
    return {
        push(channel: string, value: unknown) {
            pending.set(channel, value)
            if (!timers.has(channel)) timers.set(channel, schedule(() => flush(channel), intervalMs))
        },
        /** Forget de-dup state, e.g. after a session switch. */
        reset() {
            last.clear()
        },
    }
}
