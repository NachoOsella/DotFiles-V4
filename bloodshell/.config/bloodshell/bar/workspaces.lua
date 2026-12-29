-- Workspaces: green is the focused one, red is the one asking for attention, empty ones are dimmed.
local T, S = require("theme"), require("settings")

local function focus(what) hypr.dispatch("hl.dsp.focus({workspace = " .. what .. "})") end

local number = component(function(p)
  local color = p.urgent and T.critical or p.focused and T.accent or p.active and T.fg0 or p.occupied and T.grey2 or T.grey0
  return row {
    w = 24, h = S.chip_height, radius = T.radius, justify = "center", cursor = "pointer", animate = S.normal,
    hit_top = 4, hit_bottom = 4, hit_left = p.key == 1 and S.bar_padding or 0,
    bg = p.urgent and T.crit_fill or p.focused and T.active_fill or nil,
    hover_bg = not p.urgent and not p.focused and T.hover or nil, press_bg = not p.urgent and not p.focused and T.pressed or nil,
    on_click = function() focus(p.key) end,
    text { p.key, size = T.bar_text, color = color, weight = p.focused and 700 or 400 },
  }
end)

return component(function()
  local persistent = #hypr.monitors > 1 and S.persistent_dual or S.persistent
  local shown, urgent, windows = {}, {}, {}
  for _, m in ipairs(hypr.monitors) do if m.workspace then shown[m.workspace] = true end end
  for _, id in ipairs(hypr.urgent) do if id then urgent[id] = true end end
  for _, w in ipairs(hypr.workspaces) do if w.id then windows[w.id] = w.windows end end
  local out = { gap = 2, h = S.bar_height, on_wheel = function(steps) focus(steps < 0 and '"e-1"' or '"e+1"') end }
  for i = 1, S.workspaces do
    local occupied, focused = (windows[i] or 0) > 0, hypr.active_workspace == i
    if i <= persistent or occupied or shown[i] or urgent[i] or focused then
      out[#out + 1] = number { key = i, focused = focused, active = shown[i] or false, urgent = urgent[i] or false, occupied = occupied }
    end
  end
  return row(out)
end)
