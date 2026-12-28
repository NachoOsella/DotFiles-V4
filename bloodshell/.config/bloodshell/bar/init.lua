-- The bar: workspaces on the left, what is playing in the center, status on the right.
local T, S, ui, popups = require("theme"), require("settings"), require("lib.ui"), require("services.popups")
local sound, energy, inbox, net, bt = require("services.sound"), require("services.energy"), require("services.inbox"), require("services.net"), require("services.bt")
local telemetry = require("services.telemetry")
local C = require("bar.chip")
local workspaces, track, status, tray_icons = require("bar.workspaces"), require("bar.track"), require("bar.status"), require("bar.tray")

local devices = component(function(m)
  if not bluetooth.enabled then return {} end
  local n = #bt.connected()
  local _, color = C.colors("bluetooth", m.name)
  return C.chip {
    name = "bluetooth", screen = m.name,
    C.icon(n > 0 and "󰂱" or "󰂯", popups.is_root("bluetooth", m.name) and T.accent or n > 0 and T.fg0 or T.grey0),
    n > 0 and ui.text(n, T.bar_text, color),
  }
end)

local wifi = component(function(m)
  local on, active = net.connected(), popups.is_root("network", m.name)
  return C.chip {
    name = "network", screen = m.name, tone = not on and network.enabled and not active and "warn" or nil,
    C.icon(network.wired_connected and "󰈀" or net.icon(network.strength), active and T.accent or on and T.fg0 or network.enabled and T.warning or T.grey0),
  }
end)

local volume = component(function(m)
  local active, muted = popups.is_root("sound", m.name), audio.muted
  local tone = muted and not active and "warn" or nil
  local _, color = C.colors("sound", m.name, tone)
  return C.chip {
    name = "sound", screen = m.name, tone = tone,
    on_middle_click = sound.toggle_mute, on_right_click = function() exec { "pavucontrol" } end,
    on_wheel = function(steps) sound.adjust(-steps * S.volume_step) end,
    C.icon(sound.icon(audio.volume, muted), active and T.accent or muted and T.warning or T.fg0),
    C.number(sound.percent(audio.volume, muted), color),
  }
end)

-- Only when memory is nearly full.
local pressure = component(function(m)
  local ratio = system.memory.ratio
  if ratio < S.memory_warning then return {} end
  local tone = not popups.is_root("system", m.name) and (ratio >= 0.9 and "crit" or "warn") or nil
  local icon, color = C.colors("system", m.name, tone)
  return C.chip {
    name = "system", screen = m.name, tone = tone, C.icon("", icon), C.number(math.floor(ratio * 100 + 0.5) .. "%", color),
    on_click = function() telemetry.sort.by = "memory"; popups.toggle("system", m.name) end,
  }
end)

local charge = component(function(m)
  if not battery.available then return {} end
  local p = battery.percent
  local tone = not battery.charging and (p <= 15 and "crit" or p <= 30 and "warn") or nil
  local icon, color = C.colors("energy", m.name, tone)
  return C.chip { name = "energy", screen = m.name, tone = tone, C.icon(energy.icon(), battery.charging and T.accent or icon), C.number(p .. "%", color) }
end)

local bell = component(function(m)
  local n, active = inbox.count(), popups.is_root("notifications", m.name)
  local _, color = C.colors("notifications", m.name)
  return C.chip {
    name = "notifications", screen = m.name, on_middle_click = inbox.toggle_dnd, on_right_click = function() popups.toggle("notifications", m.name) end,
    C.icon(inbox.dnd and "󰂛" or n > 0 and "󰂚" or "󰂜", active and T.accent or (inbox.dnd or n == 0) and T.grey0 or T.fg0),
    n > 0 and not inbox.dnd and ui.text(n, T.bar_text, color),
  }
end)

local clock = component(function(m)
  local function open_inbox() popups.toggle("notifications", m.name) end
  return C.chip {
    name = "calendar", screen = m.name, on_right_click = open_inbox, on_middle_click = open_inbox,
    ui.text(time.format("%a %-d"), T.bar_text, T.grey1), ui.text(time.format("%H:%M"), T.bar_text, T.fg1, { weight = 600 }),
  }
end)

local control = component(function(m)
  local color = popups.is_root("control", m.name) and T.accent or T.fg0
  return C.chip { name = "control", screen = m.name, w = 28, pad_x = 0, C.icon("󰒓", color) }
end)

local session = component(function(m)
  local active = popups.is_root("power", m.name)
  -- It is the last one: the edge of the screen opens it too.
  return C.chip {
    name = "power", screen = m.name, w = 28, pad_x = 0, hit_right = S.bar_padding,
    C.icon("", active and T.accent or T.grey1, { size = T.bar_icon - 1, hover_color = not active and T.critical or nil }),
  }
end)

window {
  name = "bar", namespace = "bloodshell:bar", each = "monitor", anchor = { "top", "left", "right" }, height = S.bar_height, reserve = true,
  view = function(m)
    popups.first_screen = popups.first_screen or m.name
    return stack {
      bg = T.bg0,
      row { h = 1, bg = T.border, valign = "end" },
      -- The menus that open with a shortcut and have no module hang from here.
      row { key = "center", w = 1, h = S.bar_height, align_self = "center" },
      bar_layout {
        h = S.bar_height, pad_x = S.bar_padding, gap = 16,
        left = workspaces(m),
        center = row { track(m) },
        right = row {
          gap = 2,
          status(m), tray_icons.view(m), ui.separator(),
          devices(m), wifi(m), volume(m), pressure(m), charge(m), ui.separator(),
          bell(m), clock(m), control(m), session(m),
        },
      },
    }
  end,
}
