-- Battery, profile, brightness, and keeping awake.
local T, S, ui, util, popups = require("theme"), require("settings"), require("lib.ui"), require("lib.util"), require("services.popups")
local energy, light, session = require("services.energy"), require("services.light"), require("services.session")

local function level_color(p) return p <= 15 and T.critical or p <= 30 and T.warning or T.accent end
local function watts(v) return string.format("%.1f W", v) end
local function wh(v) return v > 0 and string.format("%.1f Wh", v) or "—" end

local charge = component(function()
  if not battery.available then return {} end
  local p, left, rate = battery.percent, energy.remaining(), battery.rate
  local headline = battery.full and "Fully charged" or left > 0 and util.duration(left) .. (battery.charging and " to full" or " left")
    or battery.charging and "Charging" or battery.plugged and "Plugged in" or "Estimating time left"
  local detail = rate > 0 and (battery.charging and "Charging at " or "Discharging at ") .. watts(rate)
    or battery.energy > 0 and string.format("%.1f of %.1f Wh", battery.energy, battery.capacity) or ""
  return {
    row {
      h = 40, gap = 12, row { gap = 2, align = "baseline", ui.text(p, 34, T.fg1, { weight = 700 }), ui.text("%", 16, T.grey1) },
      col { grow = 1, shrink = 1, ui.text(headline, T.body, T.fg1, { weight = 600 }), ui.caption(detail) },
    },
    ui.meter(p / 100, { h = 10, color = battery.charging and T.accent or level_color(p) }),
    row {
      gap = S.gap, ui.kpi("Health", battery.health >= 0 and battery.health .. "%" or "—"), ui.kpi("Energy", wh(battery.energy)),
      ui.kpi("Capacity", wh(battery.capacity)), ui.kpi("Rate", rate > 0 and watts(rate) or "—"),
    },
  }
end)

local CAPTIONS = {
  saver = "Power saver until you change it, even on AC.", balanced = "Balanced until you change it, even on battery.",
  performance = "Full clocks. The battery drains noticeably faster.",
}
local profile = component(function()
  local mode = energy.mode()
  local options = { { "auto", "Auto" }, { "saver", "Saver" }, { "balanced", "Balanced" } }
  if energy.has_performance() then options[4] = { "performance", "Performance" } end
  return {
    ui.section("Power profile"), ui.segmented { w = S.popup_width - 2 * S.popup_padding, options = options, current = mode, on_select = energy.set_mode },
    ui.note(CAPTIONS[mode] or "On battery it runs Power saver, on AC Balanced. Now: " .. energy.profile_name() .. "."),
  }
end)

local screen = component(function()
  local p = brightness.percent
  return {
    ui.section("Screen and idle"),
    brightness.available and ui.fill_slider { icon = light.icon(p), label = "Brightness", text = p .. "%", value = p, to = 100, on_change = light.set },
    ui.list_row {
      icon = "󰅶", label = "Keep awake", sublabel = session.awake and "hypridle paused until you turn it off" or "Lock 10 min · screen off 20 · sleep 90",
      selected = session.awake, on_click = session.toggle_awake, trailing = ui.switch(session.awake, session.toggle_awake),
    },
  }
end)

local KIND = { mouse = "󰍽", keyboard = "󰌌", headset = "󰋋", headphones = "󰋋" }
local devices = component(function()
  if #battery.devices == 0 then return {} end
  return {
    ui.section("Devices", { note = "UPower" }),
    col {
      gap = 2,
      util.map(battery.devices, function(d)
        return ui.list_row {
          key = d.name, icon = KIND[d.kind] or "󰂄", label = d.name ~= "" and d.name or "Device", sublabel = d.percent <= 30 and "Low battery" or "Bluetooth", detail = d.percent .. "%",
          trailing = ui.meter(d.percent / 100, { w = 34, h = 5, color = level_color(d.percent) }),
        }
      end),
    },
  }
end)

popups.menu {
  name = "energy", title = "Energy", detail = function() return battery.plugged and "On AC" or "On battery" end,
  anchor = function() return battery.available and "energy" or "control" end,
  body = function() return { charge(), profile(), screen(), devices() } end,
}
