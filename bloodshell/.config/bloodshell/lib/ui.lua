-- Controls shared by the bar and the menus.
local T, S, A = require("theme"), require("settings"), require("lib.motion")
local M = {}

-- Text with a size and a color; `o` adds any other property.
function M.text(s, size, color, o)
  local n = o or {}
  n[1], n.size, n.color = s, size, color
  return text(n)
end
function M.icon(s, size, color, o)
  local n = o or {}
  n.font, n.text_align = T.icons, "center"
  return M.text(s, size or T.icon, color, n)
end
function M.caption(s, color, o) return M.text(s, T.caption, color or T.grey1, o) end

-- A help or error line that can span several lines.
function M.note(s, color) return M.caption(s, color, { lines = 6 }) end
-- The same for one that shows up on its own, such as an error.
function M.notice(s, color)
  return row { key = "notice", animate = A.fade, ease = A.ease_out, enter = A.note_enter, leave = A.note_leave, slide = A.settle, M.note(s, color) }
end

-- `slide` settles a block when something appears above it, and `enter` brings the ones of a menu in one
-- after another. A block needs a `key` if the ones above it come and go: without it, it would enter again.
function M.panel(n)
  if n.slide == nil then n.slide = A.settle end
  n.enter = n.enter or A.block_enter
  n.bg, n.radius, n.pad, n.gap = T.bg1, T.radius, { 8, 10, 8, 10 }, n.gap or 6
  return col(n)
end

function M.separator() return row { w = 9, slide = A.settle, ease = A.ease_out, justify = "center", row { w = 1, h = 14, bg = T.border } } end

-- Icon button, with or without text. `selected` tints it green and `filled` gives it a background.
function M.icon_button(o)
  local off, h = o.enabled == false, o.height or 28
  local hover = not off and (o.selected and T.accent or T.fg1) or nil
  local color = o.selected and T.accent or o.color or T.grey2
  return button {
    key = o.key, h = h, w = not o.label and h or nil, pad_x = o.label and (o.pad or 10) or 0, gap = 6, radius = T.radius,
    bg = not off and o.selected and T.active_fill or o.filled and T.bg1 or nil,
    hover_bg = not off and (o.selected and T.active_hover or T.hover) or nil,
    press_bg = not off and not o.selected and T.pressed or nil,
    opacity = off and 0.4 or 1, animate = o.animate or A.quick, ease = o.ease or A.ease_out,
    enter = o.enter, slide = o.slide, cursor = off and "default" or "pointer",
    show = o.show, on_click = not off and o.on_click or nil,
    M.icon(o.icon, o.size or T.icon, color, { hover_color = hover, animate = A.quick, ease = A.ease_out, loop = o.loop }),
    o.label and M.text(o.label, T.label, color, { hover_color = hover, animate = A.quick, ease = A.ease_out }),
  }
end

local TONES = {
  primary = { T.active_fill, T.active_hover, T.accent },
  plain = { T.bg2, "#3e3c3b", T.fg0 },
  dark = { T.bg0, "#242829", T.fg0 },
}
function M.text_button(o)
  local tone, off = TONES[o.tone or "plain"], o.enabled == false
  return button {
    h = 26, pad_x = 10, radius = T.radius, bg = tone[1], hover_bg = not off and tone[2] or nil, press_bg = not off and T.bg4 or nil,
    opacity = off and 0.4 or 1, animate = A.quick, ease = A.ease_out, on_click = not off and o.on_click or nil,
    M.text(o.label, T.label, tone[3], { animate = A.quick, ease = A.ease_out }),
  }
end

function M.switch(on, toggle, enabled)
  local off = enabled == false
  return row {
    w = 32, h = 18, pad_left = 3, radius = T.radius, bg = on and T.active_fill or T.bg3, border = on and "#a9b6654d" or nil,
    opacity = off and 0.4 or 1, animate = A.fade, ease = A.ease_out, cursor = "pointer", hit_left = 4, hit_right = 4, on_click = not off and toggle or nil,
    row {
      w = 12, h = 12, radius = 2, bg = on and T.accent or T.grey1, hover_bg = not on and not off and T.grey2 or nil,
      x = on and 14 or 0, animate = A.settle, ease = A.spring,
    },
  }
