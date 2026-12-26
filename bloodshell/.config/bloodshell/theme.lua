-- Gruvbox Material Dark Hard, sistema "Tint". El verde es el único acento; amarillo y rojo son aviso
-- y crítico. El estado se muestra con un relleno teñido y texto de color, nunca con bordes.
return {
  font = "JetBrainsMono Nerd Font",
  icons = "Symbols Nerd Font",

  -- Superficies, de la más oscura a la más clara.
  bg0 = "#1d2021", bg1 = "#282828", bg2 = "#32302f", bg3 = "#3c3836", bg4 = "#504945",
  -- Texto, del más fuerte al más débil.
  fg1 = "#ddc7a1", fg0 = "#d4be98", grey2 = "#a89984", grey1 = "#928374", grey0 = "#7c6f64",

  accent = "#a9b665", warning = "#d8a657", critical = "#ea6962", aqua = "#89b482", blue = "#7daea3",

  -- Los acentos mezclados con bg0: sobre estos va lo elegido y lo activo.
  active_fill = "#333e34", active_hover = "#3c493d", warn_fill = "#473c29", crit_fill = "#442e2d", net_fill = "#2e3b3b",

  surface = "#1d2021", hover = "#32302f", pressed = "#3c3836", border = "#3c3836",
  radius = 3,

  -- Tamaños de letra en píxeles lógicos.
  caption = 11, label = 13, body = 14, title = 15, display = 28,
  icon = 16, icon_large = 19, bar_text = 14, bar_icon = 15,
}
