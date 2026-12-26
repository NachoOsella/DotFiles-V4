-- Módulo de la barra: una pastilla de 22 px cuya zona de clic llega al borde de la pantalla.
-- chip { name = "sound", screen, tone = "warn"|"crit", contenido..., on_click, on_right_click, ... }
-- Con `name` abre ese menú y queda verde mientras está abierto.
local T, S, ui, popups = require("theme"), require("settings"), require("lib.ui"), require("services.popups")
local M = {}

local V = (S.bar_height - S.chip_height) / 2

function M.chip(n)
  local name, screen, tone = n.name, n.screen, n.tone
  local active = name and popups.is_root(name, screen)
  n.name, n.screen, n.tone = nil, nil, nil
  n.h, n.pad_x, n.gap, n.radius, n.justify = S.chip_height, n.pad_x or 8, n.gap or 6, T.radius, "center"
  n.hit_top, n.hit_bottom, n.animate = V, V, S.fast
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

-- Color de los íconos y de los textos según el estado del módulo.
function M.colors(name, screen, tone)
  if popups.is_root(name, screen) then return T.accent, T.fg1 end
  local c = tone == "crit" and T.critical or tone == "warn" and T.warning or T.fg0
  return c, c
end
function M.icon(s, color, o) return ui.icon(s, o and o.size or T.bar_icon, color, o) end
-- Número con el ancho reservado, para que la barra no se mueva.
function M.number(s, color, reserve) return ui.text(s, T.bar_text, color, { reserve = reserve or "100%", text_align = "end", elide = false }) end
return M
