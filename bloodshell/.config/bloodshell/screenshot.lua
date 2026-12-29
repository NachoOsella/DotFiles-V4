-- Screenshot and recording. The screen is frozen first, so the shot shows what was there when it
-- opened. Pick an area by dragging, or click a window or a monitor. It can also copy the text of an
-- area, or the color of a pixel.
local T, S, A, ui, popups, rec = require("theme"), require("settings"), require("lib.motion"), require("lib.ui"), require("services.popups"), require("services.recording")
local SCRIPTS = (env.HOME or "") .. "/.config/hypr/scripts"

local s = state { screen = nil, frame = nil, drag = nil, dragging = false, hover = nil, inside = false }
-- The windows on the visible desktop, in the coordinates of the frozen screen.
local windows, saving = {}, nil
local M = {}
-- It is not one more menu: whatever is open stays open, and comes out in the shot.
function M.is_open(screen) return s.screen ~= nil and (not screen or s.screen == screen) end
function M.open(screen) s.screen = screen end
function M.close() s.screen = nil end
function M.toggle(screen) if s.screen then M.close() else M.open(screen) end end
-- A menu opened meanwhile, with its shortcut, takes its place.
watch(function() return popups.is_any() and popups.current() end, function(name) if name and s.screen then M.close() end end)
local holding

local function failed(why)
  exec { "notify-send", "-a", "Screenshot", "-u", "critical", "Screenshot failed", why }
  M.close()
end

