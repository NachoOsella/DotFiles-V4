-- Application launcher: type, move with the arrows and press Enter. The ones used most come first.
local T, A, ui, util, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("lib.util"), require("services.popups")
local view = state { query = "", at = 1 }
local saved = persist("launcher", { used = {} })

local function uses(app) return saved.used[app.id] or 0 end
-- Lower is better; nil leaves it out.
local function rank(app, q)
  local name = app.name:lower()
  local at = name:find(q, 1, true)
  if at == 1 then return 1 end
  if at then return name:sub(at - 1, at - 1):match("[%s%-_.]") and 2 or 3 end
  local words = table.concat({ app.generic or "", app.comment or "", app.id, type(app.keywords) == "table" and table.concat(app.keywords, " ") or app.keywords or "" }, " "):lower()
  return words:find(q, 1, true) and 4 or nil
end
local function filtered()
  local q = view.query:match("^%s*(.-)%s*$"):lower()
  local found, score = {}, {}
  for _, app in ipairs(apps.list) do
    local r = q == "" and 1 or rank(app, q)
    if r then found[#found + 1] = app; score[app.id] = r end
  end
  table.sort(found, function(a, b)
    if score[a.id] ~= score[b.id] then return score[a.id] < score[b.id] end
    if uses(a) ~= uses(b) then return uses(a) > uses(b) end
    return a.name:lower() < b.name:lower()
  end)
  return found
end
local function launch(app)
  if not app then return end
  local used = {}
  for id, n in pairs(saved.used) do used[id] = n end
  used[app.id] = (used[app.id] or 0) + 1
  saved.used = used
  apps.launch(app.id)
  popups.close()
end

local entry = component(function(p)
  local app, current = p.item, p.current
  local icon = app.icon ~= "" and apps.icon(app.icon) or nil
  local detail = app.generic ~= "" and app.generic or app.comment
  return row {
    h = 40, pad_x = 10, gap = 10, radius = T.radius, hover_bg = not current and T.bg1 or nil, animate = A.micro, ease = A.ease_out, cursor = "pointer",
    on_click = function() launch(app) end,
    row { w = 24, h = 24, justify = "center", icon and image { src = icon, w = 24, h = 24 } or ui.icon("󰣆", T.icon_large, T.grey1) },
    ui.text(app.name, T.body, current and T.fg1 or T.fg0, { weight = current and 600 or 400, grow = 1, shrink = 1, animate = A.micro, ease = A.ease_out }),
    detail ~= "" and ui.caption(detail, current and T.grey2 or T.grey1, { max_w = 220 }),
  }
end)
local results = component(function()
  local found = filtered()
  if #found == 0 then return row { h = 60, justify = "center", ui.text("Nothing found", T.body, T.grey0) } end
  return list {
    items = found, h = 420, gap = 2, selected = view.at, row = 40, mark = { bg = T.active_fill, radius = T.radius, animate = true, ease = A.spring },
    render = function(app, i) return entry { key = app.id, item = app, current = i == view.at } end,
  }
end)

popups.menu {
  name = "launcher", keyboard = true, width = 540, title = "Applications",
  body = function()
    return {
      ui.field {
        h = 34, pad = 10, bg = T.bg1, icon = "󰍉", size = T.body, placeholder = "Search applications", text = view.query,
        on_change = function(s) view.query, view.at = s, 1 end, on_submit = function() launch(filtered()[view.at]) end,
      },
      results(), ui.caption("Enter open  ·  Esc close", T.grey0),
    }
  end,
  on_key = function(key)
    local n = #filtered()
    if key == "Down" or key == "Tab" then view.at = math.max(1, math.min(n, view.at + 1)) return true end
    if key == "Up" or key == "shift+Tab" then view.at = math.max(1, view.at - 1) return true end
  end,
  on_open = function() view.query, view.at = "", 1 end,
}
