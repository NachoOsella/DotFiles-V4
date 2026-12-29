-- Calculator to use with the pointer; typing works too.
local T, A, S, ui, util, calc, popups = require("theme"), require("lib.motion"), require("settings"), require("lib.ui"), require("lib.util"), require("services.calculator"), require("services.popups")

-- { label, what it does, class }
local KEYS = {
  { "C", calc.clear, "op" }, { "(", "(", "op" }, { ")", ")", "op" }, { "÷", "/", "op" },
  { "7", "7" }, { "8", "8" }, { "9", "9" }, { "×", "*", "op" },
  { "4", "4" }, { "5", "5" }, { "6", "6" }, { "−", "-", "op" },
  { "1", "1" }, { "2", "2" }, { "3", "3" }, { "+", "+", "op" },
  { "%", "%", "op" }, { "0", "0" }, { ".", "." }, { "=", calc.commit, "accent" },
}

local display = component(function()
  local result = calc.preview ~= "" and "= " .. calc.preview or ""
  -- A long result shrinks until it fits.
  local size = math.max(T.body, math.min(T.display, math.floor(T.display * 18 / math.max(18, #result))))
  return stack {
    h = 84, radius = T.radius, bg = T.bg1, border = T.accent,
    row {
      valign = "start", pad = { 6, 6, 0, 12 }, gap = 12,
      input { key = "field", h = 28, y = 2, text = calc.expression, focus = true, color = T.fg1, selection_color = T.bg4, size = T.title, text_align = "end",
        on_change = function(s) calc.expression = s end, on_submit = calc.commit },
      ui.icon_button { icon = "󰭜", enabled = calc.expression ~= "", on_click = calc.backspace },
    },
    row {
      valign = "end", pad = { 0, 12, 12, 12 }, h = 49, cursor = result ~= "" and "pointer" or nil, on_click = result ~= "" and function() calc.copy(calc.preview) end or nil,
      ui.text(result, size, T.accent, { weight = 700, grow = 1, text_align = "end" }),
    },
  }
end)
local pad = component(function()
  return grid {
    cols = 4, gap = S.gap,
    util.map(KEYS, function(k)
      local accent, op, act = k[3] == "accent", k[3] == "op", k[2]
      return row {
        h = 42, radius = T.radius, justify = "center", cursor = "pointer", animate = A.micro, ease = A.ease_out, border = op and T.border or nil,
        bg = accent and T.active_fill or op and T.bg0 or T.bg1, hover_bg = accent and T.active_hover or T.bg2, press_bg = not accent and T.bg3 or nil,
        on_click = type(act) == "function" and act or function() calc.append(act) end,
        ui.text(k[1], T.title, accent and T.accent or op and T.grey2 or T.fg1, { weight = accent and 700 or 400 }),
      }
    end),
  }
end)
local history = component(function()
  if #calc.history == 0 then return {} end
  return col {
    gap = 2, ui.section("History"),
    util.map(calc.history, function(h, i)
      return ui.list_row { key = i, label = h.expression, detail = "= " .. h.result, on_click = function() calc.expression = h.result end }
    end),
  }
end)

popups.menu {
  name = "calculator", keyboard = true, width = 360, title = "Calculator",
  actions = function()
    local value = calc.preview ~= "" and calc.preview or calc.expression
    return ui.icon_button { icon = "󰆏", enabled = value ~= "", on_click = function() calc.copy(value) end }
  end,
  body = function() return { display(), pad(), history() } end,
}
