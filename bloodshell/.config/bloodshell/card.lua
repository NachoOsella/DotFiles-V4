-- One notification, the same in toasts and in the center.
local T, A, ui, inbox, popups = require("theme"), require("lib.motion"), require("lib.ui"), require("services.inbox"), require("services.popups")

-- Chat apps send the photo of the sender as a small square image. Anything else is a preview.
local function is_avatar(w, h) return w > 0 and h > 0 and math.max(w, h) <= 512 and w / h >= 0.8 and w / h <= 1.25 end

return function(p)
  local n, critical = p.item, p.item.urgency == 2
  local icon = inbox.icon(n)
  local picture = n.image ~= "" and n.image ~= icon and n.image or nil
  local pw, ph = 0, 0
  if picture then pw, ph = image_size(picture) end
  local avatar = is_avatar(pw, ph)
  local base = critical and T.crit_fill or p.toast and T.raised or T.bg1

  local default, actions = nil, {}
  for _, a in ipairs(n.actions) do
    if a.id == "default" then default = a elseif a.label ~= "" then actions[#actions + 1] = a end
  end
  local function hide() inbox.hide_toast(n.id) end
  local writing = n.can_reply and inbox.writing(n.id, p.toast == true)
  local function open()
    if default then notifications.invoke(n.id, "default") end
    if p.toast then hide() elseif default then popups.close() end
  end

  local buttons = { wrap = true, gap = 6, pad_top = 6 }
  local function add(label, on_click)
    local main = #buttons == 0
    buttons[#buttons + 1] = button {
      h = 26, pad_x = 10, radius = T.radius, animate = A.quick, ease = A.ease_out,
      bg = main and T.active_fill or T.bg2, hover_bg = main and T.active_hover or T.bg3, press_bg = not main and T.bg4 or nil,
      on_click = on_click,
      ui.text(label, T.label, main and T.accent or T.fg0),
    }
  end
  if n.can_reply then add("Reply", function() inbox.write(n, p.toast == true) end) end
  for _, a in ipairs(actions) do add(a.label, function() notifications.invoke(n.id, a.id) end) end

  local field
  if writing then
    field = col {
      key = "reply", leave = A.drawer_leave, pad_top = 8, gap = 4, wipe_from = "top", animate = A.settle, ease = A.spring, enter = A.drawer_enter, on_click = function() end,
      ui.field { h = 32, placeholder = n.placeholder ~= "" and n.placeholder or "Write a reply", text = inbox.reply.text,
        on_change = function(t) inbox.reply.text = t end, on_submit = inbox.send },
      ui.caption("Enter send  ·  Esc cancel", T.grey0),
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
    bg = base, hover_bg = not critical and T.bg2 or nil, radius = p.toast and T.radius_float or T.radius, shadow = p.toast and T.shadow or nil, clip = true,
    animate = A.fade, ease = A.ease_out,
    cursor = default and not writing and "pointer" or nil, on_click = not writing and open or nil, on_middle_click = function() notifications.dismiss(n.id) end,
    row {
      pad = { 10, 10, p.timeout and p.timeout > 0 and 12 or 10, 10 }, gap = 10, align = "start",
      face,
      col {
        grow = 1, shrink = 1, gap = 2,
        row {
          gap = 4, h = 20,
          ui.text(n.summary ~= "" and n.summary or n.app, T.label, critical and T.critical or T.fg1, { weight = 600, grow = 1 }),
          spacer(4), ui.caption(who, T.grey0, { shrink = 0 }),
          -- The button's space is always reserved, so the time does not jump when it appears.
          stack { w = 20, h = 20, row { show = "hover", animate = A.quick, ease = A.ease_out, ui.icon_button { icon = "󰅖", height = 20, size = T.label, on_click = function() notifications.dismiss(n.id) end } } },
        },
        n.body ~= "" and ui.text(n.body, T.caption + 1, T.grey2, { markup = true, lines = 4, leading = 1.1 }),
        preview, not writing and #buttons > 0 and row(buttons), field,
      },
    },
    p.timeout and p.timeout > 0 and row { valign = "end", h = 2, bg = critical and T.critical or T.accent, countdown = p.timeout, on_expire = hide },
  }
end
