-- Qué reproductor se muestra y lo que se le puede pedir. Spotify gana entre los que están igual.
local util = require("lib.util")
local M = {}
-- El que se eligió a mano en el menú; se olvida al cerrarlo.
M.choice = state { id = nil }

local function is_spotify(p)
  local who = (p.identity .. " " .. p.desktop_entry .. " " .. p.name):lower()
  return who:find("spotify", 1, true) or who:find("spotifast", 1, true) or who:find("spotatui", 1, true)
end
M.is_spotify = is_spotify

function M.all()
  local spotify, rest = {}, {}
  for _, p in ipairs(media.players) do
    if p.title ~= "" or p.artist ~= "" then
      local to = is_spotify(p) and spotify or rest
      to[#to + 1] = p
    end
  end
  for _, p in ipairs(rest) do spotify[#spotify + 1] = p end
  return spotify
end
function M.current()
  local all = M.all()
  local picked = util.find(all, function(p) return p.id == M.choice.id end)
  return picked or util.find(all, function(p) return p.status == "Playing" end) or all[1]
end

function M.icon(p) return is_spotify(p) and "" or "󰎈" end
function M.progress(p) return p.length > 0 and util.clamp(media.position(p) / p.length, 0, 1) or 0 end
function M.time(seconds)
  seconds = math.floor(math.max(seconds, 0))
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local LOOP = { None = "Playlist", Playlist = "Track", Track = "None" }
function M.cycle_loop(p) media.set_loop(p.id, LOOP[p.loop] or "None") end

-- Un cambio de tema por muesca, también con ruedas de alta resolución y paneles táctiles.
function M.wheel()
  local sum = 0
  return function(steps)
    local p = M.current()
    sum = sum + steps
    if not p or math.abs(sum) < 1 then return end
    if sum < 0 then media.previous(p.id) else media.next(p.id) end
    sum = 0
  end
end

-- Las carátulas de internet se bajan una vez a la carpeta de la sesión.
local covers = state {}
local asked = {}
function M.art(p)
  local url = p.art
  if not url:match("^https?://") then return url end
  if not asked[url] then
    asked[url] = true
    local path = (env.XDG_RUNTIME_DIR or "/tmp") .. "/bloodshell-cover-" .. url:gsub("[^%w]", ""):sub(-48)
    exec({ "curl", "-fsSL", "--max-time", "10", "--max-filesize", "8000000", "-o", path, "--", url }, function(_, code)
      if code == 0 then covers[url] = path else asked[url] = nil end
    end)
  end
  return covers[url] or ""
end
return M
