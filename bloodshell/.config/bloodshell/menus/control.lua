-- Summary of everything. Each arrow opens the menu for that part; Back or Escape returns here.
local T, A, S, ui, util, popups = require("theme"), require("lib.motion"), require("settings"), require("lib.ui"), require("lib.util"), require("services.popups")
local sound, energy, inbox, net, bt = require("services.sound"), require("services.energy"), require("services.inbox"), require("services.net"), require("services.bt")
local session, light, tel, player = require("services.session"), require("services.light"), require("services.telemetry"), require("services.player")
local mini = require("menus.mini_player")

-- Split tile: on the left it turns the feature on and off, and the arrow opens its menu.
local function tile(o)
  local off, on = o.enabled == false, o.on
  local hover, menu = on and T.active_hover or T.bg2, o.menu and function() popups.push(o.menu) end
  return row {
    h = S.tile_height, radius = T.radius, clip = true, bg = on and T.active_fill or T.bg1, opacity = off and 0.4 or 1, animate = A.fade, ease = A.ease_out,
    row {
      h = S.tile_height, grow = 1, w = 1, pad_left = 10, pad_right = 8, gap = 10, radius = T.radius, animate = A.quick, ease = A.ease_out, hover_bg = not off and hover or nil, press_bg = not off and T.bg3 or nil,
      cursor = not off and "pointer" or nil, on_click = not off and o.toggle or nil, on_right_click = not off and (menu or o.toggle) or nil,
      ui.icon(o.icon, T.icon_large, on and T.accent or T.grey1, { w = 20, animate = A.fade, ease = A.ease_out }),
      col {
        grow = 1, shrink = 1, gap = 1,
        ui.text(o.label, T.label, on and T.fg1 or T.fg0, { weight = 600, animate = A.fade, ease = A.ease_out }),
        o.detail ~= "" and ui.caption(o.detail, on and T.grey2 or T.grey1),
      },
    },
    menu and row {
      w = 30, h = S.tile_height, radius = T.radius, animate = A.quick, ease = A.ease_out, hover_bg = not off and hover or nil, press_bg = not off and T.bg3 or nil,
      cursor = not off and "pointer" or nil, on_click = not off and menu or nil,
      row { w = 1, h = S.tile_height, bg = T.bg0 }, row { grow = 1, justify = "center", ui.icon("󰅂", 15, on and T.accent or T.grey1, { animate = A.fade, ease = A.ease_out }) },
    },
  }
end

local wifi = component(function()
  return tile {
    icon = not network.enabled and "󰖪" or network.wifi_connected and net.icon(network.strength) or "󰖩", label = "Wi-Fi",
    detail = network.enabled and (net.connected() and net.label() or "Not connected") or "Off",
    on = network.enabled, enabled = network.available, menu = "network", toggle = function() network.set_enabled(not network.enabled) end,
  }
end)
local devices = component(function()
  local n, on = #bt.connected(), bluetooth.enabled
  return tile {
    icon = not on and "󰂲" or n > 0 and "󰂱" or "󰂯", label = "Bluetooth", detail = not on and "Off" or n > 0 and n .. " connected" or "On",
    on = on, enabled = bluetooth.available, menu = "bluetooth", toggle = function() bluetooth.set_enabled(not on) end,
  }
end)
local quiet = component(function()
  local n = inbox.count()
  return tile {
    icon = inbox.dnd and "󰂛" or "󰂚", label = "Do not disturb", detail = inbox.dnd and "On · " .. n .. " held" or n > 0 and n .. " unread" or "Off",
    on = inbox.dnd, menu = "notifications", toggle = inbox.toggle_dnd,
  }
end)
local performance = component(function()
  local mode, name = energy.mode(), energy.profile_name()
  return tile {
    icon = mode == "performance" and "󰓅" or name == "Power saver" and "󰾆" or "󰾅", label = "Performance",
    detail = mode == "performance" and "On" or mode == "auto" and "Auto · " .. (name == "Power saver" and "Saver" or name) or name,
    on = mode == "performance", enabled = energy.has_performance(), menu = "energy", toggle = energy.toggle_performance,
  }
end)
local microphone = component(function()
  local ready, by = sound.source() ~= nil, sound.captured_by()
  return tile {
    icon = audio.mic_muted and "󰍭" or "󰍬", label = "Microphone",
    detail = not ready and "None" or audio.mic_muted and "Muted" or by ~= "" and "Live · " .. by or "On",
    on = ready and not audio.mic_muted, enabled = ready, menu = "sound", toggle = sound.toggle_mic,
  }
end)
local awake = component(function()
  return tile { icon = "󰅶", label = "Keep awake", detail = session.awake and "Idle paused" or "Off", on = session.awake, toggle = session.toggle_awake }
end)

