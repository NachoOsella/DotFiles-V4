-- Motion language for Bloodshell, grounded in Hyprland's animations.lua.
--
-- What moves uses the same springs as the windows, and what fades a short bezier. A spring takes the time it
-- needs, whatever `animate` says, and keeps its speed when it is sent somewhere else halfway.
local M = {}

-- Curves.
M.spring = { spring = 32 }        -- "settle", single windows: menus, switches, sections
M.travel_spring = { spring = 28 } -- "travel", whole screens: workspaces, toasts, months, lock
M.gauge_spring = { spring = 20 }  -- meters, which have no hurry
M.ease_out = { 0.25, 0.80, 0.40, 1.00 }
M.linear = "linear"

-- Durations in milliseconds, for the beziers.
M.micro = 85     -- keyboard list selection, emoji cells, calculator keys
M.quick = 120    -- Hyprland fadeIn/fadeOut/windowsOut: hovers, buttons, rows
M.fade = 150     -- Hyprland fade/border: state fills, borders, chip tones, cards
M.settle = 190
M.travel = 220
M.gauge = 320
M.stagger = 15   -- between one block of a menu and the next

-- Everything leaves quicker than it came.
local function out(t) t.ms, t.ease = M.quick, M.ease_out return t end

-- A menu unfolds from the bar and folds back into it. It never fades: it is a piece of the bar.
M.menu_enter = { wipe = 0 }
M.menu_exit = out { wipe = 0 }
-- From one menu to another the piece stays, and the content comes from the side it was opened to.
M.swap_enter = { opacity = 0 }
M.swap_exit = out { opacity = 0 }
M.push_enter = { opacity = 0, x = 16 }
M.back_enter = { opacity = 0, x = -16 }
-- The blocks inside, one after another.
M.block_enter = { opacity = 0, y = -6, ms = M.settle, ease = M.spring }

-- What floats grows a little, as "popin 94%" and "popin 96%" do.
M.pop_enter = { opacity = 0, scale = 0.94 }
M.pop_exit = out { opacity = 0, scale = 0.96 }
M.toast_enter = { opacity = 0, x = 28 }
M.toast_exit = out { opacity = 0, x = 36 }

-- Inline collapsible sections (Wi-Fi password, reply box, download progress, mini player).
M.drawer_enter = { opacity = 0, y = -6, wipe = 0 }
M.drawer_leave = out { opacity = 0, wipe = 0 }
M.note_enter = { opacity = 0, y = -4 }
M.note_leave = out { opacity = 0 }
M.chip_enter = { opacity = 0, y = -5 }
M.chip_leave = out { opacity = 0, y = -5 }
M.row_leave = out { opacity = 0, x = 24 }

-- Subtle ambient loops for active states only (low fps to keep idle cost negligible).
M.pulse = { opacity = 0.35, time = 850, ease = "in_out", fps = 24 }
M.urgent_pulse = { opacity = 0.55, time = 900, ease = "in_out", fps = 24 }
M.float_down = { y = 2, time = 750, ease = "in_out", fps = 24 }
M.spin = { rotate = 360, time = 1000, back = false, ease = "linear", fps = 30 }

return M
