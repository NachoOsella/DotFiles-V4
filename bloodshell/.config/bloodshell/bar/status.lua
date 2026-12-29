-- What shows up only while it matters: recording, downloads, screen sharing, microphone, and keeping awake.
local T, A, sound, recording, ytdlp, session, popups = require("theme"), require("lib.motion"), require("services.sound"), require("services.recording"), require("services.ytdlp"), require("services.session"), require("services.popups")
local C = require("bar.chip")

return component(function(m)
  local function mic(tone, icon, color)
    return C.chip {
      key = "mic", tone = tone, C.icon(icon, color), on_click = function() popups.toggle("sound", m.name) end,
      on_right_click = sound.toggle_mic, on_middle_click = sound.toggle_mic,
    }
  end
  local live = #sound.captures() > 0
  return row {
    gap = 2,
    recording.recording and C.chip {
      key = "recording", tone = "crit", on_click = recording.stop, C.icon("󰻃", T.critical, { loop = A.pulse }), C.number(recording.elapsed_text(), T.critical, "00:00"),
    },
    ytdlp.downloading and C.chip {
      key = "ytdlp", on_click = function() popups.toggle("ytdlp", m.name) end,
      C.icon("󰇚", T.accent, { loop = A.float_down }), C.number(ytdlp.percent_text(), T.accent, "100%"),
    },
    sound.screen_shared() and C.chip { key = "screen", tone = "crit", C.icon("󰹑", T.critical) },
    live and not audio.mic_muted and mic("warn", "󰍬", T.warning),
    audio.mic_muted and mic(nil, "󰍭", T.grey0),
    session.awake and C.chip { key = "awake", C.icon("󰅶", T.accent), on_click = session.toggle_awake },
  }
end)
