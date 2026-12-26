-- PipeWire: volúmenes, dispositivos y qué aplicación usa el micrófono.
local util = require("lib.util")
local osd = require("services.osd")
local M = {}

local function node(id) return util.find(audio.nodes, function(n) return n.id == id end) end
function M.sink() return node(audio.sink) end
function M.source() return node(audio.source) end

-- Solo salidas y entradas físicas: las virtuales de procesamiento no son para elegir.
function M.outputs() return util.filter(audio.nodes, function(n) return n.kind == "sink" and not n.virtual end) end
function M.inputs() return util.filter(audio.nodes, function(n) return n.kind == "source" and not n.virtual end) end
function M.streams() return util.filter(audio.nodes, function(n) return n.kind == "stream" end) end
function M.captures() return util.filter(audio.nodes, function(n) return n.kind == "capture" end) end
-- El portal de Hyprland llama "xdph-streaming-*" a lo que comparte.
function M.screen_shared()
  return util.find(audio.nodes, function(n) return n.name:sub(1, 14) == "xdph-streaming" end) ~= nil
end

-- Acorta nombres de ALSA como "Core Ultra 200V Series Processors HD Audio Speaker".
function M.label(n)
  if not n then return "" end
  local s = n.description ~= "" and n.description or n.nick ~= "" and n.nick or n.name
  local hdmi = s:match("HDMI / DisplayPort (%d+)")
  if hdmi then return "HDMI " .. hdmi end
  return (s:gsub("^.*HD Audio ", ""):gsub(" Analog Stereo$", ""))
end
function M.stream_label(n)
  local s = (n.app ~= "" and n.app or n.name):match("^[^.]*")
  return s:sub(1, 1):upper() .. s:sub(2)
end
function M.captured_by()
  local names, seen = {}, {}
  for _, n in ipairs(M.captures()) do
    local s = M.stream_label(n)
    if s ~= "" and not seen[s] then names[#names + 1] = s; seen[s] = true end
  end
  return table.concat(names, ", ")
end

function M.icon(v, muted)
  if muted then return "󰖁" end
  return v <= 0.01 and "" or v < 0.34 and "" or v < 0.67 and "󰕾" or ""
end
function M.percent(v, muted) return muted and "mute" or util.round(v * 100) .. "%" end

function M.show() osd.show(M.icon(audio.volume, audio.muted), util.round(audio.volume * 100), 150, audio.muted) end
local function show_mic(muted) osd.show(muted and "󰍭" or "󰍬", util.round(audio.mic_volume * 100), 100, muted) end

function M.set_volume(v)
  if not M.sink() then return end
  v = util.clamp(v, 0, 1.5)
  local muted = audio.muted and v <= audio.volume
  if audio.muted and not muted then audio.set_muted(false) end
  audio.set_volume(v)
  osd.show(M.icon(v, muted), util.round(v * 100), 150, muted)
end
function M.adjust(delta) M.set_volume(audio.volume + delta) end
function M.toggle_mute() if M.sink() then audio.set_muted(not audio.muted) end end
function M.toggle_mic() if M.source() then audio.set_mic_muted(not audio.mic_muted) end end
function M.set_mic_volume(v)
  if audio.mic_muted and v > audio.mic_volume then audio.set_mic_muted(false) end
  audio.set_mic_volume(util.clamp(v, 0, 1.5))
end

-- El indicador también sale si el volumen cambió desde afuera, pero no al arrancar ni al cambiar de
-- dispositivo.
watch(function() return { audio.available and audio.sink, audio.volume, audio.muted } end, function(now, was)
  if now[1] and now[1] == was[1] then M.show() end
end)
watch(function() return { audio.available and audio.source, audio.mic_muted } end, function(now, was)
  if now[1] and now[1] == was[1] then show_mic(now[2]) end
end)
return M
