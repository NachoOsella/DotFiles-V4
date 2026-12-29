-- Bar module: a 22 px pill whose click area reaches the edge of the screen.
-- chip { name = "sound", screen, tone = "warn"|"crit", content..., on_click, on_right_click, ... }
-- With `name` it opens that menu and stays green while the menu is open.
local T, S, A, ui, popups = require("theme"), require("settings"), require("lib.motion"), require("lib.ui"), require("services.popups")
local M = {}

local V = (S.bar_height - S.chip_height) / 2

function M.chip(n)
  local name, screen, tone = n.name, n.screen, n.tone
  local active = name and popups.is_root(name, screen)
  n.name, n.screen, n.tone = nil, nil, nil
  n.h, n.pad_x, n.gap, n.radius, n.justify = S.chip_height, n.pad_x or 8, n.gap or 6, T.radius, "center"
  n.hit_top, n.hit_bottom, n.animate, n.ease = V, V, A.fade, A.ease_out
  -- Modules that come and go drop from the edge of the screen, and their neighbors make room.
  -- No `leave`: it is placed from its group, which is aligned to the right and moves at once.
  n.enter, n.slide = n.enter or A.chip_enter, A.settle
  if name then
    n.key = name
    n.on_click = n.on_click or function() popups.toggle(name, screen) end
    n.on_hover = function(on) popups.hover_chip(name, on) end
  end
  if n.on_click then n.cursor = "pointer" end
  if active then
    n.bg, n.hover_bg = T.active_fill, T.active_hover
  elseif tone then
    n.bg = tone == "crit" and T.crit_fill or T.warn_fill
  elseif n.on_click then
    n.hover_bg, n.press_bg = T.hover, T.pressed
  end
  return row(n)
end

-- Color of the icons and texts, depending on the module state.
function M.colors(name, screen, tone)
  if popups.is_root(name, screen) then return T.accent, T.fg1 end
  local c = tone == "crit" and T.critical or tone == "warn" and T.warning or T.fg0
  return c, c
end
function M.icon(s, color, o)
  o = o or {}
  local size = o.size or T.bar_icon
  o.animate, o.ease = A.fade, A.ease_out
  return ui.icon(s, size, color, o)
end
-- Number with its width reserved, so the bar does not move.
function M.number(s, color, reserve) return ui.text(s, T.bar_text, color, { reserve = reserve or "100%", text_align = "end", elide = false, animate = A.fade, ease = A.ease_out }) end
return M
