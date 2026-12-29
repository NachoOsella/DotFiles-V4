-- Clipboard history, with search and keyboard support.
local T, A, ui, util, clips, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("lib.util"), require("services.clips"), require("services.popups")
local view = state { query = "", at = 1 }

local function filtered()
  local q = view.query:match("^%s*(.-)%s*$"):lower()
  if q == "" then return clips.entries end
  return util.filter(clips.entries, function(e) return e.text:lower():find(q, 1, true) end)
end
local function choose(entry)
  if not entry then return end
  clips.restore(entry)
  popups.close()
end

local entry = component(function(p)
  local e, current = p.item, p.current
  local picture = e.image and clips.thumbnail(e)
  return row {
    h = e.image and 72 or 34, pad_x = 10, gap = 10, radius = T.radius, hover_bg = not current and T.bg1 or nil, animate = A.micro, ease = A.ease_out, cursor = "pointer",
    on_click = function() choose(e) end, on_middle_click = function() clips.remove(e) end,
    e.image and row { w = 84, h = 56, justify = "center", picture and image { src = picture, w = 84, h = 56 } },
    ui.text(e.text, e.image and T.caption or T.label, e.image and T.grey1 or current and T.fg1 or T.fg0, { grow = 1, animate = A.micro, ease = A.ease_out }),
  }
end)
local results = component(function()
  local found = filtered()
  if #found == 0 then return row { h = 60, justify = "center", ui.text(clips.loading and "Loading" or "Empty", T.body, T.grey0) } end
  return list {
    items = found, h = 420, gap = 2, selected = view.at, mark = { bg = T.active_fill, radius = T.radius, animate = true, ease = A.spring }, row = function(e) return e.image and 72 or 34 end,
    render = function(e, i) return entry { key = e.id, item = e, current = i == view.at } end,
  }
end)

popups.menu {
  name = "clipboard", keyboard = true, width = 540, title = "Clipboard",
  detail = function() return #clips.entries > 0 and #clips.entries .. " items" or "" end,
  actions = function() return #clips.entries > 0 and ui.text_button { label = "Clear all", on_click = clips.clear } or nil end,
  body = function()
    return {
      ui.field {
        h = 34, pad = 10, bg = T.bg1, icon = "󰍉", size = T.body, placeholder = "Search clipboard", text = view.query,
        on_change = function(s) view.query, view.at = s, 1 end, on_submit = function() choose(filtered()[view.at]) end,
      },
      results(), ui.caption("Enter paste  ·  Del remove  ·  Esc close", T.grey0),
    }
  end,
  on_key = function(key)
    if key == "Down" then view.at = math.min(#filtered(), view.at + 1) return true end
    if key == "Up" then view.at = math.max(1, view.at - 1) return true end
    if key == "Delete" then
      local e = filtered()[view.at]
      if e then clips.remove(e); view.at = math.max(1, math.min(view.at, #filtered())) end
      return true
    end
  end,
  on_open = function() view.query, view.at = "", 1; clips.refresh() end,
}
