local T, A, ui, inbox, popups, weather = require("theme"), require("lib.motion"), require("lib.ui"), require("services.inbox"), require("services.popups"), require("services.weather")
local view = state { offset = 0 }
-- Which way the month moved, so the new one comes from that side. 0 when the menu opens.
local way = 0
local function go(to)
  if to == view.offset then return end
  way = to > view.offset and 1 or -1
  view.offset = to
end
local DAYS = { "Mo", "Tu", "We", "Th", "Fr", "Sa", "Su" }

-- The first day of the month shown. `time.epoch` accepts extra days, so adding days is enough.
local function month()
  local now = time.date()
  local index = now.year * 12 + now.month - 1 + view.offset
  return math.floor(index / 12), index % 12 + 1
end
local function week(y, m, d) return tonumber(time.format("%V", time.epoch(y, m, d, 12))) end

local grid_view = component(function()
  local now, y, m = time.date(), month()
  local first = time.date(time.epoch(y, m, 1, 12)).weekday - 1
  local last = time.date(time.epoch(m == 12 and y + 1 or y, m == 12 and 1 or m + 1, 0, 12)).day
  local rows, this_week = math.ceil((first + last) / 7), view.offset == 0 and week(now.year, now.month, now.day)

  local head = { gap = 2, h = 22, spacer(26) }
  for _, d in ipairs(DAYS) do head[#head + 1] = ui.caption(d, T.grey0, { grow = 1, w = 1, text_align = "center" }) end
  -- The names of the days stay; only the weeks slide.
  local out = { key = "month:" .. view.offset, gap = 2, animate = A.travel, ease = A.travel_spring, enter = way ~= 0 and { opacity = 0, x = 28 * way } or nil }
  for r = 0, rows - 1 do
    local n = week(y, m, 1 - first + r * 7)
    local line = { gap = 2, h = 30, ui.caption(n, n == this_week and T.accent or T.grey0, { w = 26, text_align = "center" }) }
    for c = 1, 7 do
      local day = c - first + r * 7
      local inside = day >= 1 and day <= last
      local today = inside and view.offset == 0 and day == now.day
      line[#line + 1] = row {
        grow = 1, w = 1, h = 30, justify = "center", radius = T.radius, bg = today and T.active_fill or nil, hover_bg = today and T.active_hover or T.bg1, animate = A.quick, ease = A.ease_out,
        ui.text(inside and day or time.date(time.epoch(y, m, day, 12)).day, T.body, today and T.accent or not inside and T.bg4 or c >= 6 and T.grey1 or T.fg0, { weight = today and 700 or 400 }),
      }
    end
    out[#out + 1] = row(line)
  end
  return col { gap = 2, row(head), col { clip = true, col(out) } }
end)
-- Always the same height, with or without an answer, so the menu does not grow while open.
local sky = component(function()
  local now, ready = weather.now, weather.ready()
  return row {
    h = 44, pad_x = 10, gap = 10, radius = T.radius, bg = T.bg1, slide = A.settle,
    ui.icon(ready and weather.icon() or "󰖐", T.icon_large, ready and T.fg0 or T.grey0),
    col {
      grow = 1, shrink = 1,
      ui.text(ready and now.temp .. "°  " .. weather.text() or "Weather", T.label, ready and T.fg1 or T.grey1, { weight = 600 }),
      ui.caption(ready and "Feels " .. now.feels .. "°  ·  " .. now.city or "No data yet"),
    },
    ready and ui.caption(now.low .. "° / " .. now.high .. "°", T.grey2, { shrink = 0 }),
  }
end)
local unread = component(function()
  local n = inbox.count()
  return ui.link_row {
    key = "unread",
    icon = inbox.dnd and "󰂛" or "󰂚", label = n > 0 and n .. (n == 1 and " notification" or " notifications") or "No notifications",
    detail = inbox.dnd and "Do not disturb" or "", on_click = function() popups.push("notifications") end,
  }
end)

popups.menu {
  name = "calendar", anchor = "calendar", width = 380,
  title = function()
    local y, m = month()
    return time.format("%B %Y", time.epoch(y, m, 1, 12))
  end,
  detail = function() return "week " .. tonumber(time.format("%V")) end,
  actions = function()
    return {
      view.offset ~= 0 and ui.text_button { label = "Today", on_click = function() go(0) end },
      ui.icon_button { icon = "󰅁", on_click = function() go(view.offset - 1) end },
      ui.icon_button { icon = "󰅂", on_click = function() go(view.offset + 1) end },
    }
  end,
  body = function()
    return {
      row { h = 32, gap = 10, align = "baseline", ui.text(time.format("%H:%M"), T.display, T.fg1, { weight = 700 }), ui.text(time.format("%A, %-d %B"), T.body, T.grey2) },
      grid_view(), sky(), unread(),
    }
  end,
  on_open = function() way, view.offset = 0, 0 end,
}
