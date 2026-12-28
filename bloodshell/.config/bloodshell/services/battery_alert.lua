-- Warns once when the battery runs low, and again when it is nearly empty.
local S = require("settings")
-- 0 nothing said, 1 warned it is low, 2 warned it is critical. A reload does not warn again.
local said = keep("battery_alert", { level = 0 })

local function warn(urgency, title, percent)
  local left = battery.to_empty > 0 and "  ·  " .. require("lib.util").duration(battery.to_empty) .. " left" or ""
  exec { "notify-send", "-a", "Battery", "-u", urgency, "-i", "battery-caution", title, percent .. "%" .. left }
end

watch(function() return battery.available and not battery.plugged and battery.percent end, function(percent)
  if not percent then
    -- Plugged in: the next discharge warns again.
    if battery.plugged then said.level = 0 end
    return
  end
  local level = percent <= S.battery_critical and 2 or percent <= S.battery_low and 1 or 0
  if level > said.level then
    if level == 2 then warn("critical", "Battery almost empty", percent) else warn("normal", "Battery low", percent) end
    said.level = level
  end
end)
