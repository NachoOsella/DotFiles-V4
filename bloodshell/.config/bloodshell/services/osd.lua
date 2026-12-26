-- What the volume, microphone, and brightness indicator shows.
local popups = require("services.popups")
local M = state { shown = false, screen = nil, icon = "", percent = 0, max = 100, muted = false }
local hide
function M.show(icon, percent, max, muted)
  M.icon, M.percent, M.max, M.muted = icon, math.max(0, math.min(150, percent)), max, muted or false
  M.screen, M.shown = popups.focused_screen(), true
  if hide then hide:stop() end
  hide = timer(1200, function() hide = nil; M.shown = false end)
end
return M