end
-- The switch of a header, in its 42 by 28 slot.
function M.header_switch(on, toggle, enabled)
  return row { w = 42, h = 28, justify = "center", M.switch(on, toggle, enabled) }
end

-- Mutually exclusive options: { value, label }, with a spring-sliding active pill.
function M.segmented(o)
  local h = o.small and 20 or 28
  local char_w = o.small and 6.8 or 8.0
  local n = #o.options
  if n == 0 then return row {} end
  local weights, sum = {}, 0
  for i, option in ipairs(o.options) do
    weights[i] = 16 + #option[2] * char_w
    sum = sum + weights[i]
  end
  local total_w = o.w or math.ceil(sum + 2 * (n - 1) + 4)
  local avail = math.max(1, total_w - 4 - 2 * (n - 1))
  local widths, used = {}, 0
  for i = 1, n do
    local w = i == n and math.max(1, avail - used) or math.floor(avail * weights[i] / sum + 0.5)
    widths[i] = w
    used = used + w
  end
  local active_x, active_w, found = 0, 0, false
  local cursor_x, buttons = 0, { gap = 2 }
  for i, option in ipairs(o.options) do
    local on, w = option[1] == o.current, widths[i]
    if on then active_x, active_w, found = cursor_x, w, true end
    cursor_x = cursor_x + w + 2
    buttons[#buttons + 1] = button {
      key = tostring(option[1]), w = w, h = h, radius = 2,
      hover_bg = not on and T.bg2 or nil, animate = A.quick, ease = A.ease_out,
      on_click = function() o.on_select(option[1]) end,
      M.text(option[2], o.small and T.caption or T.label, on and T.accent or T.grey2, {
        hover_color = not on and T.fg0 or nil, animate = A.fade, ease = A.ease_out,
      }),
    }
  end
  return stack {
    w = total_w, pad = 2, radius = T.radius, bg = T.bg1,
    row {
      key = "pill", align_self = "start", valign = "center",
      x = active_x, w = active_w, h = h, radius = 2,
      bg = T.active_fill, opacity = found and 1 or 0,
      animate = A.settle, ease = A.spring,
    },
    row(buttons),
  }
end

local function by_load(ratio) return ratio >= 0.9 and T.critical or ratio >= 0.7 and T.warning or T.accent end

-- Thin gauge. Without `color` it turns yellow and red as it fills.
function M.meter(value, o)
  o = o or {}
  value = math.max(0, math.min(1, value))
  return meter {
    value = value, color = o.color or by_load(value), track = T.bg3, radius = 2, clip = true,
    w = o.w, h = o.h or 6, grow = o.grow, fill_animate = o.animate or A.gauge, fill_ease = A.gauge_spring,
  }
end

