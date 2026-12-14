#!/usr/bin/env bash

# Application launcher (SUPER+D). Shows each app with its own icon from the icon theme.
set -euo pipefail

exec rofi -show drun -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config.rasi" "$@"
