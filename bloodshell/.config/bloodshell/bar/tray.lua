-- Tray. Each program's menu is drawn with the bar colors.
local T, S, ui = require("theme"), require("settings"), require("lib.ui")
local popups = require("services.popups")
local open = state { item = nil, screen = nil, path = {} }
local M = {}

local function close()
  if open.item then tray.close_menu(open.item) end
  open.item, open.path = nil, {}
end
local function show(item, screen)
  if open.item == item.id then return close() end
  close()
  popups.close()
  tray.open_menu(item.id)
  open.item, open.screen = item.id, screen
end

-- One menu at a time, including the bar menus and the screenshot.
watch(function() return popups.is_any() end, function(on) if on then close() end end)

local function source(item)
  -- A name is looked up in the theme; a path or the pixels sent by the program are used as they are.
  return (item.icon:sub(1, 1) == "/" or item.icon:sub(1, 4) == "mem:") and item.icon or apps.icon(item.icon) or ""
end

M.view = component(function(m)
  if #tray.items == 0 then return {} end
  local out = { gap = 2, pad_x = 2 }
  for _, item in ipairs(tray.items) do
    local function menu() if item.menu then show(item, m.name) else tray.activate(item.id, 0, 0) end end
    out[#out + 1] = row {
      key = "tray:" .. item.id, w = 26, h = S.chip_height, justify = "center", radius = T.radius, hover_bg = T.hover, press_bg = T.pressed, cursor = "pointer", hit_top = 4, hit_bottom = 4,
      on_click = item.only_menu and menu or function() tray.activate(item.id, 0, 0) end,
      on_right_click = menu, on_middle_click = function() tray.secondary(item.id, 0, 0) end,
      on_wheel = function(steps) tray.scroll(item.id, steps) end,
      image { src = source(item), w = 15, h = 15 },
    }
  end
  return row(out)
end)

-- The open submenu is the one at the end of `path`.
local function level()
  local node = tray.menus[open.item]
  for _, id in ipairs(open.path) do
    local inner
    for _, c in ipairs(node and node.children or {}) do if c.id == id then inner = c end end
    if not inner then break end
    node = inner
  end
  return node
end

local function entry(e)
  if e.separator then return row { h = 1, bg = T.border } end
  local sub = e.children and #e.children > 0
  return row {
    h = 28, pad_x = 8, gap = 8, radius = T.radius, hover_bg = e.enabled and T.hover or nil, opacity = e.enabled and 1 or 0.4,
    cursor = e.enabled and "pointer" or nil,
    on_click = e.enabled and function()
      if sub then
        local path = {}
        for i, id in ipairs(open.path) do path[i] = id end
        path[#path + 1] = e.id
        open.path = path
      else
        tray.menu_click(open.item, e.id)
        close()
      end
    end or nil,
    e.toggle and ui.icon(e.checked and "󰄬" or "", 14, T.accent, { w = 14 }),
    ui.text(e.label, T.label, T.fg0, { grow = 1 }),
    sub and ui.icon("󰅂", 14, T.grey1),
  }
end

popup {
  name = "traymenu", parent = "bar", each = "monitor", offset = S.popup_margin, width = 240 + 2 * S.popup_margin, keyboard = true,
  anchor_to = function() return "tray:" .. (open.item or "") end,
  visible = function(m) return open.item ~= nil and open.screen == m.name and level() ~= nil end,
  on_close = close,
  view = function()
    local out = { bg = T.surface, border = T.frame, radius = T.radius, pad = 4, gap = 2, animate = S.fast, enter = { opacity = 0, y = -6 }, exit = { opacity = 0, y = -6 } }
    if #open.path > 0 then
      out[1] = row {
        h = 28, pad_x = 8, gap = 8, radius = T.radius, hover_bg = T.hover, cursor = "pointer", ui.icon("󰅁", 14, T.grey1), ui.text("Back", T.label, T.grey2),
        on_click = function()
          local path = {}
          for i = 1, #open.path - 1 do path[i] = open.path[i] end
          open.path = path
        end,
      }
    end
    for _, e in ipairs((level() or {}).children or {}) do if e.visible then out[#out + 1] = entry(e) end end
    return popups.framed(col(out))
  end,
}
return M
