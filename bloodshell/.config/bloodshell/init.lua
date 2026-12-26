-- Barra, menús, avisos, OSD y captura de pantalla para Hyprland, en Gruvbox Material Dark Hard.
-- Los colores y tamaños salen de theme.lua y las medidas de settings.lua.
local T = require("theme")
defaults { font = T.font, size = T.body, color = T.fg0 }

local popups, recording, sound, light = require("services.popups"), require("services.recording"), require("services.sound"), require("services.light")
require("bar.init")
for _, name in ipairs { "control", "media", "sound", "network", "bluetooth", "energy", "system", "calendar", "notifications", "power", "clipboard", "calculator" } do
  require("menus." .. name)
end
require("toasts")
require("osd")
require("screenshot")

-- Los atajos actúan sobre el monitor enfocado.
local function toggle(name) popups.toggle(name, popups.focused_screen()) end
for f, name in pairs {
  toggleControlCenter = "control", toggleNotificationCenter = "notifications", togglePowerMenu = "power", toggleCalculator = "calculator",
  toggleClipboard = "clipboard", toggleScreenshotMenu = "screenshot",
} do ipc.on("shell", f, function() toggle(name) end) end
ipc.on("shell", "togglePopup", toggle)
ipc.on("shell", "closePopups", popups.close)
ipc.on("shell", "showVolumeOsd", sound.show)
ipc.on("shell", "showBrightnessOsd", light.show)
-- Corta la grabación si hay una; si no, abre la captura en modo grabar.
ipc.on("shell", "toggleRecording", function()
  if recording.recording then return recording.stop() end
  recording.requested = true
  popups.open("screenshot", popups.focused_screen())
end)
