#!/usr/bin/env bash
# Diagnose and recover the greetd login screen. Meant to be usable from a bare TTY.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
source "$SCRIPT_DIR/lib.sh"

GREETD_DIR="${GREETD_DIR:-/etc/greetd}"
BACKUP_ROOT="${GREETD_BACKUPS:-/var/backups/greetd}"

usage() {
	cat <<'EOF'
Usage: ./scripts/greeter.sh COMMAND

  logs            What the greeter and the last login attempts said (this boot)
  check           Look for known mistakes in /etc/greetd
  backup          Copy /etc/greetd to /var/backups/greetd/<date>
  fallback        Replace the login screen with greetd's plain text one (backs up first)
  restore DIR     Put a backup back (backs up the current one first)

Nothing here starts, stops or restarts greetd. See docs/greeter-recovery.md.
EOF
}

show() {
	printf '\n== %s\n' "$1"
	shift
	# journalctl fails when a tag has never been used.
	journalctl -b --no-pager -o short-precise "$@" 2>/dev/null | tail -n 40 || true
}

logs() {
	show "greetd: sessions opened and closed" -u greetd --grep 'session (opened|closed)|error'
	show "greeter (bloodshell)" -t bloodshell-greeter
	show "greeter (Hyprland)" -t greeter-hyprland
	show "the session that was started" -t login-session
	show "uwsm" -t uwsm
}

uncommented() { grep -Ev '^[[:space:]]*--' "$1"; }

# greetd joins the command with spaces and gives it to a shell, so `sh -c "exec x"` runs `sh -c exec`:
# it exits 0 at once and the login screen comes back without a word.
check() {
	local status=0
	if grep -Eq '"-c",[[:space:]]*"' <(uncommented "$GREETD_DIR/bloodshell/init.lua"); then
		error "bloodshell/init.lua starts a session through \`sh -c\`: greetd breaks its quoting"
		status=1
	fi
	if grep -Eq 'hyprctl dispatch exit' <(uncommented "$GREETD_DIR/hyprland.lua"); then
		error "hyprland.lua closes with \`hyprctl dispatch exit\`, an error with a Lua config: use hl.dsp.exit()"
		status=1
	fi
	if grep -Eq '^command.*/dev/null' "$GREETD_DIR/config.toml"; then
		error "config.toml throws the greeter's output away: use systemd-cat"
		status=1
	fi
	((status)) || log "$GREETD_DIR looks right"
	return "$status"
}

backup() {
	local to
	to="$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S-%N)"
	sudo mkdir -p "$BACKUP_ROOT"
	sudo cp -a "$GREETD_DIR" "$to"
	log "Backup in $to"
}

fallback() {
	backup
	sudo tee "$GREETD_DIR/config.toml" >/dev/null <<'EOF'
[terminal]
vt = 1

[default_session]
command = "agreety --cmd /bin/bash"
user = "greeter"
EOF
	log "Text login ready. It applies the next time greetd starts; then run start-hyprland"
}

restore() {
	local from="${1:-}"
	if [[ ! -f "$from/config.toml" ]]; then
		ls -1 "$BACKUP_ROOT" 2>/dev/null || true
		die "restore needs one of the folders in $BACKUP_ROOT"
	fi
	backup
	sudo cp -a "$from/." "$GREETD_DIR/"
	log "Restored $from. It applies the next time greetd starts"
}

case "${1:-}" in
logs | check | backup | fallback) "$1" ;;
restore) restore "${2:-}" ;;
-h | --help) usage ;;
*)
	usage >&2
	exit 1
	;;
esac
