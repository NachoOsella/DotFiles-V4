-- One menu at a time. Menus opened from another one (control center → network) are stacked, so Back
-- and Escape return to where you were.
local T, S, ui, inbox = require("theme"), require("settings"), require("lib.ui"), require("services.inbox")
local M = {}

local s = state { active = nil, screen = nil, stack = {} }
-- There is a wait between closing one menu and opening the next: this is the one coming next.
local pending = state { name = nil, screen = nil }
local switching
-- Where the pointer is, to close when it leaves. Nothing is drawn from this, so it does not need `state`.
local inside, chip, entered, leaving, anchored = false, nil, false, nil, nil

function M.screen() return s.screen end
function M.can_go_back() return #s.stack > 0 end
function M.is_open(name, screen) return s.active == name and (not screen or s.screen == screen) end
function M.is_any() return s.active ~= nil end
-- The menu opened from the bar: its module stays highlighted even after entering another one.
local function root() return s.stack[1] or s.active or pending.name end
function M.is_root(name, screen) return root() == name and (s.screen or pending.screen) == screen end

local function reset_pointer()
  inside, entered = false, false
  if leaving then leaving:stop(); leaving = nil end
end

function M.close()
  if switching then switching:stop(); switching = nil end
  s.stack, s.active, s.screen = {}, nil, nil
  pending.name, pending.screen = nil, nil
end

function M.open(name, screen)
  s.stack = {}
  if not s.active then
    s.active, s.screen = name, screen
    return
  end
  pending.name, pending.screen = name, screen
  s.active, s.screen = nil, nil
  if switching then switching:stop() end
  switching = timer(60, function()
    switching = nil
    s.active, s.screen = pending.name, pending.screen
    pending.name, pending.screen = nil, nil
  end)
end

function M.toggle(name, screen)
  if M.is_root(name, screen) then M.close() else M.open(name, screen) end
end

-- Opens `name` in place of the current one and remembers it.
function M.push(name)
  if not s.active then return end
  local stack = {}
  for i, v in ipairs(s.stack) do stack[i] = v end
  stack[#stack + 1] = s.active
  s.stack, s.active = stack, name
end

function M.back()
  local n = #s.stack
  if n == 0 then return M.close() end
  local previous, stack = s.stack[n], {}
  for i = 1, n - 1 do stack[i] = s.stack[i] end
  s.stack, s.active = stack, previous
end

function M.focused_screen()
  return hypr.focused_monitor ~= "" and hypr.focused_monitor or M.first_screen
end

-- Closes by itself 700 ms after the pointer leaves the menu and its module, if it had entered.
local function check_pointer()
  if leaving then leaving:stop(); leaving = nil end
  if s.active and entered and not inside and chip ~= anchored then
    -- Not in the middle of an answer.
    leaving = timer(700, function() leaving = nil; if not (inbox.reply.item and not inbox.reply.toast) then M.close() end end)
  end
end
function M.hover_chip(name, on)
  if on then chip = name elseif chip == name then chip = nil end
  check_pointer()
end

-- Clear room around a menu, so it never touches the edge of the screen. The space above it is the
-- popup's `offset`. The room below also keeps the bottom line: at a fractional scale the last row of
-- pixels of a surface can be cut off.
function M.framed(node) return col { pad = { 0, S.popup_margin, S.popup_margin, S.popup_margin }, node } end

-- The room below alone, for a surface that is not a menu.
function M.below(node) return col { pad = { 0, 0, 2, 0 }, node } end

-- menu { name, anchor = "clock", width, keyboard, title, detail, actions, body = f(monitor), on_open,
--        on_close, on_key }
-- Menus opened from the control center stay under their module.
function M.menu(o)
  local function anchor()
    local at = #s.stack > 0 and o.anchor and "control" or o.anchor and (type(o.anchor) == "function" and o.anchor() or o.anchor) or "center"
    anchored = at
    return at
  end
  if o.on_open or o.on_close then
    watch(function() return M.is_open(o.name) end, function(open)
      local f = open and o.on_open or not open and o.on_close
      if f then f() end
    end)
  end
  popup {
    name = o.name, parent = "bar", each = "monitor", anchor_to = anchor, offset = S.popup_margin, width = (o.width or S.popup_width) + 2 * S.popup_margin,
    keyboard = o.keyboard or false,
    visible = function(m) return M.is_open(o.name, m.name) end,
    on_close = function() if s.active == o.name then M.close() end end,
    on_key = o.keyboard and function(key)
      if o.on_key and o.on_key(key) then return end
      if key == "Escape" then M.back() end
    end or nil,
    view = function(m)
      local header = { h = S.header_height, gap = 2 }
      if M.can_go_back() then
        header[1] = row { x = -6, M.icon_back() }
      end
      header[#header + 1] = row {
        gap = 8, grow = 1, shrink = 1, x = M.can_go_back() and -4 or 0,
        ui.text(type(o.title) == "function" and o.title() or o.title, T.title, T.fg1, { weight = 600, shrink = 0 }),
        o.detail and ui.caption(type(o.detail) == "function" and o.detail() or o.detail),
      }
      header[#header + 1] = row { gap = 2, x = 4, o.actions and o.actions() }
      return M.framed(col {
        bg = T.surface, border = T.frame, radius = T.radius, pad = { 0, S.popup_padding, S.popup_padding, S.popup_padding }, gap = 8,
        animate = S.fast, enter = { opacity = 0, y = -6 }, exit = { opacity = 0, y = -6 },
        on_hover = function(on)
          inside = on
          if on then entered = true end
          check_pointer()
        end,
        row(header), o.body(m),
      })
    end,
  }
end
function M.icon_back()
  return ui.icon_button { icon = "󰅁", on_click = M.back }
end

watch(function() return s.active end, reset_pointer)
return M
