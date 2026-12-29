-- CPU, memory, disk, temperatures, and the heaviest processes.
local T, A, S, ui, util, tel, popups = require("theme"), require("lib.motion"), require("settings"), require("lib.ui"), require("lib.util"), require("services.telemetry"), require("services.popups")
local processes = require("menus.processes")

local cpu = component(function()
  local p, cores, bars = system.cpu, system.cores, { gap = 4, pad_top = 2 }
  for i, v in ipairs(cores) do
    bars[i] = col {
      grow = 1, w = 1, gap = 3,
      stack { h = 26, radius = 2, clip = true, bg = T.bg3, row { h_frac = 1, w_frac = 1, wipe = v / 100, wipe_from = "bottom", bg = tel.load_color(v), animate = A.gauge, ease = A.spring } },
      ui.caption(i - 1, T.grey0, { text_align = "center" }),
    }
  end
  local load, mhz = system.load, system.sensors.mhz or 0
  return ui.panel {
    ui.panel_heading("CPU · " .. #cores .. " threads · 60 s", util.round(p) .. "%", tel.load_color(p)),
    ui.sparkline { h = 56, values = system.cpu_history, samples = tel.samples, least = 44, color = tel.load_color(p), fill = tel.load_fill(p) },
    row(bars),
    row { h = 18, ui.caption(string.format("Load %.2f %.2f %.2f", load[1], load[2], load[3]), T.grey1, { grow = 1 }), mhz > 0 and ui.caption(string.format("%.1f GHz", mhz / 1000)) },
  }
end)

local function usage(label, ratio, detail)
  return row { h = 16, gap = 10, ui.caption(label, T.grey1, { w = 54 }), ui.meter(ratio, { grow = 1 }), ui.caption(detail, T.fg0, { w = 92, text_align = "end" }) }
end
local space = component(function()
  local m, d = system.memory, system.disk
  local function ratio(a, b) return b > 0 and a / b or 0 end
  return ui.panel {
    gap = 8,
    usage("Memory", m.ratio, tel.gib(m.used) .. " / " .. tel.gib(m.total) .. "G"),
    usage("Swap", ratio(m.swap_used, m.swap_total), tel.gib(m.swap_used) .. " / " .. tel.gib(m.swap_total) .. "G"),
    usage("Disk /", ratio(d.used, d.total), tel.gib(d.used, 0) .. " / " .. tel.gib(d.total, 0) .. "G"),
  }
end)
local heat = component(function()
  local s = system.sensors
  local function cell(label, v)
    v = v or 0
    return ui.kpi(label, v > 0 and util.round(v) .. "°" or "—", v > 0 and tel.temperature_color(v) or T.grey1)
  end
  return row { gap = S.gap, cell("CPU", s.cpu), cell("NVMe", s.nvme), cell("Board", s.board), cell("Wi-Fi", s.wifi) }
end)
local order = component(function()
  return ui.section("Processes", {
    trailing = ui.segmented { w = 150, small = true, options = { { "cpu", "CPU" }, { "memory", "Memory" } }, current = tel.sort.by, on_select = function(v) tel.sort.by = v end },
  })
end)

popups.menu {
  name = "system", title = "System", detail = function() return "Linux " .. system.kernel .. " · " .. tel.uptime() end,
  anchor = function() return system.memory.ratio >= S.memory_warning and "system" or "control" end,
  actions = function() return ui.icon_button { icon = "󰄪", on_click = function() popups.close(); exec { "kitty", "--app-id=blood-top", "-T", "blood-top", "-e", "blood-top" } end } end,
  body = function() return { cpu(), space(), heat(), order(), processes { count = 7 } } end,
  on_close = function() tel.sort.by = "cpu" end,
}
