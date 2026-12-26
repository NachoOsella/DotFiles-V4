-- Avisos: arriba a la derecha del monitor enfocado, tres a la vez.
local S, inbox, popups, card = require("settings"), require("services.inbox"), require("services.popups"), require("card")

toast_stack {
  name = "toasts", namespace = "bloodshell:notifications", each = "monitor", anchor = { "top", "right" },
  margin = { top = S.bar_height + 5, right = 5 }, width = 420, gap = 6, ms = S.normal,
  visible = function(m) return popups.focused_screen() == m.name end,
  items = function() return inbox.toasts end,
  render = function(n)
    -- Las críticas esperan a que las atiendan, salvo que la aplicación haya pedido un tiempo.
    local ms = n.timeout > 0 and math.min(S.notification_max, math.max(S.notification_min, n.timeout)) or n.urgency == 2 and 0 or S.notification_timeout
    return card { item = n, toast = true, timeout = ms }
  end,
}
