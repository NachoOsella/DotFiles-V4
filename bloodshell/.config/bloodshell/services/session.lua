-- Interruptores de la sesión que no son de ningún dispositivo: no dormirse, luz nocturna, y las
-- acciones que terminan la sesión.
local M = state { awake = false, night = false, night_available = false }

function M.toggle_awake()
  M.awake = not M.awake
  idle_inhibit(M.awake)
end

local sunset
function M.toggle_night()
  if not M.night_available then return end
  if sunset then sunset:signal(15) return end
  M.night = true
  sunset = spawn { cmd = { "hyprsunset", "-t", "4500" }, on_exit = function() sunset, M.night = nil, false end }
end
exec("command -v hyprsunset", function(_, code) M.night_available = code == 0 end)

ipc.on("session", "toggleIdleInhibit", function() M.toggle_awake(); return M.awake end)
ipc.on("session", "toggleNightLight", function()
  local on = not M.night
  M.toggle_night()
  return on and M.night
end)
return M
