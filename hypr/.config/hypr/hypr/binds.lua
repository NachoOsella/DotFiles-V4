-- Key, mouse, and switch bindings.

local programs = require("hypr.programs")
local mod = programs.main_mod

local function bind(keys, dispatcher, flags)
    -- Small wrapper keeps repeated bind calls concise and consistent.
    hl.bind(keys, dispatcher, flags)
end

local function exec(keys, command, flags)
    -- Bind a key directly to a shell command.
    bind(keys, hl.dsp.exec_cmd(command), flags)
end

-- Session utilities.
exec(mod .. " + Space", "hyprctl switchxkblayout current next")
exec(mod .. " + S", "bloodshell ipc call shell toggleScreenshotMenu")
exec(mod .. " + SHIFT + R", "bloodshell ipc call shell toggleRecording")
exec("Print", "bloodshell ipc call shell toggleScreenshotMenu")
exec(mod .. " + SHIFT + V", "bloodshell ipc call shell toggleClipboard")
exec(mod .. " + period", "~/.config/rofi/rofi-emoji.sh")
exec(mod .. " + SHIFT + W", "bloodshell ipc call shell togglePopup network")
exec(mod .. " + SHIFT + Y", "~/.config/rofi/rofi-yt-dlp.sh")

-- Application launchers and window actions.
exec(mod .. " + Return", programs.terminal)
bind(mod .. " + Q", hl.dsp.window.close())
exec(mod .. " + M", "bloodshell ipc call shell togglePowerMenu")
exec(mod .. " + E", programs.file_manager)
bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
exec(mod .. " + D", programs.menu)
bind(mod .. " + P", hl.dsp.window.pseudo())
bind(mod .. " + T", hl.dsp.layout("togglesplit"))
bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
exec(mod .. " + N", "kitty nvim")

-- Vim-style window navigation: focus, move, then resize with increasing modifiers.
bind(mod .. " + h", hl.dsp.focus({ direction = "l" }))
bind(mod .. " + l", hl.dsp.focus({ direction = "r" }))
bind(mod .. " + k", hl.dsp.focus({ direction = "u" }))
bind(mod .. " + j", hl.dsp.focus({ direction = "d" }))

bind(mod .. " + SHIFT + h", hl.dsp.window.move({ direction = "l" }))
bind(mod .. " + SHIFT + l", hl.dsp.window.move({ direction = "r" }))
bind(mod .. " + SHIFT + k", hl.dsp.window.move({ direction = "u" }))
bind(mod .. " + SHIFT + j", hl.dsp.window.move({ direction = "d" }))

bind(mod .. " + CTRL + h", hl.dsp.window.resize({ x = -100, y = 0, relative = true }))
bind(mod .. " + CTRL + l", hl.dsp.window.resize({ x = 100, y = 0, relative = true }))
bind(mod .. " + CTRL + k", hl.dsp.window.resize({ x = 0, y = -100, relative = true }))
bind(mod .. " + CTRL + j", hl.dsp.window.resize({ x = 0, y = 100, relative = true }))
bind(mod .. " + Tab", hl.dsp.focus({ workspace = "previous" }))

-- Switch workspaces and move windows to workspaces.
for workspace = 1, 10 do
    local key = workspace % 10
    bind(mod .. " + " .. key, hl.dsp.focus({ workspace = workspace }))
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace }))
end

-- Scratchpad workspace. Open it directly, and create a terminal only when it is empty.
bind(mod .. " + B", function()
    local special_windows = hl.get_workspace_windows("special:magic")
    hl.dispatch(hl.dsp.workspace.toggle_special("magic"))

    if #special_windows == 0 then
        hl.exec_cmd("kitty --app-id=scratchpad -T scratchpad")
    end
end)
bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces.
bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move and resize windows by dragging with the mouse.
bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Alt-Tab behavior: cycle to the next window and bring it to top.
bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end)

-- Laptop volume and brightness controls.
exec("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", { locked = true, repeating = true })
exec("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", { locked = true, repeating = true })
exec("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
exec("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", { locked = true })
exec("XF86MonBrightnessUp", "brightnessctl -e4 -n2 set 5%+", { locked = true, repeating = true })
exec("XF86MonBrightnessDown", "brightnessctl -e4 -n2 set 5%-", { locked = true, repeating = true })
exec("XF86AudioNext", "playerctl next", { locked = true })
exec("XF86AudioPrev", "playerctl previous", { locked = true })
exec("XF86AudioPlay", "playerctl play-pause", { locked = true })
exec("XF86AudioPause", "playerctl play-pause", { locked = true })
exec(mod .. " + Escape", "pidof hyprlock >/dev/null || hyprlock")
exec(mod .. " + C", "bloodshell ipc call shell toggleControlCenter")
exec(mod .. " + SHIFT + N", "bloodshell ipc call shell toggleNotificationCenter")
exec(mod .. " + SHIFT + C", "bloodshell ipc call shell toggleCalculator")
exec("XF86Calculator", "bloodshell ipc call shell toggleCalculator")

-- Spotify controls.
exec(mod .. " + U", "playerctl -p spotifast,spotify volume 0.1-")
exec(mod .. " + I", "playerctl -p spotifast,spotify volume 0.1+")
exec(mod .. " + CTRL + Right", "playerctl -p spotifast,spotify next")
exec(mod .. " + CTRL + Left", "playerctl -p spotifast,spotify previous")
