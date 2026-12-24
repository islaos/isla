-- Prints every hl.* call a Hyprland config file makes, one line each, against a stub.
--
-- Usage: lua record.lua FILE [PRELUDE]  (PRELUDE is Lua run before FILE, the
-- tables Nix prepends).
local function show(value)
  if type(value) == "string" then
    return string.format("%q", value)
  end
  if type(value) ~= "table" then
    return type(value) == "function" and "<function>" or tostring(value)
  end
  if value.call then
    local args = {}
    for i, a in ipairs(value.args) do
      args[i] = show(a)
    end
    return value.call .. "(" .. table.concat(args, ", ") .. ")"
  end
  local keys = {}
  for k in pairs(value) do
    keys[#keys + 1] = k
  end
  table.sort(keys, function(a, b)
    return tostring(a) < tostring(b)
  end)
  local out = {}
  for i, k in ipairs(keys) do
    out[i] = tostring(k) .. " = " .. show(value[k])
  end
  return "{ " .. table.concat(out, ", ") .. " }"
end

-- `hl.a.b(x)` records nothing itself: it is a value, printed where a bind
-- takes it. The calls of `hl.a(x)` are the config's effects.
local function node(path)
  return setmetatable({}, {
    __index = function(_, k)
      return node(path .. "." .. k)
    end,
    __call = function(_, ...)
      return { call = path, args = { ... } }
    end,
  })
end

hl = setmetatable({ dsp = node("hl.dsp") }, {
  __index = function(_, name)
    return function(...)
      print(show({ call = "hl." .. name, args = { ... } }))
    end
  end,
})

if arg[2] then
  assert(load(arg[2]))()
end
dofile(arg[1])
