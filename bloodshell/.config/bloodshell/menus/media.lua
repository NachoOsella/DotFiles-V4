-- What is playing: cover art, progress, and controls. The volume is in Sound.
local T, A, ui, util, player, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("lib.util"), require("services.player"), require("services.popups")

local wheel = player.wheel()
local cover = component(function()
  local p = player.current()
  local art, spotify = p and player.art(p) or "", p and player.is_spotify(p)
  return row {
    animate = A.fade, ease = A.ease_out, w = 84, h = 84, radius = T.radius, justify = "center", bg = spotify and T.warn_fill or T.net_fill, on_wheel = wheel,
    art ~= "" and image { key = art, animate = A.fade, ease = A.ease_out, enter = { opacity = 0 }, src = art, w = 84, h = 84, fit = "cover", radius = T.radius } or ui.icon(spotify and "󰎈" or "󰖟", 34, spotify and T.warning or T.blue),
  }
end)
local track = component(function()
  local p = player.current()
  local album = p and util.join(" · ", p.album, p.identity) or ""
  return row {
    h = 84, gap = 12, cover(),
    col {
      -- The next song comes in from the side.
      key = p and p.title or "none", animate = A.settle, ease = A.spring, enter = { opacity = 0, x = 10 },
      grow = 1, shrink = 1, gap = 2,
      ui.text(p and p.title ~= "" and p.title or "Nothing playing", T.title, T.fg1, { weight = 600 }),
      ui.text(p and p.artist or "", T.body, T.grey2), album ~= "" and ui.caption(album),
    },
  }
end)
local seek = component(function()
  local p = player.current()
  if not p or p.length <= 0 then return {} end
  local at = media.position(p)
  return ui.fill_slider {
    h = 28, from = 0, to = math.max(1, p.length), value = at, label = player.time(at), text = player.time(p.length), muted = p.status ~= "Playing",
    on_change = p.can_seek and function(v) media.seek(p.id, v) end or nil,
  }
end)
local controls = component(function()
  local p = player.current()
  if not p then return {} end
  local function big(icon, enabled, f, selected) return ui.icon_button { icon = icon, height = 40, size = 20, enabled = enabled, selected = selected, on_click = f } end
  return bar_layout {
    h = 42, pad_x = 40,
    left = p.shuffle ~= nil and ui.icon_button { icon = "󰒟", selected = p.shuffle, on_click = function() media.set_shuffle(p.id, not p.shuffle) end } or spacer(28),
    center = row {
      gap = 6,
      big("󰒮", p.can_previous, function() media.previous(p.id) end),
      big(p.status == "Playing" and "󰏤" or "󰐊", p.can_play, function() media.play_pause(p.id) end, true),
      big("󰒭", p.can_next, function() media.next(p.id) end),
    },
    right = p.loop and p.loop ~= "" and ui.icon_button { icon = p.loop == "Track" and "󰑘" or "󰑖", selected = p.loop ~= "None", on_click = function() player.cycle_loop(p) end } or spacer(28),
  }
end)

popups.menu {
  name = "media", anchor = "media", title = "Now playing",
  detail = function() local p = player.current(); return p and p.status == "Playing" and "playing" or "paused" end,
  actions = function()
    local all, now = player.all(), player.current()
    if #all < 2 then return nil end
    return ui.segmented {
      small = true, current = now.id, on_select = function(id) player.choice.id = id end,
      options = util.map(util.take(all, 3), function(p) return { p.id, p.identity ~= "" and p.identity or "Player" } end),
    }
  end,
  body = function() return { track(), seek(), controls() } end,
  on_close = function() player.choice.id = nil end,
}
