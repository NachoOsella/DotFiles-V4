-- The password prompt for programs that ask for administrator rights.
local T, S, ui = require("theme"), require("settings"), require("lib.ui")
local popups = require("services.popups")
polkit.keep()
polkit.on("error", function(why) exec { "notify-send", "-a", "Polkit", "-u", "critical", "No password prompt", why } end)

overlay {
  name = "polkit", namespace = "bloodshell:polkit", width = 400, keyboard = "exclusive",
  visible = function() return polkit.request ~= nil end,
  on_key = function(key) if key == "Escape" then polkit.cancel() end end,
  view = function()
    local r = polkit.request
    if not r then return col {} end
    local checking = r.prompt == ""
    local problem = r.error ~= "" and r.error or r.info
    return popups.below(col {
      bg = T.surface, border = T.frame, radius = T.radius, pad = 14, gap = 10, animate = S.fast, enter = { opacity = 0, y = 6 },
      row {
        gap = 10, ui.icon("󰒃", T.icon_large, T.accent),
        ui.text("Authentication required", T.title, T.fg1, { weight = 600, grow = 1 }),
      },
      ui.text(r.message, T.body, T.fg0, { lines = 4 }),
      ui.caption(r.user, T.grey1),
      row {
        h = 36, pad_x = 10, gap = 10, radius = T.radius, bg = T.bg0, border = checking and T.bg4 or T.accent,
        ui.icon("󰌾", T.icon, T.grey0),
        input {
          key = "password" .. r.id, focus = true, password = not r.echo, placeholder = checking and "Checking" or r.prompt:gsub(":%s*$", ""),
          placeholder_color = T.grey0, color = T.fg1, selection_color = T.bg4, size = T.body, on_submit = polkit.respond,
        },
      },
      problem ~= "" and ui.note(problem, r.error ~= "" and T.critical or T.grey1),
      row {
        gap = 8, ui.caption("Enter confirm  ·  Esc cancel", T.grey0, { grow = 1 }),
        ui.text_button { label = "Cancel", on_click = function() polkit.cancel() end },
      },
    })
  end,
}
