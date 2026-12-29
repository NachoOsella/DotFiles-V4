-- Desktop wallpaper: one background layer per monitor, covering behind the bar.
local T, S = require("theme"), require("settings")

window {
  name = "wallpaper", namespace = "bloodshell:wallpaper", layer = "background",
  each = "monitor", anchor = { "top", "bottom", "left", "right" }, reserve = -1, click_through = true,
  view = function()
    return stack {
      w_frac = 1, h_frac = 1, bg = T.bg0,
      image { src = S.wallpaper, w_frac = 1, h_frac = 1, fit = "cover" },
    }
  end,
}
