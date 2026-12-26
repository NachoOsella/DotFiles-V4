-- Network texts and icons.
local util = require("lib.util")
local M = {}
-- Traffic is always measured, like the CPU: the graph already has history when the menu opens.
network.keep("traffic")
function M.connected() return network.wifi_connected or network.wired_connected end
function M.label()
  if not M.connected() then return network.enabled and "Disconnected" or "Off" end
  return network.ssid ~= "" and network.ssid or network.wired_connected and "Wired" or "Connected"
end
function M.icon(strength)
  if not network.enabled or not network.wifi_connected then return "󰤮" end
  return M.bars(strength)
end
function M.bars(s)
  return s <= 0 and "󰤢" or s < 0.2 and "󰤯" or s < 0.4 and "󰤟" or s < 0.6 and "󰤢" or s < 0.8 and "󰤥" or "󰤨"
end
function M.security(n) return n.type == "open" and "open" or n.type == "8021x" and "Enterprise" or "WPA2" end
function M.rate(bits)
  if bits < 1e3 then return util.round(bits) .. " b/s" end
  if bits < 1e6 then return string.format(bits < 1e4 and "%.1f Kb/s" or "%.0f Kb/s", bits / 1e3) end
  if bits < 1e9 then return string.format(bits < 1e7 and "%.1f Mb/s" or "%.0f Mb/s", bits / 1e6) end
  return string.format("%.1f Gb/s", bits / 1e9)
end
return M
