# bloodshell config

The same desktop as `quickshell/`, written in Lua for [bloodshell](https://github.com/NachoOsella/bloodshell): top bar, 12 menus, notifications, OSD, clipboard history, calculator and screenshot overlay.

## Dependencies

- `bloodshell` in `PATH` (build it with `tools/build.sh` in its repo and copy `build/bloodshell` to `~/.local/bin`)
- JetBrainsMono Nerd Font, Symbols Nerd Font
- iwd + systemd-networkd, PipeWire + WirePlumber (`wpctl`), UPower, power-profiles-daemon
- `cliphist` + `wl-clipboard`, `qalc` (libqalculate), `libnotify`
- Optional: BlueZ, `hyprsunset`, `brightnessctl` (only if the backlight is not writable), `gpu-screen-recorder`

Quickshell, Qt and the Python iwd client are not used.

## Use

```bash
bloodshell run                            # ~/.config/bloodshell; saving a file reloads it
bloodshell check                          # test the config without opening windows
bloodshell ipc call shell togglePopup network
bloodshell stats                          # frames, repainted pixels and memory per window
```

IPC groups and functions keep the names they had in Quickshell.

## Layout

```text
init.lua         entry point and IPC
theme.lua        palette and type scale
settings.lua     sizes and timings
lib/             shared widgets (ui) and helpers (util)
services/        state behind the menus: popups, inbox, sound, energy, clips, recording...
bar/  menus/     bar modules and the 12 menus
card.lua toasts.lua osd.lua screenshot.lua
```

The design rules are the ones in `quickshell/.config/quickshell/README.md`.
