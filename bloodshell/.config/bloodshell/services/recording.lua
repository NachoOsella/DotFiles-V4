-- Grabación de pantalla con gpu-screen-recorder, por el script de hypr/scripts.
local M = state { recording = false, record_mode = false, mode = "region", system_audio = true, microphone = false, elapsed = 0 }
M.requested = false -- La próxima captura se abre en modo grabar.
local job, clock, started

function M.elapsed_text() return string.format("%d:%02d", math.floor(M.elapsed / 60), M.elapsed % 60) end

local function finished(out, code, errors)
  clock:stop()
  job, M.recording = nil, false
  local file = out:match("^%s*(.-)%s*$")
  -- Cortar con SIGINT es lo normal, y el grabador puede avisarlo con un código distinto de cero.
  if file ~= "" and (code == 0 or M.elapsed > 0) then
    exec { "sh", "-c", [=[[ -s "$1" ] || exit 1
python3 -c 'import pathlib, sys; print(pathlib.Path(sys.argv[1]).as_uri())' "$1" | wl-copy --type text/uri-list
notify-send -a Recording 'Recording copied' "$(basename "$1")  ·  $2"]=], "sh", file, M.elapsed_text() }
  else
    local last = errors:match("([^\n]*)%s*$")
    exec { "notify-send", "-a", "Recording", "-u", "critical", "Recording failed", last ~= "" and last or "GPU Screen Recorder could not start." }
  end
end

function M.start(args)
  if job then return end
  local cmd = { env.HOME .. "/.config/hypr/scripts/screen-record.sh", M.system_audio and "1" or "0", M.microphone and "1" or "0" }
  for _, a in ipairs(args) do cmd[#cmd + 1] = a end
  started, M.elapsed, M.recording = time.now(), 0, true
  job = spawn { cmd = cmd, on_exit = finished }
  clock = timer { every = 1000, run = function() M.elapsed = math.floor(time.now() - started) end }
end
function M.stop() if job then job:signal(2) end end
return M
