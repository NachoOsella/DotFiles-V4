-- Answering from a toast. The toast moves to this layer, in the same place, because a window takes the
-- keyboard only when it appears: here it has it from the start and nothing typed goes elsewhere.
local S, A, inbox, popups, card = require("settings"), require("lib.motion"), require("services.inbox"), require("services.popups"), require("card")

overlay {
  name = "reply", namespace = "bloodshell:notifications", each = "monitor", anchor = { "top", "right" },
  margin = { top = 0 }, width = 420 + popups.room, keyboard = "exclusive",
  visible = function(m) return inbox.reply.item ~= nil and inbox.reply.toast and popups.focused_screen() == m.name end,
  on_key = function(key) if key == "Escape" then inbox.stop_writing() end end,
  view = function()
    local n = inbox.reply.item
    if not n then return col {} end
    return popups.float(col {
      animate = A.fade, ease = A.ease_out, enter = A.note_enter, exit = A.note_enter,
      card { item = n, toast = true },
    })
  end,
}
