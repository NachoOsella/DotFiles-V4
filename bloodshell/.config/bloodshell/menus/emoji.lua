-- Emoji picker: search by name, pick with the arrows and Tab, and Enter copies it.
local T, A, ui, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("services.popups")
local view = state { query = "", at = 1, all = {} }
-- The database that comes with the rofi-emoji package.
local DATABASE = "/usr/share/rofi-emoji/all_emojis.txt"
local COLUMNS, CELL = 10, 44

local function load()
  if #view.all > 0 then return end
  file.read(DATABASE, function(text)
    if not text then
      exec { "notify-send", "-a", "Emoji", "Emoji picker unavailable", "Install rofi-emoji for the emoji database." }
      return popups.close()
    end
    local all = {}
    for line in text:gmatch("[^\n]+") do
      local glyph, _, _, name, keywords = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)$")
      -- Skin tone variants are left out, so a search gives each emoji once.
      if glyph and not name:find("skin tone", 1, true) then all[#all + 1] = { glyph, name, (name .. " " .. keywords):lower() } end
    end
    view.all = all
  end)
end

-- Every word of the search has to be there. Those that match the name come first.
local function filtered()
  local q = view.query:match("^%s*(.-)%s*$"):lower()
  if q == "" then return view.all end
  local first, rest = {}, {}
  for _, e in ipairs(view.all) do
    local hit = true
    for word in q:gmatch("%S+") do if not e[3]:find(word, 1, true) then hit = false break end end
    if hit then
      local out = e[2]:lower():find(q, 1, true) and first or rest
      out[#out + 1] = e
    end
  end
  for _, e in ipairs(rest) do first[#first + 1] = e end
  return first
end
local function choose(e)
  if not e then return end
  clipboard.copy(e[1])
  popups.close()
end

local results = component(function()
  local found = filtered()
  if #found == 0 then return row { h = 60, justify = "center", ui.text(#view.all == 0 and "Loading" or "Nothing found", T.body, T.grey0) } end
  local rows = {}
  for i = 1, #found, COLUMNS do rows[#rows + 1] = { from = i, id = i } end
  local at = math.min(view.at, #found)
  return col {
    gap = 8,
    list {
      items = rows, h = 6 * CELL, selected = math.floor((at - 1) / COLUMNS) + 1, row = CELL,
      mark = { bg = T.active_fill, radius = T.radius, w = CELL, x = (at - 1) % COLUMNS * CELL, align_self = "start", animate = true, ease = A.spring },
      render = function(r)
        local out = { key = r.id, h = CELL }
        for i = r.from, math.min(#found, r.from + COLUMNS - 1) do
          out[#out + 1] = row {
            key = i, w = CELL, h = CELL, justify = "center", radius = T.radius, cursor = "pointer",
            hover_bg = i ~= at and T.bg1 or nil, animate = A.micro, ease = A.ease_out,
            on_click = function() choose(found[i]) end,
            text { found[i][1], size = 24 },
          }
        end
        return row(out)
      end,
    },
    ui.caption(found[at][2], T.grey2),
  }
end)

popups.menu {
  name = "emoji", keyboard = true, width = COLUMNS * CELL + 20, title = "Emoji",
  body = function()
    return {
      ui.field {
        h = 34, pad = 10, bg = T.bg1, icon = "󰍉", size = T.body, placeholder = "Search emoji", text = view.query,
        on_change = function(s) view.query, view.at = s, 1 end, on_submit = function() choose(filtered()[view.at]) end,
      },
      results(), ui.caption("Enter copy  ·  Tab next  ·  Esc close", T.grey0),
    }
  end,
  on_key = function(key)
    local n = #filtered()
    local step = ({ Down = COLUMNS, Up = -COLUMNS, Tab = 1, ["shift+Tab"] = -1, Right = 1, Left = -1 })[key]
    if not step then return end
    view.at = math.max(1, math.min(n, view.at + step))
    return true
  end,
  on_open = function() view.query, view.at = "", 1; load() end,
}
