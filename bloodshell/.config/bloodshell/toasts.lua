-- Toasts: top right of the focused monitor, three at a time.
local S, A, inbox, popups, card = require("settings"), require("lib.motion"), require("services.inbox"), require("services.popups"), require("card")

toast_stack {
  name = "toasts", namespace = "bloodshell:notifications", each = "monitor", anchor = { "top", "right" },
  margin = { top = 0 }, width = 420 + popups.room, gap = -S.popup_margin - 8, ms = A.travel, ease = A.travel_spring, enter = A.toast_enter, exit = A.toast_exit,
  -- While one is being answered, the reply layer takes their place.
  visible = function(m) return popups.focused_screen() == m.name and not (inbox.reply.item and inbox.reply.toast) end,
  items = function() return inbox.toasts end,
  render = function(n)
    -- Critical ones wait until they are handled, unless the app has asked for a time.
    local ms = n.timeout > 0 and math.min(S.notification_max, math.max(S.notification_min, n.timeout)) or n.urgency == 2 and 0 or S.notification_timeout
    return popups.float(card { item = n, toast = true, timeout = ms })
  end,
}
