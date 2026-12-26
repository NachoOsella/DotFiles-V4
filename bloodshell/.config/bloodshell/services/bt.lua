-- Bluetooth devices, split the way they are shown.
local util = require("lib.util")
local M = {}
function M.connected() return util.filter(bluetooth.devices, function(d) return d.connected end) end
function M.paired() return util.filter(bluetooth.devices, function(d) return d.paired and not d.connected end) end
-- Devices that do not give their name cannot be told apart, so they are skipped.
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
