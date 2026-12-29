-- One menu at a time. Menus opened from another one (control center → network) are stacked, so Back
-- and Escape return to where you were.
local T, S, A, ui, inbox = require("theme"), require("settings"), require("lib.motion"), require("lib.ui"), require("services.inbox")
local M = {}

local s = state { active = nil, screen = nil, stack = {}, arrived = false, held = false }
-- There is a wait between closing one menu and opening the next: this is the one coming next.
local pending = state { name = nil, screen = nil }
local switching
-- Direction of the latest navigation ("open", "push", "back"), for spatial enter/exit motion.
local nav = "open"
-- Where the pointer is, to close when it leaves. Nothing is drawn from this, so it does not need `state`.
local arriving
local inside, chip, entered, leaving, anchored = false, nil, false, nil, nil

-- The screenshot sits over the open menu without closing it. Its layer takes the keyboard, which makes
-- Hyprland ask the menus to close: from `freeze` to `thaw` that is ignored. `hold` hides them meanwhile,
-- or their keyboard would win over the one of the screenshot; the frozen picture already shows them.
local frozen = false
function M.freeze() frozen = true end
function M.hold() s.held = true end
function M.held() return s.held end
function M.is_frozen() return frozen end

function M.screen() return s.screen end
function M.can_go_back() return #s.stack > 0 end
function M.is_open(name, screen) return s.active == name and (not screen or s.screen == screen) end
function M.current() return s.active end
function M.is_any() return s.active ~= nil end
-- The menu opened from the bar: its module stays highlighted even after entering another one.
local function root() return s.stack[1] or s.active or pending.name end
function M.is_root(name, screen) return root() == name and (s.screen or pending.screen) == screen end

local function reset_pointer()
  inside, entered = false, false
  if leaving then leaving:stop(); leaving = nil end
end

function M.thaw()
  -- The pointer has been elsewhere: the menu waits for it to come in again before closing by itself.
  reset_pointer()
  frozen, s.held = false, false
end

function M.close()
  if switching then switching:stop(); switching = nil end
  nav = "open"
  s.stack, s.active, s.screen = {}, nil, nil
  pending.name, pending.screen = nil, nil
end

function M.open(name, screen)
  s.stack = {}
  nav = "open"
  if not s.active then
    s.active, s.screen = name, screen
    return
  end
  pending.name, pending.screen = name, screen
  s.active, s.screen = nil, nil
  if switching then switching:stop() end
  switching = timer(70, function()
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
  nav = "push"
  s.stack, s.active = stack, name
end

function M.back()
  local n = #s.stack
  if n == 0 then return M.close() end
  local previous, stack = s.stack[n], {}
  for i = 1, n - 1 do stack[i] = s.stack[i] end
  nav = "back"
  s.stack, s.active = stack, previous
end

function M.focused_screen()
  return hypr.focused_monitor ~= "" and hypr.focused_monitor or M.first_screen
end

-- Closes by itself 700 ms after the pointer leaves the menu and its module, if it had entered.
-- Not the ones that open with a shortcut, in the center: they are for typing, and as the results shrink
-- the menu moves away from a pointer that is still.
local function check_pointer()
  if leaving then leaving:stop(); leaving = nil end
  if s.active and anchored ~= "center" and not frozen and entered and not inside and chip ~= anchored then
    -- Not in the middle of an answer.
    leaving = timer(700, function() leaving = nil; if not (inbox.reply.item and not inbox.reply.toast) then M.close() end end)
  end
end
function M.hover_chip(name, on)
  if on then chip = name elseif chip == name then chip = nil end
  check_pointer()
end

local MARGIN, R = S.popup_margin, T.radius_float
-- The curve that joins the side of a menu to the bar. It overlaps the menu by a pixel: at a fractional
-- scale a line of what is behind would show between them.
local function curve(left)
  local w = R + 1
  local d = left and ("M 0 0 L %d 0 L %d %d L %d %d Q %d 0 0 0 Z"):format(w, w, R, R, R, R)
    or ("M %d 0 L 0 0 L 0 %d L 1 %d Q 1 0 %d 0 Z"):format(w, R, R, w)
  return canvas {
    w = w, h = R, valign = "start", align_self = left and "start" or "end", x = left and MARGIN - R or R - MARGIN,
    animate = A.quick, ease = A.ease_out, enter = { opacity = 0 }, exit = { opacity = 0 },
    draw = { { "path", d, T.surface } },
  }
end

-- A menu is a piece of the bar that unfolds: same color, no line, and one pixel over it so no seam shows.
M.offset = -1
function M.drop(n)
  n.bg, n.radius, n.corners, n.clip, n.shadow = T.surface, R, "bottom", true, T.shadow
  n.wipe_from = "top"
  return stack { col { pad = { 0, MARGIN, MARGIN + 4, MARGIN }, col(n) }, curve(true), curve(false) }
end

-- What floats on its own. Its window needs `M.room` more pixels of width, for the shadow.
M.room = 2 * MARGIN
function M.float(node) return col { pad = { MARGIN, MARGIN, MARGIN + 4, MARGIN }, node } end
function M.raise(n)
  n.bg, n.radius, n.shadow = n.bg or T.raised, R, T.shadow
  return n
end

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
    name = o.name, parent = "bar", each = "monitor", anchor_to = anchor, offset = M.offset, width = (o.width or S.popup_width) + 2 * S.popup_margin,
    keyboard = o.keyboard or false,
    visible = function(m) return not s.held and M.is_open(o.name, m.name) end,
    on_close = function() if not frozen and s.active == o.name then M.close() end end,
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
      -- Going to another menu, the piece stays on the bar and what moves is its content.
      local side = nav == "push" and A.push_enter or nav == "back" and A.back_enter or nil
      return M.drop {
        pad = { 0, S.popup_padding, S.popup_padding, S.popup_padding },
        -- Once it is in place it takes the shorter curve, so it leaves quicker than it came, like the windows.
        animate = s.arrived and A.quick or A.settle, ease = s.arrived and A.ease_out or A.spring,
        enter = not s.arrived and (side and A.swap_enter or A.menu_enter) or nil, exit = M.can_go_back() and A.swap_exit or A.menu_exit,
        on_hover = function(on)
          inside = on
          if on then entered = true end
          check_pointer()
        end,
        col { gap = 8, animate = A.settle, ease = A.spring, enter = not s.arrived and side or nil, row(header), o.body(m) },
      }
    end,
  }
end
function M.icon_back()
  return ui.icon_button { icon = "󰅁", on_click = M.back }
end

watch(function() return s.active end, function(name)
  reset_pointer()
  if arriving then arriving:stop(); arriving = nil end
  s.arrived = false
  if name then arriving = timer(A.settle + 40, function() arriving = nil; s.arrived = true end) end
end)
return M