local function load_windows(clients, m)
  windows = {}
  for _, c in ipairs(json.decode(clients) or {}) do
    if c.mapped and not c.hidden and c.workspace.id == m.workspace then
      windows[#windows + 1] = { title = c.title ~= "" and c.title or c.class, x = c.at[1] - m.x, y = c.at[2] - m.y, w = c.size[1], h = c.size[2], floating = c.floating and 1 or 0, order = c.focusHistoryID }
    end
  end
  -- Floating windows are on top; among equals, the most recently used one comes first.
  table.sort(windows, function(a, b) if a.floating ~= b.floating then return a.floating > b.floating end return a.order < b.order end)
end

watch(function() return s.screen end, function(screen)
  if screen then
    popups.freeze()
    rec.record_mode, rec.requested = rec.requested, false
    for _, m in ipairs(hypr.monitors) do
      if m.name == screen then hypr.query("j/clients", function(text) load_windows(text, m) end) end
    end
    local path = (env.XDG_RUNTIME_DIR or "/tmp") .. "/bloodshell-freeze-" .. screen .. "-" .. math.floor(time.now() * 1000) .. ".ppm"
    capture(screen, path, function(ok)
      if not ok then return failed("Could not freeze the screen.") end
      if s.screen == screen then
        s.frame = path
        -- Once the picture is up, so the menu is not seen leaving.
        holding = timer(120, function() holding = nil; popups.hold() end)
      else exec { "rm", "-f", path }
      end
    end)
  else
    if holding then holding:stop(); holding = nil end
    popups.thaw()
    -- Each frame weighs about 6 MB: it is deleted, unless the script still needs it.
    if s.frame and saving ~= s.frame then exec { "rm", "-f", s.frame } end
    s.frame, s.drag, s.dragging, s.hover, s.inside, saving = nil, nil, false, nil, false, nil
    -- Copying text is a one-off: the next time it opens to take a picture.
    if rec.mode == "text" then rec.mode = "region" end
  end
end)

local function set_mode(mode)
  rec.mode, s.drag, s.dragging, s.hover = mode, nil, false, nil
  if mode == "text" then rec.record_mode = false end
end
local function toggle_record()
  if rec.recording then return end
  if rec.mode == "text" then set_mode("region") end
  rec.record_mode = not rec.record_mode
end
-- The modes where an area is dragged.
local function drags(mode) return mode == "region" or mode == "text" end

-- Saves the frozen frame and deletes it once the script has finished reading it.
local function save(args, action)
  saving = s.frame
  local cmd = { "sh", "-c", 'frame=$1; shift; "$@"; rm -f "$frame"', "sh", s.frame, SCRIPTS .. "/screenshot-all.sh", action or "--frozen", s.frame }
  for _, a in ipairs(args) do cmd[#cmd + 1] = tostring(a) end
  M.close()
  exec(cmd)
end
-- Nothing here has an `exit`: it would still be on screen by then. Live screen mode waits for the compositor to remove the layer on top.
local function live(f)
  M.close()
  timer(60, f)
end

local function round(v) return math.floor(v + 0.5) end
local function region(m, r)
  local x, y, w, h = round(r.x), round(r.y), round(r.w), round(r.h)
  if rec.mode == "text" then return save({ m.width, m.height, x, y, w, h }, "--text") end
  if rec.record_mode then return live(function() rec.start { "region", m.name, x, y, w, h } end) end
  save { m.width, m.height, x, y, w, h }
end
local function whole(m)
  if rec.record_mode then return live(function() rec.start { "monitor", m.name } end) end
  save {}
end
local function all()
  if rec.record_mode then return live(function() rec.start { "all" } end) end
  live(function() exec { SCRIPTS .. "/screenshot-all.sh" } end)
end

-- hyprpicker has its own magnifier, so it works on the live screen.
local function pick_color() live(function() exec { SCRIPTS .. "/screenshot-all.sh", "color" } end) end

local function window_at(x, y)
  for _, w in ipairs(windows) do if x >= w.x and x < w.x + w.w and y >= w.y and y < w.y + w.h then return w end end
end
local function selection()
  local d = s.drag
  return d and { x = math.min(d.x, d.to_x), y = math.min(d.y, d.to_y), w = math.abs(d.to_x - d.x), h = math.abs(d.to_y - d.y) }
end

local function on_pointer(m, x, y, stage)
  local mode = rec.mode
  if stage == "move" then
    s.inside = true
    if mode == "window" then s.hover = window_at(x, y) end
    if s.drag then s.drag = { x = s.drag.x, y = s.drag.y, to_x = x, to_y = y } end
  elseif stage == "start" then
    if drags(mode) then s.drag, s.dragging = { x = x, y = y, to_x = x, to_y = y }, true end
  elseif mode == "monitor" then
    whole(m)
  elseif mode == "window" then
    local w = window_at(x, y)
    if w then region(m, w) end
  else
    -- A tiny drag counts as an accidental click.
    local r = selection()
    if r and r.w >= 4 and r.h >= 4 then region(m, r) else s.drag, s.dragging = nil, false end
  end
end

-- Darkens everything except the selection.
local shade = component(function(p)
  local m, mode, edge = p.monitor, rec.mode, rec.record_mode and T.critical or T.accent
  if mode == "monitor" then
    if not s.inside then return row { w = m.width, h = m.height, bg = "#00000040", animate = A.fade, ease = A.ease_out } end
    return row { w = m.width, h = m.height, border = edge, border_width = 3, animate = A.fade, ease = A.ease_out }
  end
  local r = mode == "window" and s.hover or drags(mode) and selection() or nil
  local dark = "#00000080"
  if not r then return row { w = m.width, h = m.height, bg = dark } end
  local label = (mode == "window" and r.title .. "  " or "") .. round(r.w) .. " × " .. round(r.h)
  local below = r.y + r.h + 26 + 12 < m.height
  local glide = mode == "window"
  return stack {
    w = m.width, h = m.height,
    canvas {
      w = m.width, h = m.height,
      draw = {
        { "rect", 0, 0, m.width, r.y, dark }, { "rect", 0, r.y + r.h, m.width, m.height - r.y - r.h, dark },
        { "rect", 0, r.y, r.x, r.h, dark }, { "rect", r.x + r.w, r.y, m.width - r.x - r.w, r.h, dark },
      },
    },
    row {
      key = "selection-box", valign = "start", align_self = "start", x = r.x, y = r.y, w = r.w, h = r.h,
      border = edge, border_width = 2, animate = glide and A.quick or nil, ease = glide and A.spring or nil,
    },
    r.w > 0 and row {
      key = "selection-label", h = 26, pad_x = 8, radius = T.radius, bg = T.surface, border = T.frame,
      valign = "start", align_self = "start", x = r.x, y = below and r.y + r.h + 6 or math.max(8, r.y - 32),
      animate = glide and A.quick or nil, ease = glide and A.spring or nil,
      ui.caption(label, T.fg0, { max_w = 480 }),
    },
  }
end)

local toolbar = component(function()
  local mode, record, hidden = rec.mode, rec.record_mode, s.dragging
  local function b(o)
    o.height, o.pad = 36, 12
    return ui.icon_button(o)
  end
  local function choose(name, icon, label) return b { key = name, icon = icon, label = label, selected = mode == name, on_click = function() set_mode(name) end } end
  return stack {
    key = "toolbar", align_self = "center", valign = "start",
    y = hidden and S.bar_height + 4 or S.bar_height + 16, opacity = hidden and 0 or 1,
    bg = T.surface, border = T.frame, radius = T.radius, clip = true,
    animate = A.settle, ease = A.spring, enter = { opacity = 0, y = S.bar_height + 2 },
    on_drag = not hidden and function() end or nil,
    row {
      pad = 7, gap = 4,
      choose("region", "󰆞", "Region"), choose("window", "󰖲", "Window"), choose("monitor", "󰍹", "Screen"), b { key = "all", icon = "󰍺", label = "All", on_click = all },
      choose("text", "󰊄", "Text"), b { key = "color", icon = "󰈊", label = "Color", on_click = pick_color },
      row { w = 1, h = 36, bg = T.border },
      b { key = "mode", icon = record and "󰑋" or "󰄀", label = record and "Record" or "Photo", color = record and T.critical or T.fg0, enabled = not rec.recording, on_click = toggle_record },
      record and b {
        key = "sys-audio", icon = rec.system_audio and "󰕾" or "󰖁", selected = rec.system_audio,
        animate = A.settle, ease = A.spring, enter = { opacity = 0, x = -6 }, slide = A.settle,
        on_click = function() rec.system_audio = not rec.system_audio end,
      },
      record and b {
        key = "mic-audio", icon = rec.microphone and "󰍬" or "󰍭", selected = rec.microphone,
        animate = A.settle, ease = A.spring, enter = { opacity = 0, x = -6 }, slide = A.settle,
        on_click = function() rec.microphone = not rec.microphone end,
      },
    },
    row { h = 2, bg = record and T.critical or T.accent, valign = "start", animate = A.fade, ease = A.ease_out },
  }
end)

local KEYS = { r = "region", w = "window", s = "monitor", t = "text" }
overlay {
  name = "screenshot", namespace = "bloodshell:screenshot", each = "monitor", anchor = { "top", "bottom", "left", "right" }, reserve = -1, keyboard = "exclusive",
  visible = function(m) return M.is_open(m.name) and s.frame ~= nil end,
  on_key = function(key)
    local k = key:lower()
    if key == "Escape" then M.close()
    elseif KEYS[k] then set_mode(KEYS[k])
    elseif k == "a" then all()
    elseif k == "c" then pick_color()
    elseif key == "Tab" then toggle_record()
    elseif key == "Return" or key == "KP_Enter" then
      for _, m in ipairs(hypr.monitors) do if M.is_open(m.name) then whole { name = m.name } end end
    end
  end,
  view = function(m)
    return stack {
      image { src = s.frame, w = m.width, h = m.height, fit = "cover" },
      row { w = m.width, h = m.height, cursor = drags(rec.mode) and "crosshair" or "pointer",
        -- The engine gives the position from 0 to 1.
        on_move = function(x, y) on_pointer(m, x * m.width, y * m.height, "move") end,
        on_drag = function(x, y, stage) on_pointer(m, x * m.width, y * m.height, stage) end,
      },
      shade { monitor = m },
      -- The controls glide aside while an area is being dragged, so the whole screen can be seen.
      toolbar {},
    }
  end,
}
-- `screenshot-<monitor> screen` captures the monitor with the layer already open.
watch(function() return hypr.monitors end, function(list)
  for _, m in ipairs(list) do ipc.on("screenshot-" .. m.name, "screen", function() if s.frame and M.is_open(m.name) then whole(m) end end) end
end)
return M
