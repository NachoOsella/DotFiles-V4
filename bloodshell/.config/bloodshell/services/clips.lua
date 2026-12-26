-- El historial de cliphist. Las imágenes se decodifican a la carpeta de la sesión cuando se ven.
local util = require("lib.util")
local M = state { entries = {}, loading = false, ready = {} }
local DIR = (env.XDG_RUNTIME_DIR or "/tmp") .. "/bloodshell-clipboard"
local LIMIT = 60

local function parse(out)
  local list = {}
  for line in out:gmatch("[^\n]+") do
    local id, preview = line:match("^(%d+)\t(.*)$")
    if id then
      local kind, size = preview:match("^%[%[ binary data .+ (%w+) (%d+x%d+) %]%]$")
      list[#list + 1] = {
        id = id, image = kind and DIR .. "/" .. id .. "." .. kind or nil,
        text = kind and size .. "  " .. kind:upper() or preview:gsub("%s+", " "):match("^%s*(.-)%s*$"),
      }
      if #list >= LIMIT then break end
    end
  end
  return list
end

function M.refresh()
  if M.loading then return end
  M.loading = true
  exec({ "sh", "-c", 'mkdir -p "$1"; cliphist list | head -n 60', "sh", DIR }, function(out, code)
    M.loading = false
    if code == 0 then M.entries = parse(out) end
  end)
end
-- Devuelve la ruta cuando la miniatura está lista; la primera vez la pide.
local asked = {}
function M.thumbnail(entry)
  if not asked[entry.id] then
    asked[entry.id] = true
    exec({ "sh", "-c", [=[[ -s "$2" ] || printf '%s' "$1" | cliphist decode > "$2"]=], "sh", entry.id, entry.image }, function(_, code)
      if code ~= 0 then return end
      local ready = {}
      for k in pairs(M.ready) do ready[k] = true end
      ready[entry.id] = true
      M.ready = ready
    end)
  end
  return M.ready[entry.id] and entry.image or nil
end
function M.restore(entry) exec { "sh", "-c", [[printf '%s' "$1" | cliphist decode | wl-copy]], "sh", entry.id } end
function M.remove(entry)
  exec { "sh", "-c", [[printf '%s\t\n' "$1" | cliphist delete]], "sh", entry.id }
  M.entries = util.filter(M.entries, function(e) return e.id ~= entry.id end)
end
function M.clear()
  exec { "cliphist", "wipe" }
  M.entries = {}
end
return M
