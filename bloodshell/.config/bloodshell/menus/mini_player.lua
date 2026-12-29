-- 44 px strip with what is playing. The background shows the progress, as in the bar.
local T, A, ui, util, player, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("lib.util"), require("services.player"), require("services.popups")

local fill = component(function()
  local p = player.current()
  return row { bg = p and p.status == "Playing" and T.active_fill or T.bg2, radius = T.radius, w_frac = p and player.progress(p) or 0, h_frac = 1, animate = 1000, ease = "linear" }
end)

return component(function()
  local p = player.current()
  if not p then return {} end
  local art = player.art(p)
  return stack {
    key = "player",
    h = 44, radius = T.radius, clip = true, bg = T.bg1,
    wipe_from = "top", animate = A.settle, ease = A.spring, enter = A.drawer_enter, leave = A.drawer_leave, slide = A.settle, fill {},
    row {
      h = 44, gap = 4, pad_right = 4,
      row {
        h = 44, grow = 1, w = 1, gap = 8, cursor = "pointer", on_click = function() popups.push("media") end,
        art ~= "" and image { key = art, animate = A.fade, ease = A.ease_out, enter = { opacity = 0 }, src = art, w = 44, h = 44, fit = "cover", radius = T.radius }
          or row { w = 44, h = 44, radius = T.radius, justify = "center", bg = T.warn_fill, ui.icon(player.icon(p), 20, T.warning) },
        col {
          key = p.title, animate = A.settle, ease = A.spring, enter = { opacity = 0, x = 8 },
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
