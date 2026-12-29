-- Lock screen: the desktop at rest. The bar stays where it was, with only what is safe to press, and
-- the password goes in a panel like the menus. The state is told by the tint of the field.
-- Every button here works without the password: only music, volume, layout and sleep.
-- Preview without locking:
--   bloodshell shot --lock ~/.config/bloodshell /tmp/lock.png
--   bloodshell shot --lock --type "password" --eval 'fake("lock", { error = "Wrong password", attempts = 2, caps_lock = true })' ~/.config/bloodshell /tmp/lock-error.png
local T, S, A, ui, util, C = require("theme"), require("settings"), require("lib.motion"), require("lib.ui"), require("lib.util"), require("bar.chip")
local tel, player, energy, sound = require("services.telemetry"), require("services.player"), require("services.energy"), require("services.sound")

local BLUR, SCRIM = 24, "#1d202180"
-- The clock is read from afar, so it is the only text outside the type scale.
local CLOCK, FIELD_HEIGHT, STRIP_HEIGHT = 112, 40, 44
-- Where the clock ends and the panel starts, from the top of the screen.
local SPLIT = 0.47

local host = state { name = env.HOSTNAME or "archlinux" }
file.read("/etc/hostname", function(text)
  local name = text and text:match("^%s*(.-)%s*$") or ""
  if name ~= "" then host.name = name end
end)

-- Damped horizontal shake on wrong password.
local shake = state { x = 0 }
local shaker
watch(function() return lock.attempts end, function(now, before)
  if now <= (before or 0) then return end
  if shaker then shaker:stop() end
  shaker = animate {
    from = 0, to = 1, ms = 280, ease = "linear",
    step = function(t) shake.x = math.sin(t * math.pi * 5) * (1 - t) * (1 - t) * 7 end,
    done = function() shake.x, shaker = 0, nil end,
  }
end)

local volume = component(function()
  local muted = audio.muted
  local color = muted and T.warning or T.fg0
  return C.chip {
    tone = muted and "warn" or nil, on_click = sound.toggle_mute, on_wheel = function(steps) sound.adjust(-steps * S.volume_step) end,
    C.icon(sound.icon(audio.volume, muted), color), C.number(sound.percent(audio.volume, muted), color),
  }
end)

local charge = component(function()
  if not battery.available then return {} end
  local p = battery.percent
  local tone = not battery.charging and (p <= 15 and "crit" or p <= 30 and "warn") or nil
  local color = tone == "crit" and T.critical or tone and T.warning or T.fg0
  return C.chip { tone = tone, C.icon(energy.icon(), battery.charging and T.accent or color), C.number(p .. "%", color) }
end)

-- Same height, padding and frame as the real bar, so locking does not move it.
local function bar()
  return stack {
    h = S.bar_height, valign = "start", bg = T.bg0, animate = A.travel, ease = A.travel_spring, enter = { opacity = 0, y = -S.bar_height },
    bar_layout {
      h = S.bar_height, pad_x = S.bar_padding, gap = 16,
      left = row { h = S.chip_height, pad_x = 8, gap = 6, radius = T.radius, bg = T.active_fill, C.icon("󰌾", T.accent), ui.text("Locked", T.bar_text, T.accent) },
      right = row {
        gap = 2, volume(), charge(),
        session.can.suspend and ui.separator(),
        session.can.suspend and C.chip { on_click = function() session.suspend() end, hit_right = S.bar_padding, C.icon("󰤄", T.fg0), ui.text("Sleep", T.bar_text, T.fg0) },
      },
    },
  }
end

local clock = component(function()
  return col {
    align = "center", animate = A.travel, ease = A.travel_spring, enter = { opacity = 0, y = -10 },
    ui.text(time.format("%H:%M"), CLOCK, T.fg1, { weight = 600 }),
    ui.text(time.format("%A, %-d %B"), T.title, T.fg0),
  }
end)

-- The layout is next to the password because it is the usual reason for a wrong one.
local layout = component(function()
  if keyboard.code == "" then return {} end
  local many = #keyboard.layouts > 1
  return C.chip {
    on_click = many and function() keyboard.next() end or nil,
    C.icon("󰌌", T.grey1), ui.text(keyboard.code:upper(), T.label, T.grey2),
  }
end)

