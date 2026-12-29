-- Wallpaper, bar, menus, toasts, OSD and screenshots for Hyprland, in Gruvbox Material Dark Hard.
-- Colors and sizes come from theme.lua, and the measures come from settings.lua.
local T = require("theme")
defaults { font = T.font, size = T.body, color = T.fg0 }

local popups, recording, sound, light = require("services.popups"), require("services.recording"), require("services.sound"), require("services.light")
require("wallpaper")
require("bar.init")
for _, name in ipairs { "control", "media", "sound", "network", "bluetooth", "energy", "system", "calendar", "notifications", "power", "clipboard", "calculator", "launcher", "emoji", "ytdlp" } do
  require("menus." .. name)
end
require("toasts")
require("reply")
require("osd")
local screenshot = require("screenshot")
require("lock")
require("polkit")
require("services.battery_alert")

-- Shortcuts act on the focused monitor.
local function toggle(name) popups.toggle(name, popups.focused_screen()) end
for f, name in pairs {
  toggleControlCenter = "control", toggleNotificationCenter = "notifications", togglePowerMenu = "power", toggleCalculator = "calculator",
  toggleClipboard = "clipboard",
  toggleLauncher = "launcher", toggleEmoji = "emoji", toggleDownload = "ytdlp",
} do ipc.on("shell", f, function() toggle(name) end) end
ipc.on("shell", "toggleScreenshotMenu", function() screenshot.toggle(popups.focused_screen()) end)
ipc.on("shell", "togglePopup", toggle)
ipc.on("shell", "closePopups", function() screenshot.close(); popups.close() end)
ipc.on("shell", "showVolumeOsd", sound.show)
ipc.on("shell", "showBrightnessOsd", light.show)
-- Stops the recording if there is one; otherwise opens the screenshot tool in record mode.
ipc.on("shell", "toggleRecording", function()
  if recording.recording then return recording.stop() end
  recording.requested = true
  screenshot.open(popups.focused_screen())
end)
