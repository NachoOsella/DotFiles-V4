#!/usr/bin/env bash
set -euo pipefail

WALLPAPER_PATH="${1:-}"

if [[ -z "$WALLPAPER_PATH" ]]; then
  WALLPAPER_PATH="$(rg -n "path\s*=\s*" hypr/.config/hypr/hyprpaper.conf | head -n1 | sed -E 's/.*path\s*=\s*//')"
fi

if [[ -z "$WALLPAPER_PATH" ]]; then
  echo "Could not detect wallpaper path. Pass one as first argument."
  exit 1
fi

if [[ ! -f "$WALLPAPER_PATH" ]]; then
  echo "Wallpaper file not found: $WALLPAPER_PATH"
  exit 1
fi

python3 - <<'PY' "$WALLPAPER_PATH"
from pathlib import Path
import re, sys

wall = sys.argv[1]
hyprpaper = Path('hypr/.config/hypr/hyprpaper.conf')
lock_lua = Path('bloodshell/.config/bloodshell/lock.lua')

hp = hyprpaper.read_text()
lines = []
for line in hp.splitlines():
    if line.strip().startswith('path = '):
        indent = line[: len(line) - len(line.lstrip())]
        lines.append(f"{indent}path = {wall}")
    else:
        lines.append(line)
hyprpaper.write_text("\n".join(lines) + "\n")

if lock_lua.exists():
    lua = lock_lua.read_text()
    rel = wall[2:] if wall.startswith('~/') else None
    val = f'(env.HOME or "") .. "/{rel}"' if rel is not None else f'"{wall}"'
    lua = re.sub(r'^local WALLPAPER = .*', f'local WALLPAPER = {val}', lua, count=1, flags=re.M)
    lock_lua.write_text(lua)

print(f"Wallpaper configured: {wall}")
PY

echo "Updated wallpaper in:"
echo "  hypr/.config/hypr/hyprpaper.conf"
echo "  bloodshell/.config/bloodshell/lock.lua"
