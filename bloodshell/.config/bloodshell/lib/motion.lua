-- Motion language for Bloodshell, grounded in Hyprland's animations.lua.
--
-- Hyprland uses critically damped springs for spatial motion (zero overshoot, soft start from rest,
-- clean deceleration) and a short ease-out bezier for fades, tints and borders:
--   spring("travel", 28)  -> 90% in 140 ms, settles in ~220 ms
--   spring("settle", 32)  -> 90% in 120 ms, settles in ~190 ms
--   easeOut               -> cubic-bezier(0.25, 0.80, 0.40, 1.00), 100-150 ms
--
-- `spring` below is the least-squares cubic-bezier fit (max error < 0.007) to a critically damped
-- spring y(t) = 1 - (1 + wt)e^(-wt), so every bar module, menu, overlay and control moves with the
-- exact same physical feel as Hyprland windows and workspaces.
local M = {}

-- Curves.
M.spring = { 0.20, 0.10, 0.25, 1.00 }
M.ease_out = { 0.25, 0.80, 0.40, 1.00 }
M.linear = "linear"

-- Durations in milliseconds.
M.micro = 85     -- keyboard list selection, emoji cells, calculator keys
M.quick = 120    -- Hyprland fadeIn/fadeOut/windowsOut: hovers, buttons, rows
M.fade = 150     -- Hyprland fade/border: state fills, borders, chip tones, cards
M.settle = 190   -- Hyprland settle spring (r=32): menus, OSD, switches, drawers, slides
M.travel = 220   -- Hyprland travel spring (r=28): workspace slide, toasts, month slide, lock
M.gauge = 320    -- telemetry meters and per-core CPU bars

-- A menu unfolds from the bar and folds back into it. It never fades: it is a piece of the bar.
M.menu_enter = { wipe = 0 }
M.menu_exit = { wipe = 0 }
-- From one menu to another the piece stays, and the content comes from the side it was opened to.
M.swap_enter = { opacity = 0 }
M.swap_exit = { opacity = 0 }
M.push_enter = { opacity = 0, x = 16 }
M.back_enter = { opacity = 0, x = -16 }

M.osd_enter = { opacity = 0, y = 10, wipe = 0.88 }
M.osd_exit = { opacity = 0, y = 6, wipe = 0.94 }

M.modal_enter = { opacity = 0, y = 8, wipe = 0.92 }
M.modal_exit = { opacity = 0, y = 5, wipe = 0.96 }

-- Inline collapsible sections (Wi-Fi password, reply box, download progress, mini player).
M.drawer_enter = { opacity = 0, y = -6, wipe = 0 }
M.note_enter = { opacity = 0, y = -4 }
M.chip_enter = { opacity = 0, y = -5 }

-- Subtle ambient loops for active states only (low fps to keep idle cost negligible).
M.pulse = { opacity = 0.35, time = 850, ease = "in_out", fps = 24 }
M.urgent_pulse = { opacity = 0.55, time = 900, ease = "in_out", fps = 24 }
M.float_down = { y = 2, time = 750, ease = "in_out", fps = 24 }
M.spin = { rotate = 360, time = 1000, back = false, ease = "linear", fps = 30 }

return M
