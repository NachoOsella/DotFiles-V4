local T, A, ui, inbox, popups, card = require("theme"), require("lib.motion"), require("lib.ui"), require("services.inbox"), require("services.popups"), require("card")

local item = component(function(p) return card(p) end)
local groups = component(function()
  if inbox.count() == 0 then
    return ui.empty(inbox.dnd and "󰂛" or "󰂚", "All caught up", inbox.dnd and "Do not disturb is on. New notifications wait here." or "New notifications show up here.")
  end
  local out = { max_h = 560, gap = 8, resize = true, ease = A.spring }
  for _, g in ipairs(inbox.groups()) do
    local entries = { key = g.app, gap = 6, slide = true, animate = true, ease = A.spring, leave = A.row_leave, ui.section(g.app, {
      note = tostring(#g.entries), trailing = ui.icon_button { icon = "󰅖", height = 22, size = 13, on_click = function() inbox.dismiss_group(g.app) end },
    }) }
    for _, n in ipairs(g.entries) do entries[#entries + 1] = col { key = "n" .. n.id, slide = true, animate = true, ease = A.spring, leave = A.row_leave, item { key = n.id, item = n } } end
    out[#out + 1] = col(entries)
  end
  return scroll(out)
end)

popups.menu {
  name = "notifications", anchor = "notifications", title = "Notifications",
  -- For the reply field; it also closes with Escape.
  keyboard = true,
  on_key = function(key)
    if key == "Escape" and inbox.reply.item then inbox.stop_writing() return true end
  end,
  on_close = function() if not inbox.reply.toast then inbox.stop_writing() end end,
  detail = function() return inbox.count() > 0 and inbox.count() .. " unread" or "" end,
  actions = function()
    return {
      inbox.count() > 0 and ui.text_button { label = "Clear all", on_click = inbox.clear },
      ui.caption("DND", T.grey1, { pad_left = 4 }), ui.header_switch(inbox.dnd, inbox.toggle_dnd),
    }
  end,
  body = function() return groups() end,
}
