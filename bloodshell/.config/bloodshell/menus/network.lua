-- Network: the current connection, the traffic, and the nearby networks.
local T, A, ui, util, net, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("lib.util"), require("services.net"), require("services.popups")
-- The network asking for a password, and what was typed.
local ask = state { path = nil, password = "", error = "" }
network.on("error", function(message) ask.error = message end)

local function choose(n)
  ask.error = ""
  if n.known or n.type == "open" then
    ask.path = nil
    network.connect(n.path, "")
  else
    ask.path = ask.path ~= n.path and n.path or nil
  end
  ask.password = ""
end
local function join()
  if ask.password == "" then return end
  network.connect(ask.path, ask.password)
  ask.path, ask.password = nil, ""
end

local current = component(function()
  local on, wired = net.connected(), network.wired_connected
  if not network.enabled and not wired then
    return ui.empty("󰖪", network.available and "Wi-Fi is off" or "Wi-Fi unavailable", network.available and "Turn it on to scan for networks." or "No wireless device found.")
  end
  local n = util.find(network.networks, function(x) return x.connected end)
  local function fact(label, value) return col { grow = 1, w = 1, ui.caption(label, T.grey2), ui.text(value, T.label, T.fg1) } end
  return col {
    pad = 10, gap = 10, radius = T.radius, bg = on and T.active_fill or T.bg1, animate = A.fade, ease = A.ease_out,
    row {
      h = 34, gap = 10,
      ui.icon(wired and "󰈀" or net.icon(network.strength), 22, on and T.accent or T.grey0, { w = 24 }),
      col {
        grow = 1, shrink = 1, ui.text(on and net.label() or "Not connected", T.body, T.fg1, { weight = 600 }),
        ui.caption(not on and "Pick a network below" or wired and "Connected · wired" or "Connected" .. (n and " · " .. net.security(n) or ""), T.grey2),
      },
      n and ui.text_button { label = "Disconnect", tone = "dark", on_click = network.disconnect },
    },
    on and row {
      gap = 6, fact("Signal", wired and "wired" or util.round(network.strength * 100) .. "%"),
      fact("Address", network.address ~= "" and network.address or "—"), fact("Gateway", network.gateway ~= "" and network.gateway or "—"),
    },
  }
end)

local traffic = component(function()
  if not net.connected() then return {} end
  return ui.panel {
    key = "traffic",
    row {
      h = 18, gap = 12, ui.text("↓ " .. net.rate(network.down), T.label, T.aqua, { weight = 600 }), ui.text("↑ " .. net.rate(network.up), T.label, T.grey2, { weight = 600 }),
      spacer(), ui.caption("60 s"),
    },
    ui.sparkline { h = 34, values = network.down_history, secondary = network.up_history, samples = 30, least = 100000, color = T.aqua, fill = T.net_fill, secondary_color = T.grey2 },
  }
end)

local function entry(n)
  local open, easy = ask.path == n.path, n.known or n.type == "open"
  return col {
    key = n.path, slide = A.settle, animate = true, ease = A.spring, leave = A.row_leave,
    ui.list_row {
      icon = net.icon(n.strength), label = n.name, sublabel = n.connecting and "Connecting…" or net.security(n) .. (n.known and " · saved" or ""),
      detail = (n.type == "open" and "" or "󰌾 ") .. util.round(n.strength * 100) .. "%", hover_detail = easy and "Connect" or "Join", expanded = open,
      on_click = not n.connecting and function() choose(n) end or nil,
    },
    open and row {
      key = "password", leave = A.drawer_leave,
      h = 40, pad_left = 38, pad_right = 10, gap = 6, radius = T.radius, bg = T.bg1,
      wipe_from = "top", animate = A.settle, ease = A.spring, enter = A.drawer_enter,
      ui.field { grow = 1, password = true, placeholder = "Password", text = ask.password, on_change = function(s) ask.password = s end, on_submit = join },
      ui.text_button { label = "Connect", tone = "primary", enabled = ask.password ~= "", on_click = join },
    },
  }
end
local nearby = component(function()
  if not network.enabled then return {} end
  local list = util.filter(network.networks, function(n) return not n.connected end)
  list = util.take(util.sorted(list, function(a, b) return a.strength > b.strength end), 8)
  return { ui.section("Networks", { note = #list .. " found" }), col { key = "nearby", gap = 2, util.map(list, entry) } }
end)
local problem = component(function() return ask.error ~= "" and ui.notice(ask.error, T.warning) or {} end)

popups.menu {
  name = "network", anchor = "network", keyboard = true, title = "Network",
  detail = function() return util.join(" · ", "iwd", network.interface) end,
  actions = function()
    return {
      network.enabled and ui.icon_button { icon = "󰑓", selected = network.scanning, loop = network.scanning and A.spin or nil, on_click = network.scan },
      ui.header_switch(network.enabled, function() network.set_enabled(not network.enabled) end, network.available),
    }
  end,
  body = function() return { current(), traffic(), problem(), nearby() } end,
  on_open = function() network.scan() end,
  on_close = function() ask.path, ask.password, ask.error = nil, "", "" end,
}
