-- The track that is playing. The pill fills with the progress: green while playing, gray when paused.
local T, S, A, player, popups = require("theme"), require("settings"), require("lib.motion"), require("services.player"), require("services.popups")
local C = require("bar.chip")

local wheel = player.wheel()
local fill = component(function(p)
  return row { bg = p.playing and T.active_fill or T.bg3, radius = T.radius, w_frac = player.progress(player.current() or p.track), h_frac = 1, animate = 1000, ease = "linear" }
end)

return component(function(m)
  local p = player.current()
  if not p then return {} end
  local playing, active = p.status == "Playing", popups.is_root("media", m.name)
  local room = S.media_max_width - 24 - 8 - T.bar_icon
  return stack {
    key = "media", h = S.chip_height, max_w = S.media_max_width, radius = T.radius, clip = true, bg = T.bg1, cursor = "pointer", hit_top = 4, hit_bottom = 4,
    border = active and T.accent or "#00000000", hover_border = not active and T.bg4 or nil, animate = A.fade, ease = A.ease_out, enter = A.chip_enter, leave = A.chip_leave,
    on_click = function() popups.toggle("media", m.name) end,
    on_right_click = function() media.play_pause(p.id) end, on_middle_click = function() media.play_pause(p.id) end,
    on_wheel = wheel, on_hover = function(on) popups.hover_chip("media", on) end,
    fill { playing = playing, track = p },
    row {
      h = S.chip_height, pad_x = 12, gap = 8,
      C.icon(playing and player.icon(p) or "󰏤", playing and T.accent or T.grey0),
      text { p.title, size = T.bar_text, color = playing and T.fg0 or T.grey1, animate = A.fade, ease = A.ease_out, max_w = p.artist ~= "" and room * 0.6 or nil },
      p.artist ~= "" and text { p.artist, size = T.bar_text - 1, color = T.grey1 },
    },
  }
end)
