/** Pi 1.4 prepares system instructions for custom-triggered child runs. */
export function isSupportedHostVersion(version: string): boolean {
    const match = /^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:\+[\w.-]+)?$/.exec(version)
    if (!match) return false
    const major = Number(match[1])
    return major > 1 || (major === 1 && Number(match[2]) >= 4)
}

export function assertSupportedHost(version: string): void {
    if (!isSupportedHostVersion(version)) {
        throw new Error(
            `Subagents requires Pi >=1.4.0; installed ${version}. Older custom-triggered runs omit system instructions.`
        )
    }
}
