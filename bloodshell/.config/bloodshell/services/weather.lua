-- Current weather from wttr.in, asked for when the calendar opens and kept for a quarter of an hour.
local S = require("settings")
-- The answer survives a reload. Only data goes in `keep`: a function inside it breaks the reload.
local now_data = keep("weather", { at = 0, temp = "", feels = "", code = 0, text = "", low = "", high = "", city = "" })
local M = { now = now_data }

-- World Weather Online codes, which is what wttr.in answers with.
local ICONS = {
  ["󰖙"] = { 113 },
  ["󰖕"] = { 116 },
  ["󰖐"] = { 119, 122 },
  ["󰖑"] = { 143, 248, 260 },
  ["󰖗"] = { 176, 263, 266, 293, 296, 353 },
  ["󰖖"] = { 299, 302, 305, 308, 356, 359 },
  ["󰖘"] = { 179, 182, 185, 227, 230, 281, 284, 311, 314, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377 },
  ["󰖓"] = { 200, 386, 389, 392, 395 },
}
function M.icon()
  for icon, codes in pairs(ICONS) do
    for _, code in ipairs(codes) do if code == now_data.code then return icon end end
  end
  return "󰖐"
end

local asking = false
function M.update()
  if asking or time.now() - now_data.at < 900 then return end
  asking = true
  http.get("https://wttr.in/" .. http.escape(S.weather_location), { query = { format = "j1" }, timeout = "10s" }, function(r)
    asking = false
    local data = r.ok and r.json
    local now, day = data and data.current_condition and data.current_condition[1], data and data.weather and data.weather[1]
    -- Without network the last answer stays.
    if not now or not day then return end
    local area = data.nearest_area and data.nearest_area[1]
    now_data.temp, now_data.feels, now_data.code = now.temp_C, now.FeelsLikeC, tonumber(now.weatherCode) or 0
    now_data.text = ((now.weatherDesc and now.weatherDesc[1].value) or ""):match("^%s*(.-)%s*$")
    now_data.low, now_data.high = day.mintempC, day.maxtempC
    now_data.city = area and area.areaName and area.areaName[1].value or ""
    now_data.at = time.now()
  end)
end
return M
