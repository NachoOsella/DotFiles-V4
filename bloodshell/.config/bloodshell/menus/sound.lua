-- Salidas y entradas con su nivel, y después el volumen de cada aplicación.
local T, S, ui, util, popups, sound = require("theme"), require("settings"), require("lib.ui"), require("lib.util"), require("services.popups"), require("services.sound")

local function device_icon(n, input)
  local s = (n.description .. " " .. n.name):lower()
  if s:find("bluez") or s:find("headset") or s:find("headphone") then return "󰋋" end
  if s:find("hdmi") or s:find("displayport") then return "󰡁" end
  return input and "󰍬" or "󰓃"
end
local function device_kind(n)
  local s = n.name:lower()
  return s:find("bluez") and "Bluetooth" or s:find("usb") and "USB" or s:find("hdmi") and "HDMI" or "Built-in"
end
local function devices(list, current, input)
  return col {
    gap = 2,
    util.map(list, function(n)
      local on = n.id == current
      return ui.list_row {
        key = n.id, icon = device_icon(n, input), label = sound.label(n), sublabel = device_kind(n), selected = on,
        detail = on and "Default" or "", hover_detail = not on and "Use" or nil, on_click = not on and function() audio.set_default(n.id) end or nil,
      }
    end),
  }
end

local output = component(function()
  return ui.fill_slider {
    icon = sound.icon(audio.volume, audio.muted), on_icon = sound.toggle_mute, label = "Volume", text = sound.percent(audio.volume, audio.muted),
    value = audio.volume, to = 1.5, over = 1, muted = audio.muted, enabled = sound.sink() ~= nil, on_change = sound.set_volume,
  }
end)
local input_level = component(function()
  if not sound.source() then return {} end
  return ui.fill_slider {
    icon = audio.mic_muted and "󰍭" or "󰍬", on_icon = sound.toggle_mic, label = "Microphone", text = sound.percent(audio.mic_volume, audio.mic_muted),
    value = audio.mic_volume, to = 1.5, over = 1, muted = audio.mic_muted, on_change = sound.set_mic_volume,
  }
end)
local streams = component(function()
  local list = sound.streams()
  if #list == 0 then return {} end
  return {
    ui.section("Applications", { note = #list .. (#list == 1 and " stream" or " streams") }),
    col {
      gap = S.gap, pad_bottom = 2,
      util.map(list, function(n)
        local name, playing = sound.stream_label(n), n.description
        return ui.fill_slider {
          key = n.id, h = 28, icon = n.muted and "󰖁" or "󰎈", label = name, sublabel = playing:lower() ~= name:lower() and playing or "",
          text = sound.percent(n.volume, n.muted), value = n.volume, to = 1.5, over = 1, muted = n.muted,
          on_icon = function() audio.set_node_muted(n.id, not n.muted) end, on_change = function(v) audio.set_node_volume(n.id, v) end,
        }
      end),
    },
  }
end)
local outputs = component(function() return devices(sound.outputs(), audio.sink, false) end)
local inputs = component(function() return devices(sound.inputs(), audio.source, true) end)
local used = component(function()
  local by = sound.captured_by()
  return ui.section("Input", { note = by ~= "" and "used by " .. by or nil })
end)

popups.menu {
  name = "sound", anchor = "sound", title = "Sound", detail = "PipeWire",
  actions = function() return ui.icon_button { icon = "󰒓", on_click = function() popups.close(); exec { "pavucontrol" } end } end,
  body = function() return { ui.section("Output"), output(), outputs(), used(), input_level(), inputs(), streams() } end,
}
