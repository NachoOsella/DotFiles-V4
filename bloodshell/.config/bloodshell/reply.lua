-- Answering from a toast. The toast moves to this layer, in the same place, because a window takes the
-- keyboard only when it appears: here it has it from the start and nothing typed goes elsewhere.
local S, inbox, popups, card = require("settings"), require("services.inbox"), require("services.popups"), require("card")

overlay {
  name = "reply", namespace = "bloodshell:notifications", each = "monitor", anchor = { "top", "right" },
  margin = { top = S.bar_height + 5, right = 5 }, width = 420, keyboard = "exclusive",
  visible = function(m) return inbox.reply.item ~= nil and inbox.reply.toast and popups.focused_screen() == m.name end,
  on_key = function(key) if key == "Escape" then inbox.stop_writing() end end,
  view = function()
    local n = inbox.reply.item
    if not n then return col {} end
    return popups.below(card { item = n, toast = true })
  end,
}
