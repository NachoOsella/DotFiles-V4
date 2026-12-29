-- Download a video or its audio with yt-dlp and copy the file to the clipboard.
local T, A, ui, util, ytdlp, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("lib.util"), require("services.ytdlp"), require("services.popups")

local FORMATS = { { "video", "Video" }, { "audio", "Audio (mp3)" } }

local function start()
  if ytdlp.start() then popups.close() end
end

local progress_box = component(function()
  if not ytdlp.downloading then return {} end
  return ui.panel {
    key = "progress",
    gap = 6, wipe_from = "top", animate = A.settle, ease = A.spring, enter = A.drawer_enter, leave = A.drawer_leave,
    row {
      gap = 8,
      ui.text(ytdlp.status, T.label, T.fg1, { weight = 600, grow = 1 }),
      ui.caption(ytdlp.active_format == "audio" and "MP3" or "Video", T.accent, { shrink = 0 }),
      ui.text_button { label = "Cancel", on_click = ytdlp.cancel },
    },
    ui.meter(ytdlp.progress, { color = T.accent }),
  }
end)

local recent = component(function()
  if #ytdlp.recent == 0 then return {} end
  return col {
    key = "recent", gap = 2, ui.section("Recent"),
    util.map(ytdlp.recent, function(item, i)
      return ui.list_row {
        key = i,
        icon = item.format == "audio" and "󰎈" or "󰕧",
        label = item.name,
        detail = item.format == "audio" and "MP3" or "Video",
        hover_detail = "Copy",
        on_click = function()
          ytdlp.copy_file(item.path, "Copied", item.name .. " copied to the clipboard")
          popups.close()
        end,
      }
    end),
  }
end)

popups.menu {
  name = "ytdlp", keyboard = true, width = 460, title = "yt-dlp",
  actions = function()
    local valid = not ytdlp.downloading and ytdlp.url:match("^%s*https?://%S+%s*$") ~= nil
    return ui.text_button { label = "Download", tone = "primary", enabled = valid, on_click = start }
  end,
  body = function()
    return {
      ui.field {
        h = 36, pad = 12, bg = T.bg1, border = T.bg4, icon = "󰌷", placeholder = "Video or audio link",
        text = ytdlp.url,
        on_change = function(s) ytdlp.url, ytdlp.error = s, "" end,
        on_submit = start,
      },
      ui.segmented {
        w = 440, options = FORMATS, current = ytdlp.format,
        on_select = function(f) ytdlp.format = f end,
      },
      ytdlp.error ~= "" and ui.notice(ytdlp.error, T.critical),
      progress_box(),
      recent(),
      ui.caption("Enter download  ·  Tab switch format  ·  Esc close", T.grey0),
    }
  end,
  on_key = function(key)
    if key == "Tab" or key == "shift+Tab" then
      ytdlp.format = ytdlp.format == "video" and "audio" or "video"
      return true
    end
  end,
  on_open = function()
    ytdlp.error = ""
    if not ytdlp.downloading then
      ytdlp.url = ""
      ytdlp.fill_from_clipboard()
    end
  end,
}
