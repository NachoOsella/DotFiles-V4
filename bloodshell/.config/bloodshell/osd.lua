-- Volume, microphone, and brightness, at the bottom center of the focused monitor.
local T, S, ui, osd = require("theme"), require("settings"), require("lib.ui"), require("services.osd")
local popups = require("services.popups")

overlay {
  name = "osd", namespace = "bloodshell:osd", each = "monitor", anchor = { "bottom" }, margin = { bottom = 96 }, width = 300, height = S.slider_height + 14, click_through = true,
  visible = function(m) return osd.shown and osd.screen == m.name end,
  view = function()
    return popups.below(col {
      bg = T.surface, border = T.frame, radius = T.radius, pad = 5, animate = S.fast, enter = { opacity = 0, y = 6 }, exit = { opacity = 0, y = 6 },
      ui.fill_slider {
        icon = osd.icon, h = S.slider_height + 2, value = osd.muted and 0 or osd.percent, to = osd.max, over = 100, muted = osd.muted,
        text = osd.muted and "mute" or osd.percent .. "%",
      },
    })
  end,
}
