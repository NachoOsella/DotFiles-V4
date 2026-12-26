-- Una notificación, igual en los avisos y en el centro.
local T, S, ui, inbox, popups = require("theme"), require("settings"), require("lib.ui"), require("services.inbox"), require("services.popups")

-- Los chats mandan la foto de quien escribe como una imagen chica y cuadrada. Lo demás es una vista previa.
local function is_avatar(w, h) return w > 0 and h > 0 and math.max(w, h) <= 512 and w / h >= 0.8 and w / h <= 1.25 end

return function(p)
  local n, critical = p.item, p.item.urgency == 2
  local icon = inbox.icon(n)
  local picture = n.image ~= "" and n.image ~= icon and n.image or nil
  local pw, ph = 0, 0
  if picture then pw, ph = image_size(picture) end
  local avatar = is_avatar(pw, ph)
  local base = critical and T.crit_fill or p.toast and T.surface or T.bg1

  local default, actions = nil, {}
  for _, a in ipairs(n.actions) do
    if a.id == "default" then default = a elseif a.label ~= "" then actions[#actions + 1] = a end
  end
  local function hide() inbox.hide_toast(n.id) end
  local function open()
    if default then notifications.invoke(n.id, "default") end
    if p.toast then hide() elseif default then popups.close() end
  end

  local buttons = { wrap = true, gap = 6, pad_top = 6 }
  for i, a in ipairs(actions) do
    buttons[i] = button {
      h = 26, pad_x = 10, radius = T.radius, animate = S.fast,
      bg = i == 1 and T.active_fill or T.bg2, hover_bg = i == 1 and T.active_hover or T.bg3, press_bg = i ~= 1 and T.bg4 or nil,
      on_click = function() notifications.invoke(n.id, a.id) end,
      ui.text(a.label, T.label, i == 1 and T.accent or T.fg0),
    }
  end

  local face
  if avatar then
    face = stack {
      w = 32, h = 32, image { src = picture, w = 32, h = 32, fit = "cover" },
      icon and row { w = 20, h = 20, x = 5, y = 5, align_self = "end", valign = "end", justify = "center", bg = base, image { src = icon, w = 16, h = 16 } },
    }
  elseif icon then
    face = row { w = 32, h = 32, justify = "center", image { src = icon, w = 26, h = 26 } }
  else
    face = row { w = 32, h = 32, radius = T.radius, justify = "center", bg = critical and "#ea696224" or T.bg2, ui.icon("󰂚", T.icon, critical and T.critical or T.grey2) }
  end

  local preview
  if picture and not avatar and pw > 0 then
    local w = math.min(356, pw)
    preview = row { pad_top = 6, image { src = picture, w = math.min(w, 180 * pw / ph), h = math.min(180, w * ph / pw) } }
  end

  local who = (p.toast and n.app ~= "" and n.app .. "  ·  " or "") .. inbox.ago(n.time)
  return stack {
    bg = base, hover_bg = not critical and (p.toast and T.bg1 or T.bg2) or nil, border = p.toast and T.border or nil, radius = T.radius, clip = true, animate = S.fast,
    cursor = default and "pointer" or nil, on_click = open, on_middle_click = function() notifications.dismiss(n.id) end,
    row {
      pad = { 10, 10, p.timeout and p.timeout > 0 and 12 or 10, 10 }, gap = 10, align = "start",
      face,
      col {
        grow = 1, shrink = 1, gap = 2,
        row {
          gap = 4, h = 20,
          ui.text(n.summary ~= "" and n.summary or n.app, T.label, critical and T.critical or T.fg1, { weight = 600, grow = 1 }),
          spacer(4), ui.caption(who, T.grey0, { shrink = 0 }),
          -- El lugar del botón está siempre, para que la hora no salte cuando aparece.
          stack { w = 20, h = 20, row { show = "hover", ui.icon_button { icon = "󰅖", height = 20, size = T.label, on_click = function() notifications.dismiss(n.id) end } } },
        },
        n.body ~= "" and ui.text(n.body, T.caption + 1, T.grey2, { markup = true, lines = 4, leading = 1.1 }),
        preview, #actions > 0 and row(buttons),
      },
    },
    p.timeout and p.timeout > 0 and row { valign = "end", h = 2, bg = critical and T.critical or T.accent, countdown = p.timeout, on_expire = hide },
  }
end