-- 30 px slider whose fill is the value: yellow above `over`, gray when muted.
-- The icon is a separate button when there is an `on_icon`.
function M.fill_slider(o)
  local low, high = o.from or 0, o.to or 1
  local ratio = math.max(0, math.min(1, (o.value - low) / math.max(0.001, high - low)))
  local over = not o.muted and o.over and o.value > o.over
  local edge = o.muted and T.grey0 or over and T.warning or T.accent
  local live, h = o.enabled ~= false and o.on_change ~= nil, o.h or S.slider_height
  local n = {
    key = o.key, h = h, grow = o.grow, radius = T.radius, clip = true, track = o.track or T.bg1, value = ratio,
    fill_animate = A.settle, fill_ease = A.spring, animate = A.fade, ease = A.ease_out, slide = A.settle,
    enter = o.enter == nil and A.block_enter or o.enter or nil, leave = o.key and A.row_leave or nil,
    color = o.muted and T.bg2 or over and T.warn_fill or T.active_fill, knob = ratio > 0 and 2 or nil, knob_color = edge,
    border_width = 1, hover_border = live and T.bg3 or nil, opacity = o.enabled == false and 0.4 or 1,
    row {
      h = h, pad_right = 10, gap = 4,
      o.icon and row {
        w = 32, h = h, justify = "center", cursor = o.on_icon and "pointer" or nil, on_click = o.on_icon,
        M.icon(o.icon, T.icon, o.muted and T.grey1 or over and T.warning or T.fg1, {
          hover_color = o.on_icon and not o.muted and not over and T.accent or nil, animate = A.quick, ease = A.ease_out,
        }),
      } or spacer(6),
      row {
        grow = 1, shrink = 1, gap = 6,
        M.text(o.label or "", T.label, T.fg0),
        o.sublabel and o.sublabel ~= "" and M.caption(o.sublabel),
      },
      spacer(4),
      M.text(o.text or "", T.label, T.grey2, { shrink = 0 }),
    },
  }
  if live then
    n.cursor = "ew"
    n.on_change = function(v) o.on_change(low + v * (high - low)) end
    return slider(n)
  end
  -- Without a handler it is only a drawing, so it must not grab the pointer.
  return stack {
    key = n.key, h = h, grow = n.grow, radius = n.radius, clip = true, bg = n.track, opacity = n.opacity,
    animate = A.fade, ease = A.ease_out, enter = n.enter,
    row {
      h_frac = 1, w_frac = ratio, justify = "end", bg = n.color, animate = A.settle, ease = A.spring,
      ratio > 0 and row { w = 2, h = h, bg = edge, animate = A.fade, ease = A.ease_out },
    },
    n[1],
  }
end

