-- Las cuentas las hace qalc, así que unidades, monedas y funciones andan como en rofi-calc.
local util = require("lib.util")
local M = state { expression = "", preview = "", history = {} }

local wait
watch(function() return M.expression end, function(expression)
  if wait then wait:stop() end
  wait = timer(120, function()
    wait = nil
    local input = expression:match("^%s*(.-)%s*$")
    -- Sin números qalc lee palabras sueltas como unidades ("foo" son femtobar).
    if not input:find("%d") then M.preview = "" return end
    exec({ "qalc", "-t", "-set", "upxrates 0", input }, function(out, code)
      if M.expression ~= expression then return end
      local result = out:match("^%s*(.-)%s*$")
      -- qalc repite lo que no entiende.
      M.preview = code == 0 and result ~= input and result or ""
    end)
  end)
end)

function M.append(s) M.expression = M.expression .. s end
function M.backspace() M.expression = M.expression:gsub("[\192-\255]?[\128-\191]*.$", "", 1) end
function M.clear() M.expression, M.preview = "", "" end
function M.commit()
  if M.preview == "" then return end
  M.history = util.prepend({ expression = M.expression, result = M.preview }, M.history, 6)
  M.expression, M.preview = M.preview, ""
end
function M.copy(s) exec { "wl-copy", "--", s } end

ipc.on("calculator", "evaluate", function(s) M.expression = s end)
return M
