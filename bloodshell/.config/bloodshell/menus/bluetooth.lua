local T, A, ui, util, bt, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("lib.util"), require("services.bt"), require("services.popups")

local function device(d, o)
  local level = d.battery
  o.key, o.icon, o.label = d.id, bt.icon(d), d.name ~= "" and d.name or d.address
  -- Here low is bad, so the gauge colors are reversed.
  o.trailing = level and row { show = "idle", ui.meter(level / 100, { w = 34, h = 5, color = level <= 15 and T.critical or level <= 30 and T.warning or T.accent }) } or nil
  return ui.list_row(o)
end
local function group(title, note, list, f)
  return { ui.section(title, { note = note }), col { gap = 2, util.map(list, f) } }
end

local content = component(function()
  if not bluetooth.enabled then
    return ui.empty("󰂲", bluetooth.available and "Bluetooth is off" or "Bluetooth unavailable", bluetooth.available and "Paired devices reconnect when you turn it on." or "No adapter found.")
  end
  local connected, paired, near = bt.connected(), bt.paired(), util.take(bt.nearby(), 6)
  return {
    group("Connected", tostring(#connected), connected, function(d)
      return device(d, { selected = true, sublabel = "Connected", detail = d.battery and d.battery .. "%" or "", hover_detail = "Disconnect", on_click = function() bluetooth.disconnect(d.id) end })
    end),
    #connected == 0 and ui.caption("No devices connected."),
    #paired > 0 and group("Paired", nil, paired, function(d)
      return device(d, { sublabel = d.connecting and "Connecting…" or "Paired", hover_detail = "Connect", on_click = function() bluetooth.connect(d.id) end, on_right_click = function() bluetooth.forget(d.id) end })
    end),
    (bluetooth.discovering or #near > 0) and group("Nearby", bluetooth.discovering and "Searching…" or nil, near, function(d)
      return device(d, { sublabel = d.pairing and "Pairing…" or "Not paired", hover_detail = "Pair", on_click = function() if not d.pairing then bluetooth.pair(d.id) end end })
    end),
  }
end)

popups.menu {
  name = "bluetooth", title = "Bluetooth",
  anchor = function() return bluetooth.enabled and "bluetooth" or "control" end,
  detail = function()
    if not bluetooth.available then return "unavailable" end
    if not bluetooth.enabled then return "off" end
    return (bluetooth.name or "") ~= "" and bluetooth.name .. (bluetooth.discoverable and " · visible" or "") or "adapter"
  end,
  actions = function()
    return {
      bluetooth.enabled and ui.icon_button { icon = "󰑓", selected = bluetooth.discovering, loop = bluetooth.discovering and A.spin or nil, on_click = function() bluetooth.scan(not bluetooth.discovering) end },
      ui.header_switch(bluetooth.enabled, function() bluetooth.set_enabled(not bluetooth.enabled) end, bluetooth.available),
    }
  end,
  body = function() return content() end,
  on_close = function() if bluetooth.discovering then bluetooth.scan(false) end end,
}
