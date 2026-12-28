-- Notifications: the ones still unhandled and the ones shown as toasts.
local util = require("lib.util")
local saved = persist("inbox", { dnd = false })
local M = state { dnd = saved.dnd, toasts = {} }
watch(function() return M.dnd end, function(on) saved.dnd = on end)
notifications.keep()

function M.count() return #notifications.list end
-- By app, newest first.
function M.groups()
  local by, out = {}, {}
  for _, n in ipairs(notifications.list) do
    local app = n.app ~= "" and n.app or "System"
    if not by[app] then by[app] = { app = app, entries = {} }; out[#out + 1] = by[app] end
    local e = by[app].entries
    e[#e + 1] = n
  end
  return out
end

-- Critical ones are also shown in do-not-disturb mode.
notifications.on("added", function(n)
  local rest = util.filter(M.toasts, function(t) return t.id ~= n.id end)
  if not M.dnd or n.urgency == 2 then M.toasts = util.prepend(n, rest, 3) end
end)
function M.hide_toast(id) M.toasts = util.filter(M.toasts, function(t) return t.id ~= id end) end
notifications.on("closed", M.hide_toast)

function M.dismiss_group(app)
  for _, g in ipairs(M.groups()) do
    if g.app == app then for _, n in ipairs(g.entries) do notifications.dismiss(n.id) end end
  end
end
function M.clear()
  for _, n in ipairs(notifications.list) do notifications.dismiss(n.id) end
  M.toasts = {}
end
function M.toggle_dnd() M.dnd = not M.dnd end

function M.ago(at)
  local s = math.max(0, time.now() - at)
  if s < 60 then return "now" end
  if s < 3600 then return math.floor(s / 60) .. "m" end
  if s < 86400 then return math.floor(s / 3600) .. "h" end
  return time.format("%-d %b", at)
end
-- Only the app icon; the image it attaches is handled separately.
function M.icon(n)
  local name = n.icon
  if name:sub(1, 1) == "/" or name:sub(1, 5) == "file:" then return name end
  if name ~= "" then return apps.icon(name) end
  local app = n.desktop_entry ~= "" and apps.find(n.desktop_entry) or n.app ~= "" and apps.find(n.app)
  return app and app.icon ~= "" and apps.icon(app.icon) or nil
end

ipc.on("notifications", "toggleDoNotDisturb", function() M.toggle_dnd(); return M.dnd end)
ipc.on("notifications", "clear", M.clear)
return M
