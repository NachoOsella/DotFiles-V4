#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SETTINGS_LUA="$DOTFILES_DIR/bloodshell/.config/bloodshell/settings.lua"

WALLPAPER_PATH="${1:-}"

if [[ -z "$WALLPAPER_PATH" ]]; then
  WALLPAPER_PATH="$(python3 - "$SETTINGS_LUA" <<'PY'
from pathlib import Path
import os, re, sys

text = Path(sys.argv[1]).read_text()
m = re.search(r'^\s*wallpaper\s*=\s*(?:(?:\(env\.HOME or ""\)\s*\.\.\s*)"([^"]+)"|"([^"]+)")', text, re.M)
if m:
    if m.group(1) is not None:
        print(os.environ.get("HOME", "") + m.group(1))
    else:
        print(m.group(2))
PY
)"
fi

if [[ -z "$WALLPAPER_PATH" ]]; then
  echo "Could not detect wallpaper path. Pass one as first argument."
  exit 1
fi

WALLPAPER_PATH="${WALLPAPER_PATH/#\~/$HOME}"
WALLPAPER_PATH="$(realpath "$WALLPAPER_PATH")"

if [[ ! -f "$WALLPAPER_PATH" ]]; then
  echo "Wallpaper file not found: $WALLPAPER_PATH"
  exit 1
fi

python3 - "$SETTINGS_LUA" "$WALLPAPER_PATH" <<'PY'
from pathlib import Path
import os, re, sys

settings = Path(sys.argv[1])
wall = sys.argv[2]
home = os.environ.get("HOME", "")

if home and wall.startswith(home + "/"):
    rel = wall[len(home):]
    val = f'(env.HOME or "") .. "{rel}"'
else:
    val = f'"{wall}"'

lua = settings.read_text()
updated, count = re.subn(
    r'^(\s*)wallpaper\s*=\s*.*$',
    rf'\1wallpaper = {val},',
    lua,
    count=1,
    flags=re.M,
)
if count != 1:
    raise SystemExit(f"Could not find wallpaper setting in {settings}")
settings.write_text(updated)
print(f"Wallpaper configured: {wall}")
PY

echo "Updated wallpaper in:"
echo "  bloodshell/.config/bloodshell/settings.lua"
