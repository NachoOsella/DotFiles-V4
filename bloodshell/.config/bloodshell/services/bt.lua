-- Dispositivos Bluetooth separados como se muestran.
local util = require("lib.util")
local M = {}
function M.connected() return util.filter(bluetooth.devices, function(d) return d.connected end) end
function M.paired() return util.filter(bluetooth.devices, function(d) return d.paired and not d.connected end) end
-- Los que no dicen su nombre no se distinguen entre sí: se saltean.
function M.nearby()
  return util.filter(bluetooth.devices, function(d) return not d.paired and not d.connected and d.name ~= "" and d.name ~= d.address end)
end
local ICONS = { { "headset", "󰋋" }, { "headphone", "󰋋" }, { "audio", "󰋋" }, { "mouse", "󰍽" }, { "keyboard", "󰌌" }, { "phone", "󰏲" },
  { "gaming", "󰊗" }, { "joystick", "󰊗" }, { "computer", "󰌢" } }
function M.icon(d)
  for _, i in ipairs(ICONS) do if d.icon:find(i[1], 1, true) then return i[2] end end
  return "󰂯"
end
return M
