-- Session. Reboot and power off ask for confirmation: press the same button or key again.
local T, A, ui, tel, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("services.telemetry"), require("services.popups")
local ask = state { action = nil }

local ACTIONS = {
  { "lock", "󰌾", "Lock", "L", session_lock },
  { "suspend", "󰤄", "Sleep", "S", { "systemctl", "suspend" } },
  { "logout", "󰍃", "Log out", "E", { "hyprctl", "dispatch", "hl.dsp.exit()" } },
  { "reboot", "󰜉", "Reboot", "R", { "systemctl", "reboot" }, T.warning, T.warn_fill },
  { "poweroff", "󰐥", "Off", "P", { "systemctl", "poweroff" }, T.critical, T.crit_fill },
}
local function request(a)
  if a[6] and ask.action ~= a[1] then ask.action = a[1] return end
  popups.close()
  if type(a[5]) == "function" then a[5]() else exec(a[5]) end
end

popups.menu {
  name = "power", anchor = "power", keyboard = true, title = "Session", detail = function() return tel.uptime() end,
  body = function()
    local out, warn = { gap = 6 }, nil
    for i, a in ipairs(ACTIONS) do
      local sure = ask.action == a[1]
      if sure then warn = a[6] end
      out[i] = stack {
        key = a[1], grow = 1, w = 1, h = 72, radius = T.radius, bg = sure and a[7] or T.bg1, hover_bg = not sure and T.bg2 or nil, press_bg = not sure and T.bg3 or nil, animate = A.fade, ease = A.ease_out,
        cursor = "pointer", on_click = function() request(a) end,
        ui.caption(sure and a[4] .. " again" or a[4], sure and a[6] or T.grey0, { align_self = "end", valign = "start", x = -5, y = 5, animate = A.fade, ease = A.ease_out }),
        col {
          h = 72, gap = 6, justify = "center", align = "center", y = 4,
          ui.icon(a[2], T.icon_large, sure and a[6] or T.fg0, { hover_color = not sure and a[6] or nil, animate = A.fade, ease = A.ease_out }), ui.caption(a[3], sure and a[6] or T.grey2, { animate = A.fade, ease = A.ease_out }),
        },
      }
    end
    return { row(out), ui.caption(warn and "Press it again to confirm. Esc cancels." or "Reboot and Off ask twice. Hypridle locks after 10 min.", warn or T.grey1, { animate = A.fade, ease = A.ease_out }) }
  end,
  on_key = function(key)
    if key == "Escape" and ask.action then ask.action = nil return true end
    for _, a in ipairs(ACTIONS) do if key:upper() == a[4] then request(a) return true end end
  end,
  on_open = function() ask.action = nil end, on_close = function() ask.action = nil end,
}
