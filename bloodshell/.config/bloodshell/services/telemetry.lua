-- Telemetry colors and texts. The CPU is always measured, so its graph already has history when a
-- menu opens. Temperatures, disk, and processes are read only while they are shown.
local T = require("theme")
local M = { samples = 60 }
system.keep("cpu")

M.sort = state { by = "cpu" }
function M.load_color(p) return p > 90 and T.critical or p > 70 and T.warning or T.accent end
function M.load_fill(p) return p > 90 and T.crit_fill or p > 70 and T.warn_fill or T.active_fill end
function M.temperature_color(c) return c >= 90 and T.critical or c >= 75 and T.warning or T.accent end
function M.uptime()
  local s = math.floor(system.uptime)
  local d, h, m = math.floor(s / 86400), math.floor(s % 86400 / 3600), math.floor(s % 3600 / 60)
  return "up " .. (d > 0 and d .. "d " or "") .. ((d > 0 or h > 0) and h .. "h " or "") .. m .. "m"
end
function M.size(bytes)
  local k = bytes / 1024
  return k >= 1048576 and string.format("%.1fG", k / 1048576) or k >= 1024 and string.format("%.0fM", k / 1024) or string.format("%.0fK", k)
end
function M.gib(bytes, digits) return string.format("%." .. (digits or 1) .. "f", bytes / 1073741824) end
return M
