-- Volume, microphone, and brightness, at the bottom center of the focused monitor.
local T, S, A, ui, osd = require("theme"), require("settings"), require("lib.motion"), require("lib.ui"), require("services.osd")
local popups = require("services.popups")

overlay {
  name = "osd", namespace = "bloodshell:osd", each = "monitor", anchor = { "bottom" }, margin = { bottom = 82 }, width = 300 + popups.room, height = S.slider_height + 12 + popups.room + 4, click_through = true,
  visible = function(m) return osd.shown and osd.screen == m.name end,
  view = function()
    return popups.float(col(popups.raise {
      pad = 5,
      wipe_from = "bottom", animate = A.settle, ease = A.spring, enter = A.osd_enter, exit = A.osd_exit,
      ui.fill_slider {
        icon = osd.icon, track = T.bg0, h = S.slider_height + 2, value = osd.muted and 0 or osd.percent, to = osd.max, over = 100, muted = osd.muted,
        text = osd.muted and "mute" or osd.percent .. "%",
      },
    }))
  end,
}
