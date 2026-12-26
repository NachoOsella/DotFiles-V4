local M = {}

function M.filter(list, keep)
  local out = {}
  for _, v in ipairs(list or {}) do if keep(v) then out[#out + 1] = v end end
  return out
end
function M.map(list, f)
  local out = {}
  for i, v in ipairs(list or {}) do out[i] = f(v, i) end
  return out
end
function M.find(list, test)
  for _, v in ipairs(list or {}) do if test(v) then return v end end
end
function M.take(list, n)
  local out = {}
  for i = 1, math.min(n, #list) do out[i] = list[i] end
  return out
end
-- Sorted copy, without touching the list the service published.
function M.sorted(list, before)
  local out = M.map(list, function(v) return v end)
  table.sort(out, before)
  return out
end
function M.prepend(item, list, max)
  local out = { item }
  for i = 1, math.min(#list, (max or #list + 1) - 1) do out[#out + 1] = list[i] end
  return out
end
-- Joins the parts that are not empty.
function M.join(sep, ...)
  local out = {}
  for _, v in ipairs { ... } do if v and v ~= "" then out[#out + 1] = v end end
  return table.concat(out, sep)
end
function M.clamp(v, low, high) return math.max(low, math.min(high, v)) end
function M.round(v) return math.floor(v + 0.5) end
function M.duration(seconds)
  if not seconds or seconds <= 0 then return "Unknown" end
  local h, m = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)
  return h > 0 and h .. "h " .. m .. "m" or m .. "m"
end
return M
