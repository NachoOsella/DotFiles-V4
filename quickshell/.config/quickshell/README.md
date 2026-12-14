# Quickshell

Desktop shell for Hyprland in Gruvbox Material Dark Hard: top bar, popups, notifications, OSD, clipboard history, and screenshot overlay.

## Dependencies

- Quickshell 0.3.2, Hyprland 0.57 (Lua config), Qt 6
- JetBrainsMono Nerd Font, Symbols Nerd Font
- iwd + systemd-networkd, PipeWire, UPower, power-profiles-daemon
- MPRIS players (Spotifast and Spotify are recognized as Spotify)
- `cliphist` + `wl-clipboard` for clipboard history
- `brightnessctl` for brightness
- Optional: BlueZ for Bluetooth, `hyprsunset` for night light

Run with `qs -p ~/.config/quickshell`. Hyprland starts it from `hypr/autostart.lua`.

## Layout

```text
shell.qml        screens, idle inhibitor, IPC
config/          Theme (palette, type scale) and Settings (sizes, timings)
components/      shared controls
services/        singletons wrapping native APIs and the few external commands
bar/             per-screen bar modules
popups/          popups anchored to bar modules
notifications/   notification card and toasts
osd/             volume, microphone, and brightness overlay
screenshots/     region, monitor, window, and recording overlay
```

## Design rules

The look is "Tint" (mockup: `assets/design-systems.html`).

- Every color and font size comes from `config/Theme.qml`, every size from `config/Settings.qml`. Do not add literals in components.
- State is a tinted fill with colored text: `activeFill` + green for on or selected, `warnFill` + yellow, `critFill` + red. No accent borders or underlines.
- Green (`Theme.accent`) marks active state only. Yellow and red are reserved for warning and critical state. Everything else uses the neutral greys.
- Corners are 3 px (`Theme.radius`). Depth comes from surface tones (`bg0` → `bg1` → `bg2`) and 1 px `bg3` frames, not shadows.
- Bar modules are 22 px chips inside the 30 px bar. Popups are 420 px wide, 4 px below the bar, with a 40 px header.
- The control center summarizes everything. Each chevron pushes that area's menu in place (`PopupManager.push`), under the control-center chip; Back or Escape returns. The same menus also open on their own from their bar chip.
- Numbers in the bar reserve a fixed width (`FixedText`) so the layout does not shift.
- Transient indicators (recording, screen share, microphone, keep awake, high memory) appear only while they apply.

## Bar

Left: workspaces (1-5 always, 1-6 with two monitors; higher ones only while in use). Center: current track; the chip fills with the playback progress. Right: status indicators, tray, Bluetooth (while on), network, volume, memory (only above 80%), battery, notifications, date and time, control center, session.

| Module | Left click | Middle / right click | Wheel |
| --- | --- | --- | --- |
| Track | media | play/pause | next/previous |
| Microphone (in use) | sound | mute | |
| Bluetooth | bluetooth | | |
| Network | network | | |
| Volume | sound | mute / pavucontrol | volume |
| Memory | system, sorted by memory | | |
| Battery | energy | | |
| Bell | notifications | Do Not Disturb | |
| Clock | calendar | notifications | |
| Control center | control center | | |
| Power | session | | |

Menus: `control`, `network`, `sound`, `bluetooth`, `energy`, `system`, `media`, `calendar`, `notifications`, `power`, `clipboard`, `calculator`. Any of them opens with `togglePopup <name>`.

## IPC

```bash
qs ipc call shell toggleControlCenter      # SUPER+C
qs ipc call shell toggleNotificationCenter # SUPER+SHIFT+N
qs ipc call shell toggleClipboard          # SUPER+SHIFT+V
qs ipc call shell togglePowerMenu          # SUPER+M
qs ipc call shell togglePopup network      # SUPER+SHIFT+W (any menu name works)
qs ipc call shell toggleScreenshotMenu     # SUPER+S
qs ipc call shell closePopups
qs ipc call notifications toggleDoNotDisturb
qs ipc call session toggleIdleInhibit
qs ipc call session toggleNightLight
qs ipc call power auto|performance|status
```

IPC actions target the focused monitor.

## Hyprland

Layer namespaces are `quickshell:bar`, `quickshell:notifications`, `quickshell:osd`, and `quickshell:screenshot`. `hypr/rules.lua` enables blur behind them; the surfaces are opaque `bg0`, so it only shows at the rounded corners.

## Notes

- Brightness writes need permission for `brightnessctl`; failures are shown in the control center.
- Telemetry: CPU is read from `/proc/stat` every 2 s all the time (60 samples). Temperatures (hwmon), disk (`df`) and processes (`top`) refresh only while the control center or System menu is open.
- Keep awake uses the Wayland idle-inhibit protocol, which hypridle respects.
- The power menu accepts L, S, E, R, P while open. Reboot and power off need a second press.
