#!/usr/bin/env bash
# `greeter.sh check` against a good /etc/greetd and each known mistake: bash scripts/tests/test_greeter.sh
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
export GREETD_DIR="$dir"
mkdir "$dir/bloodshell"

good() {
	echo 'cmd = { "/usr/bin/systemd-cat", "-t", "login-session", "/usr/bin/uwsm", "start" },' >"$dir/bloodshell/init.lua"
	echo "hl.exec_cmd(\"bloodshell run x; hyprctl dispatch 'hl.dsp.exit()'\")" >"$dir/hyprland.lua"
	echo 'command = "systemd-cat -t greeter-hyprland Hyprland"' >"$dir/config.toml"
}
passes() { "$root/scripts/greeter.sh" check >/dev/null 2>&1; }
refuses() {
	if passes; then
		echo "FAIL $1" >&2
		exit 1
	fi
	echo "ok   $1"
	good
}

good
passes || { echo "FAIL a good config" >&2; exit 1; }
echo "ok   a good config"
echo 'cmd = { "/bin/sh", "-c", "exec /usr/bin/uwsm start" },' >"$dir/bloodshell/init.lua"
refuses "a session through sh -c"
echo 'hl.exec_cmd("bloodshell run x; hyprctl dispatch exit")' >"$dir/hyprland.lua"
refuses "a compositor that does not close"
echo 'command = "Hyprland >/dev/null 2>&1"' >"$dir/config.toml"
refuses "output thrown away"
