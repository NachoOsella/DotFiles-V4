-- Process table: program, pid, CPU, and memory. Without `by`, it is sorted the way the system menu sets it.
local T, ui, util, tel = require("theme"), require("lib.ui"), require("lib.util"), require("services.telemetry")

local function line(name, pid, cpu, memory, color, name_color)
  local function cell(s, w) return ui.caption(s, color, { w = w, text_align = "end" }) end
  return row { h = 20, ui.caption(name, name_color, { grow = 1, w = 1 }), spacer(6), cell(pid, 60), cell(cpu, 50), cell(memory, 60) }
end

return component(function(p)
  local by = p.by or tel.sort.by
  local rows = util.take(util.sorted(system.processes, function(a, b) return a[by] > b[by] end), p.count)
  local out = { line("Program", "Pid", "Cpu", "Mem", T.grey0, T.grey0) }
  out[1].h = 18
  for _, r in ipairs(rows) do
    out[#out + 1] = row { h = 1, bg = T.bg2 }
    out[#out + 1] = line(r.name, r.pid, string.format("%.1f%%", r.cpu), tel.size(r.memory), T.grey2, T.fg0)
  end
  if #rows == 0 then out[2] = row { h = 24, ui.caption("Reading processes…", T.grey0) } end
  return col(out)
end)