local function field(failed)
  -- At rest it is the text field of the menus. With something to say, the fill says it and the frame steps back.
  local edge = failed and "#ea69624d" or lock.checking and "#a9b6654d" or T.accent
  return row {
    x = shake.x,
    row {
      grow = 1, h = FIELD_HEIGHT, pad_left = 12, pad_right = 8, gap = 10, radius = T.radius, border = edge,
      animate = A.fade, ease = A.ease_out,
      bg = failed and T.crit_fill or lock.checking and T.active_fill or T.bg0,
      lock.checking and row { w = T.icon, justify = "center", spinner { size = 14, color = T.accent } }
        or ui.icon("󰌾", T.icon, failed and T.critical or T.grey1, { w = T.icon, animate = A.fade, ease = A.ease_out }),
      input {
        key = "password", w = 1, grow = 1, size = T.title, color = T.fg1,
        placeholder = lock.checking and "Checking…" or "Password", placeholder_color = lock.checking and T.accent or failed and T.critical or T.grey0,
      },
      lock.caps_lock and row {
        key = "caps", h = S.chip_height, pad_x = 8, gap = 6, radius = T.radius, bg = T.warn_fill,
        animate = A.settle, ease = A.spring, enter = { opacity = 0, x = 6 }, slide = A.settle,
        C.icon("󰪛", T.warning), ui.text("Caps Lock", T.label, T.warning),
      },
      layout(),
    },
  }
end

-- PAM's own messages can be long, such as when too many attempts lock the account.
local function message(failed)
  local n = lock.attempts
  local said = failed and lock.error or lock.info ~= "" and lock.info or lock.checking and "" or "Enter unlocks, Esc clears"
  return row {
    min_h = 18, gap = 12, align = "start",
    row { grow = 1, shrink = 1, ui.note(said, failed and T.critical or T.grey1) },
    n > 0 and ui.caption(n .. (n == 1 and " failed attempt" or " failed attempts"), T.grey1, { shrink = 0 }),
  }
end

local progress = component(function()
  local p = player.current()
  return row { bg = p and p.status == "Playing" and T.active_fill or T.bg2, radius = T.radius, w_frac = p and player.progress(p) or 0, h_frac = 1, animate = 1000, ease = "linear" }
end)

-- The strip of the control center, without the link to the media menu.
local track = component(function()
  local p = player.current()
  if not p then return {} end
  local art = player.art(p)
  return stack {
    h = STRIP_HEIGHT, radius = T.radius, clip = true, bg = T.bg1,
    wipe_from = "top", animate = A.settle, ease = A.spring, enter = A.drawer_enter, progress {},
    row {
      h = STRIP_HEIGHT, gap = 8, pad_right = 8,
      art ~= "" and image { src = art, w = STRIP_HEIGHT, h = STRIP_HEIGHT, fit = "cover", radius = T.radius }
        or row { w = STRIP_HEIGHT, h = STRIP_HEIGHT, radius = T.radius, justify = "center", bg = T.bg2, ui.icon(player.icon(p), 20, T.grey2) },
      col {
        grow = 1, shrink = 1,
        ui.text(p.title ~= "" and p.title or "Unknown", T.label, T.fg1, { weight = 600 }), ui.caption(util.join(" · ", p.artist, p.identity), T.grey2),
      },
      row {
        gap = 2,
        ui.icon_button { icon = "󰒮", enabled = p.can_previous, on_click = function() media.previous(p.id) end },
        ui.icon_button { icon = p.status == "Playing" and "󰏤" or "󰐊", color = T.fg1, enabled = p.can_play, on_click = function() media.play_pause(p.id) end },
        ui.icon_button { icon = "󰒭", enabled = p.can_next, on_click = function() media.next(p.id) end },
      },
    },
  }
end)

local panel = component(function()
  local failed = lock.error ~= "" and not lock.checking
  return col {
    w = S.popup_width, bg = T.surface, border = T.frame, radius = T.radius, gap = 8,
    pad = { 0, S.popup_padding, S.popup_padding, S.popup_padding },
    wipe_from = "top", animate = A.travel, ease = A.travel_spring, enter = { opacity = 0, y = 12, wipe = 0.94 },
    row {
      h = S.header_height, gap = 8,
      ui.text(util.join("@", env.USER or "user", host.name), T.title, T.fg1, { weight = 600, grow = 1 }),
      ui.caption(tel.uptime(), T.grey1, { shrink = 0 }),
    },
    field(failed), message(failed), track(),
  }
end)

lock_screen {
  view = function()
    return stack {
      w_frac = 1, h_frac = 1, bg = T.bg0,
      image { src = S.wallpaper, w_frac = 1, h_frac = 1, fit = "cover", blur = BLUR },
      row { w_frac = 1, h_frac = 1, bg = SCRIM },
      -- Two parts that meet at a fixed height: a message or a song never moves the clock or the field.
      col {
        w_frac = 1, h_frac = 1,
        col { h = 1, grow = SPLIT, align = "center", justify = "end", pad_bottom = 28, clock() },
        col { h = 1, grow = 1 - SPLIT, align = "center", panel() },
      },
      bar(),
    }
  end,
}

session.on("lock", session_lock)
session.on("sleep", function(starts) if starts then session_lock() end end)
