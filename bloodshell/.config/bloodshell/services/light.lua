-- Screen brightness, with its indicator.
local util = require("lib.util")
local osd = require("services.osd")
local M = {}
function M.icon(p) return p < 34 and "󰃞" or p < 67 and "󰃟" or "󰃠" end
function M.show() osd.show(M.icon(brightness.percent), brightness.percent, 100) end
function M.set(p)
  p = util.clamp(util.round(p), 1, 100)
  brightness.set(p)
  osd.show(M.icon(p), p, 100)
end

-- The keys change it from outside, with brightnessctl: the indicator follows, but not at startup.
watch(function() return brightness.available and brightness.percent end, function(now, was)
  if type(now) == "number" and type(was) == "number" then M.show() end
end)
return M
