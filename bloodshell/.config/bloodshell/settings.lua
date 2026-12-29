return {
  bar_height = 30, chip_height = 22, bar_padding = 4, media_max_width = 460,
  -- The margin is the room around whatever floats: its shadow, and the curves that join a menu to the bar.
  popup_width = 420, popup_margin = 12, popup_padding = 10, header_height = 40,
  row_height = 38, slider_height = 30, tile_height = 50, gap = 6,
  -- How long a toast stays. Each app can ask for its own time, within these limits.
  notification_timeout = 4000, notification_min = 2000, notification_max = 8000,
  -- The first workspaces show even when empty; with two monitors, 6 is the laptop one.
  workspaces = 10, persistent = 5, persistent_dual = 6,
  volume_step = 0.05, memory_warning = 0.8,
  battery_low = 20, battery_critical = 10,
  -- City for the weather, such as "Cordoba". Empty: wttr.in guesses it from the IP address.
  weather_location = "",
  -- scripts/set-wallpaper.sh rewrites this line.
  wallpaper = (env.HOME or "") .. "/dotfiles/assets/wallpapers/wallpaper.png",
}