local volume = component(function()
  local sink = sound.sink()
  return row {
    gap = S.gap,
    ui.fill_slider {
      grow = 1, icon = sound.icon(audio.volume, audio.muted), on_icon = sound.toggle_mute, label = sink and sound.label(sink) or "No output",
      text = sound.percent(audio.volume, audio.muted), value = audio.volume, to = 1.5, over = 1, muted = audio.muted, enabled = sink ~= nil, on_change = sound.set_volume,
    },
    ui.icon_button { icon = "󰅂", filled = true, height = S.slider_height, on_click = function() popups.push("sound") end },
  }
end)
local display = component(function()
  if not brightness.available then return ui.note("Brightness is unavailable.", T.warning) end
  local p = brightness.percent
  return {
    row {
      gap = S.gap,
      ui.fill_slider { grow = 1, icon = light.icon(p), label = "Display", text = p .. "%", value = p, to = 100, on_change = light.set },
      ui.icon_button { icon = "󰖔", filled = true, height = S.slider_height, selected = session.night, enabled = session.night_available, on_click = session.toggle_night },
    },
    brightness.error ~= "" and ui.note(brightness.error, T.warning) or nil,
  }
end)

local cpu = component(function()
  local p = system.cpu
  return ui.panel {
    grow = 1, w = 1, ui.panel_heading("CPU · 60 s", util.round(p) .. "%", tel.load_color(p)),
    ui.sparkline { h = 38, values = system.cpu_history, samples = tel.samples, least = 44, color = tel.load_color(p), fill = tel.load_fill(p) },
  }
end)
local memory = component(function()
  local m, hot = system.memory, system.sensors.cpu or 0
  return ui.panel {
    grow = 1, w = 1, ui.panel_heading("Memory", tel.gib(m.used) .. " / " .. tel.gib(m.total) .. "G"),
    ui.meter(m.ratio),
    row {
      h = 22, align = "end", ui.caption("Swap " .. (m.swap_used < 53687091 and "0B" or tel.gib(m.swap_used) .. "G"), T.grey1, { grow = 1 }),
      hot > 0 and ui.caption("CPU " .. util.round(hot) .. "°", tel.temperature_color(hot)),
    },
  }
end)

local charge = component(function()
  if not battery.available then return {} end
  local p, left = battery.percent, energy.remaining()
  local state = battery.full and " · Full" or left > 0 and " · " .. util.duration(left) .. (battery.charging and " to full" or " left") or battery.charging and " · Charging" or ""
  return ui.link_row {
    key = "charge",
    icon = energy.icon(), icon_color = battery.charging and T.accent or p <= 15 and T.critical or p <= 30 and T.warning or T.grey2,
    label = p .. "%" .. state, detail = util.join(" · ", battery.rate > 0 and string.format("%.1f W", battery.rate), energy.profile_name()),
    on_click = function() popups.push("energy") end,
  }
end)
local heading = component(function() return ui.section("System", { note = tel.uptime(), on_click = function() popups.push("system") end }) end)
local playing = component(function() return player.current() and mini {} or {} end)

popups.menu {
  name = "control", anchor = "control", title = "Control center",
  actions = function()
    return {
      ui.icon_button { icon = "󰌾", on_click = function() popups.close(); exec { "loginctl", "lock-session" } end },
      ui.icon_button { icon = "󰐥", on_click = function() popups.push("power") end },
    }
  end,
  body = function()
    return {
      grid { cols = 2, gap = S.gap, wifi(), devices(), quiet(), performance(), microphone(), awake() },
      volume(), display(), playing(), heading(),
      row { key = "load", slide = A.settle, ease = A.ease_out, gap = S.gap, align = "stretch", cpu(), memory() },
      charge(),
    }
  end,
}
