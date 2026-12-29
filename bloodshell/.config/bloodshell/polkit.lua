-- The password prompt for programs that ask for administrator rights.
local T, A, ui = require("theme"), require("lib.motion"), require("lib.ui")
local popups = require("services.popups")
polkit.keep()
polkit.on("error", function(why) exec { "notify-send", "-a", "Polkit", "-u", "critical", "No password prompt", why } end)

overlay {
  name = "polkit", namespace = "bloodshell:polkit", width = 400 + popups.room, keyboard = "exclusive",
  visible = function() return polkit.request ~= nil end,
  on_key = function(key) if key == "Escape" then polkit.cancel() end end,
  view = function()
    local r = polkit.request
    if not r then return col {} end
    local checking = r.prompt == ""
    local problem = r.error ~= "" and r.error or r.info
    return popups.float(col(popups.raise {
      pad = 14, gap = 10,
      resize = true, animate = true, ease = A.spring, enter = A.pop_enter, exit = A.pop_exit,
      row {
        gap = 10, ui.icon("󰒃", T.icon_large, T.accent),
        ui.text("Authentication required", T.title, T.fg1, { weight = 600, grow = 1 }),
      },
      ui.text(r.message, T.body, T.fg0, { lines = 4 }),
      ui.caption(r.user, T.grey1),
      row {
        h = 36, pad_x = 10, gap = 10, radius = T.radius, bg = checking and T.active_fill or T.bg0,
        border = checking and "#a9b6654d" or T.accent, animate = A.fade, ease = A.ease_out,
        checking and row { w = T.icon, justify = "center", spinner { size = 14, color = T.accent } } or ui.icon("󰌾", T.icon, T.grey0),
        input {
          key = "password" .. r.id, focus = true, password = not r.echo, placeholder = checking and "Checking…" or r.prompt:gsub(":%s*$", ""),
          placeholder_color = checking and T.accent or T.grey0, color = T.fg1, selection_color = T.bg4, size = T.body, on_submit = polkit.respond,
        },
      },
      problem ~= "" and row {
        animate = A.fade, ease = A.ease_out, enter = A.note_enter, leave = A.note_leave,
        ui.note(problem, r.error ~= "" and T.critical or T.grey1),
      },
      row {
        gap = 8, ui.caption("Enter confirm  ·  Esc cancel", T.grey0, { grow = 1 }),
        ui.text_button { label = "Cancel", on_click = function() polkit.cancel() end },
      },
    }))
  end,
}
