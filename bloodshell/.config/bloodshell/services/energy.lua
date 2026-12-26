-- Batería y perfiles de energía. En automático: ahorro con batería y equilibrado enchufado.
local util = require("lib.util")
local M = {}
local s = state { auto = true }

local NAMES = { ["power-saver"] = "Power saver", balanced = "Balanced", performance = "Performance" }
local PROFILES = { saver = "power-saver", balanced = "balanced", performance = "performance" }
function M.profile_name() return NAMES[power.profile] or "Balanced" end
-- "auto", "saver", "balanced" o "performance".
function M.mode()
  if s.auto then return "auto" end
  return power.profile == "power-saver" and "saver" or power.profile == "performance" and "performance" or "balanced"
end
function M.has_performance()
  return util.find(power.profiles, function(p) return p == "performance" end) ~= nil
end

local function automatic() return battery.on_battery and "power-saver" or "balanced" end
watch(function() return power.available and s.auto and automatic() end, function(profile)
  if profile then power.set_profile(profile) end
end)

function M.set_mode(mode)
  if mode == "auto" then
    s.auto = true
    if power.available then power.set_profile(automatic()) end
    return "Automatic power mode"
  end
  if mode == "performance" and not M.has_performance() then return "Performance profile unavailable" end
  s.auto = false
  power.set_profile(PROFILES[mode])
  return "Manual " .. mode .. " mode"
end
function M.toggle_performance() M.set_mode(M.mode() == "performance" and "auto" or "performance") end

function M.icon()
  if battery.charging then return "" end
  if battery.plugged and battery.full then return "" end
  local p = battery.percent
  return p <= 10 and "" or p <= 30 and "" or p <= 50 and "" or p <= 75 and "" or ""
end
function M.remaining() return battery.charging and battery.to_full or battery.to_empty end

ipc.on("power", "auto", function() return M.set_mode("auto") end)
ipc.on("power", "performance", function() return M.set_mode("performance") end)
ipc.on("power", "status", function() return (s.auto and "auto: " or "manual: ") .. M.profile_name():gsub(" s", "S") end)
return M