-- List row: icon, text with a sublabel, detail and controls. `hover_detail` replaces the
-- detail under the pointer.
function M.list_row(o)
  local live = o.on_click ~= nil
  local detail = o.detail or ""
  local out = {
    key = o.key, h = o.h or S.row_height, pad_x = 10, gap = 10, radius = T.radius,
    bg = o.selected and T.active_fill or o.expanded and T.bg1 or nil,
    hover_bg = live and (o.selected and T.active_hover or T.bg1) or nil, press_bg = live and not o.selected and T.bg2 or nil,
    animate = A.quick, ease = A.ease_out, slide = A.settle, enter = o.enter or A.block_enter, leave = o.key and A.row_leave or nil,
    cursor = live and "pointer" or nil, on_click = o.on_click, on_right_click = o.on_right_click,
    o.icon and M.icon(o.icon, 17, o.selected and T.accent or o.icon_color or T.grey2, { w = 18, animate = A.fade, ease = A.ease_out }),
    col {
      grow = 1, shrink = 1,
      M.text(o.label, T.label, o.selected and T.fg1 or T.fg0, { weight = o.selected and 600 or 400, animate = A.fade, ease = A.ease_out }),
      o.sublabel and o.sublabel ~= "" and M.caption(o.sublabel, o.selected and T.grey2 or T.grey1),
    },
  }
  local tail = { gap = 6, shrink = 0 }
  if o.hover_detail then
    tail[1] = stack {
      align = "center",
      M.caption(detail, o.selected and T.grey2 or T.grey1, { show = "idle", align_self = "end", shrink = 0, animate = A.quick, ease = A.ease_out }),
      M.caption(o.hover_detail, T.accent, { show = "hover", align_self = "end", shrink = 0, animate = A.quick, ease = A.ease_out }),
    }
  elseif detail ~= "" then
    tail[1] = M.caption(detail, o.selected and T.grey2 or T.grey1, { shrink = 0 })
  end
  if o.trailing then tail[#tail + 1] = o.trailing end
  if #tail > 0 then out[#out + 1] = row(tail) end
  return row(out)
end

-- Row that opens another menu.
function M.link_row(o)
  return row {
    key = o.key, h = 32, pad_left = 10, pad_right = 4, radius = T.radius, bg = T.bg1, hover_bg = T.bg2, press_bg = T.bg3,
    animate = A.quick, ease = A.ease_out, slide = A.settle, enter = A.block_enter, cursor = "pointer", on_click = o.on_click,
    M.icon(o.icon, T.icon, o.icon_color or T.grey2, { animate = A.fade, ease = A.ease_out }), spacer(10),
    M.text(o.label, T.label, T.fg0, { grow = 1, shrink = 1 }), spacer(8),
    M.caption(o.detail or "", T.grey1), spacer(4),
    M.icon("󰅂", 14, T.grey1, { w = 22, hover_color = T.fg1, animate = A.quick, ease = A.ease_out }),
  }
end

function M.section(title, o)
  o = o or {}
  local hover = o.on_click and T.fg1 or nil
  return row {
    key = o.key or "section:" .. title, h = 24, gap = 6, slide = A.settle, enter = A.block_enter, cursor = o.on_click and "pointer" or nil, on_click = o.on_click,
    M.caption(string.upper(title), T.grey1, { weight = 600, tracking = 0.7, grow = 1, hover_color = hover, animate = hover and A.quick or nil, ease = hover and A.ease_out or nil }),
    o.note and o.note ~= "" and M.caption(o.note, T.grey1, { shrink = 0 }),
    o.trailing,
    o.on_click and M.icon("󰅂", 13, T.grey1, { hover_color = hover, animate = A.quick, ease = A.ease_out }),
  }
end

function M.kpi(label, value, color)
  return col {
    h = 42, grow = 1, w = 1, pad_x = 8, gap = 1, justify = "center", radius = T.radius, bg = T.bg1,
    M.caption(label), M.text(value, T.label, color or T.fg1, { weight = 600 }),
  }
end

-- Small title on the left and value on the right, for the telemetry panels.
function M.panel_heading(label, value, color)
  return row { h = 18, gap = 6, M.caption(label, T.grey1, { grow = 1 }), M.text(value, T.label, color or T.fg1, { weight = 600, shrink = 0 }) }
end

function M.empty(icon, title, detail)
  return col {
    pad_y = 18, gap = 3, align = "center",
    M.icon(icon, 28, T.bg4, { pad_bottom = 6 }),
    M.text(title, T.body, T.fg0, { weight = 600 }),
    M.caption(detail),
  }
end

-- Area graph of the last `samples` values. The ceiling follows the data, never less than `least`.
function M.sparkline(o)
  local top = o.least or 1
  for _, v in ipairs(o.values) do top = math.max(top, v) end
  for _, v in ipairs(o.secondary or {}) do top = math.max(top, v) end
  top = top * 1.15
  local function line(values, color, fill)
    if #values < 2 then return nil end
    local points = {}
    for i, v in ipairs(values) do points[i] = v / top end
    return graph { points = points, color = color, fill = fill, w_frac = (#values - 1) / (o.samples - 1), align_self = "end", h = o.h }
  end
  return stack { h = o.h, line(o.values, o.color, o.fill), o.secondary and line(o.secondary, o.secondary_color) }
end

-- Text field with a frame.
function M.field(o)
  return row {
    h = o.h or 28, grow = o.grow, shrink = 1, pad_x = o.pad or 8, gap = 10, radius = T.radius,
    bg = o.bg or T.bg0, border = o.border or T.accent, animate = A.fade, ease = A.ease_out,
    o.icon and M.icon(o.icon, T.icon, T.grey0, { w = T.icon, shrink = 0 }),
    -- Size the input from the available space, not the text it contains.
    input {
      key = "field", w = 0, grow = 1, text = o.text, placeholder = o.placeholder, placeholder_color = T.grey0, password = o.password, focus = true,
      color = T.fg1, selection_color = T.bg4, size = o.size or T.label, on_change = o.on_change, on_submit = o.on_submit, text_align = o.text_align,
    },
  }
end

return M
