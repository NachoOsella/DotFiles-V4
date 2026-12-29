-- Current weather from Open-Meteo, asked for in the background so that the calendar opens with it already there.
local S, net, util = require("settings"), require("services.net"), require("lib.util")
-- Stored on disk: after logging in, the last answer shows while the new one arrives.
local now_data = persist("weather", { at = 0, temp = 0, feels = 0, code = 0, day = true, low = 0, high = 0, city = "" })
local M = { now = now_data }
local FRESH, USEFUL = 15 * 60, 3 * 60 * 60

-- WMO codes, up to the number given.
local CODES = {
  { 0, "󰖙", "Clear", "󰖔" }, { 1, "󰖙", "Mostly clear", "󰖔" }, { 2, "󰖕", "Partly cloudy", "󰼱" }, { 3, "󰖐", "Overcast" },
  { 48, "󰖑", "Fog" }, { 57, "󰖗", "Drizzle" }, { 61, "󰖗", "Light rain" }, { 63, "󰖗", "Rain" }, { 65, "󰖖", "Heavy rain" },
  { 67, "󰖘", "Freezing rain" }, { 77, "󰖘", "Snow" }, { 81, "󰖗", "Showers" }, { 82, "󰖖", "Heavy showers" },
  { 86, "󰖘", "Snow showers" }, { 99, "󰖓", "Thunderstorm" },
}
local function kind()
  for _, c in ipairs(CODES) do if now_data.code <= c[1] then return c end end
  return CODES[4]
end
function M.icon() local c = kind(); return not now_data.day and c[4] or c[2] end
function M.text() return kind()[3] end
-- An answer from hours ago says nothing about now.
function M.ready() return time.now() - now_data.at < USEFUL end

-- `run` is the request in progress; `moved` asks again although the last answer is recent.
local run, moved = nil, false
local function forecast(lat, lon, city)
  run = http.get("https://api.open-meteo.com/v1/forecast", { timeout = "10s", query = {
    latitude = lat, longitude = lon, timezone = "auto", forecast_days = 1,
    current = "temperature_2m,apparent_temperature,weather_code,is_day", daily = "temperature_2m_max,temperature_2m_min",
  } }, function(r)
    run = nil
    local now, today = r.ok and r.json and r.json.current, r.ok and r.json and r.json.daily
    if not now or not today then return end
    now_data.temp, now_data.feels = util.round(now.temperature_2m), util.round(now.apparent_temperature)
    now_data.code, now_data.day = now.weather_code, now.is_day == 1
    now_data.low, now_data.high = util.round(today.temperature_2m_min[1]), util.round(today.temperature_2m_max[1])
    now_data.city, now_data.at, moved = city, time.now(), false
  end)
end
local function update()
  if run or not net.connected() or not moved and time.now() - now_data.at < FRESH then return end
  if S.weather_location ~= "" then
    run = http.get("https://geocoding-api.open-meteo.com/v1/search", { timeout = "10s", query = { name = S.weather_location, count = 1 } }, function(r)
      run = nil
      local place = r.ok and r.json and r.json.results and r.json.results[1]
      if place then forecast(place.latitude, place.longitude, place.name) end
    end)
  else
    -- Other services place some small providers in the wrong town; this one gets them right.
    run = http.get("https://ipinfo.io/json", { timeout = "10s" }, function(r)
      run = nil
      local lat, lon = ((r.ok and r.json and r.json.loc) or ""):match("^([%-%d.]+),([%-%d.]+)$")
      if lat then forecast(lat, lon, r.json.city or "") end
    end)
  end
end

-- Another network can be another city. The wait lets the connection settle.
local settle
watch(function() return net.connected() and network.ssid .. network.address or "" end, function(id)
  if settle then settle:stop(); settle = nil end
  if id == "" then return end
  settle = timer(2000, function()
    settle = nil
    if run then run:stop(); run = nil end
    moved = true
    update()
  end)
end)
-- Every minute it only looks at the clock: this way it also catches up after a suspend or a failure.
timer { every = 60000, run = update }
timer(1000, update)
return M
