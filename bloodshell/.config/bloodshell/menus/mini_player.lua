-- 44 px strip with what is playing. The background shows the progress, as in the bar.
local T, ui, util, player, popups = require("theme"), require("lib.ui"), require("lib.util"), require("services.player"), require("services.popups")

local fill = component(function()
  local p = player.current()
  return row { bg = p and p.status == "Playing" and T.active_fill or T.bg2, radius = T.radius, w_frac = p and player.progress(p) or 0, h_frac = 1, animate = 1000, ease = "linear" }
end)

return component(function()
  local p = player.current()
  if not p then return {} end
  local art = player.art(p)
  return stack {
    h = 44, radius = T.radius, clip = true, bg = T.bg1, fill {},
    row {
      h = 44, gap = 4, pad_right = 4,
      row {
        h = 44, grow = 1, w = 1, gap = 8, cursor = "pointer", on_click = function() popups.push("media") end,
        art ~= "" and image { src = art, w = 44, h = 44, fit = "cover", radius = T.radius }
          or row { w = 44, h = 44, radius = T.radius, justify = "center", bg = T.warn_fill, ui.icon(player.icon(p), 20, T.warning) },
        col {
          grow = 1, shrink = 1, ui.text(p.title, T.label, T.fg1, { weight = 600 }), ui.caption(util.join(" · ", p.artist, p.identity), T.grey2),
        },
      },
      row {
        gap = 2,
        ui.icon_button { icon = "󰒮", enabled = p.can_previous, on_click = function() media.previous(p.id) end },
        ui.icon_button { icon = p.status == "Playing" and "󰏤" or "󰐊", color = T.fg1, on_click = function() media.play_pause(p.id) end },
        ui.icon_button { icon = "󰒭", enabled = p.can_next, on_click = function() media.next(p.id) end },
      },
    },
  }
end)
