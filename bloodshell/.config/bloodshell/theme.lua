-- Gruvbox Material Dark Hard, "Tint" system. Green is the only accent; yellow and red are warning
-- and critical. State is shown with a tinted fill and colored text, never with borders.
return {
  font = "JetBrainsMono Nerd Font",
  icons = "Symbols Nerd Font",

  -- Surfaces, from darkest to lightest.
  bg0 = "#1d2021", bg1 = "#282828", bg2 = "#32302f", bg3 = "#3c3836", bg4 = "#504945",
  -- Text, from strongest to weakest.
  fg1 = "#ddc7a1", fg0 = "#d4be98", grey2 = "#a89984", grey1 = "#928374", grey0 = "#7c6f64",

  accent = "#a9b665", warning = "#d8a657", critical = "#ea6962", aqua = "#89b482", blue = "#7daea3",

  -- Accents mixed with bg0: the selected and active items sit on these.
  active_fill = "#333e34", active_hover = "#3c493d", warn_fill = "#473c29", crit_fill = "#442e2d", net_fill = "#2e3b3b",

  surface = "#1d2021", hover = "#32302f", pressed = "#3c3836", border = "#3c3836",
  -- What comes out of the bar has its color and no line: it is the same piece. What appears on its own
  -- (toasts, indicators, the password prompt) floats, one tone lighter. Both cast a shadow. `frame` is only for the
  -- lock screen and the screenshot tool, which sit on a picture.
  raised = "#282828", frame = "#7c6f64",
  shadow = { y = 4, blur = 12, color = "#00000080" }, radius_float = 8,
  radius = 3,

  -- Font sizes in logical pixels.
  caption = 11, label = 13, body = 14, title = 15, display = 28,
  icon = 16, icon_large = 19, bar_text = 14, bar_icon = 15,
}
