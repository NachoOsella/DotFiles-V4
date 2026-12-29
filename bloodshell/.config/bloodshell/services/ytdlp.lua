-- Video and audio downloads with yt-dlp; copies the finished file as a URI to the clipboard.
local util = require("lib.util")
local M = state {
  url = "", format = "video", downloading = false, progress = 0, status = "",
  active_format = "video", error = "", recent = {},
}
local job, canceled

local function downloads_dir()
  return (env.XDG_DOWNLOAD_DIR and env.XDG_DOWNLOAD_DIR ~= "") and env.XDG_DOWNLOAD_DIR or ((env.HOME or "") .. "/Downloads")
end

local function basename(path)
  return path:match("([^/]+)$") or path
end

function M.percent_text()
  return string.format("%d%%", util.round(M.progress * 100))
end

function M.copy_file(path, title, detail)
  exec {
    "sh", "-c", [=[[ -f "$1" ] || exit 1
python3 -c 'import pathlib, sys; print(pathlib.Path(sys.argv[1]).as_uri())' "$1" | wl-copy --type text/uri-list
notify-send -a yt-dlp "$2" "$3"]=],
    "sh", path, title or "Copied", detail or basename(path),
  }
end

function M.fill_from_clipboard()
  clipboard.read(function(text)
    local link = (text or ""):match("^%s*(https?://%S+)%s*$")
    if link and M.url == "" then M.url = link end
  end)
end

function M.start()
  if M.downloading then return false end
  local url = M.url:match("^%s*(.-)%s*$")
  if not url:match("^https?://%S+$") then
    M.error = "Enter a valid http(s) link."
    return false
  end

  local dir, fmt = downloads_dir(), M.format
  local cmd = {
    "sh", "-c", 'mkdir -p "$1"; shift; exec "$@"', "sh", dir,
    "yt-dlp", "--no-playlist", "--no-simulate", "--progress", "--newline",
    "--progress-template", "download:PROGRESS:%(progress._percent_str)s",
    "--progress-template", "postprocess:STAGE:%(progress.status)s",
    "--paths", dir, "-o", "%(title)s [%(id)s].%(ext)s",
    "--print", "after_move:FILE:%(filepath)s",
  }
  if fmt == "audio" then
    cmd[#cmd + 1] = "--extract-audio"
    cmd[#cmd + 1] = "--audio-format"
    cmd[#cmd + 1] = "mp3"
  end
  cmd[#cmd + 1] = "--"
  cmd[#cmd + 1] = url

  local last_file = nil
  canceled = false
  M.downloading, M.progress, M.status, M.active_format, M.error = true, 0, "Starting…", fmt, ""
  exec { "notify-send", "-a", "yt-dlp", "Downloading", url }

  job = spawn {
    cmd = cmd,
    on_line = function(line)
      local pct = line:match("^PROGRESS:%s*([%d%.]+)%%")
      if pct then
        local n = tonumber(pct)
        if n then
          M.progress = util.clamp(n / 100, 0, 1)
          M.status = string.format("Downloading  ·  %d%%", util.round(n))
        end
        return
      end
      if line:match("^STAGE:") then
        M.progress = 1
        M.status = fmt == "audio" and "Converting to mp3…" or "Finalizing…"
        return
      end
      local path = line:match("^FILE:(.+)$")
      if path and path ~= "" then last_file = path end
    end,
    on_exit = function(out, code, errors)
      job, M.downloading = nil, false
      if canceled then
        canceled, M.status, M.progress = false, "", 0
        return
      end
      local file_path = last_file or (out or ""):match("FILE:([^\n]+)")
      if code == 0 and file_path and file_path ~= "" then
        local name = basename(file_path)
        M.recent = util.prepend({ path = file_path, name = name, format = fmt }, M.recent, 5)
        M.status, M.progress, M.url = "", 0, ""
        M.copy_file(file_path, "Download complete", name .. " copied to the clipboard")
      else
        local last = (errors or ""):match("([^\n]+)%s*$")
        M.error = last or "Check that the link is valid and try again."
        M.status, M.progress = "", 0
        exec { "notify-send", "-a", "yt-dlp", "-u", "critical", "Download failed", M.error }
      end
    end,
  }
  return true
end

function M.cancel()
  if not job then return end
  canceled = true
  job:signal(15)
end

return M
