-- LuaJIT syntax extensions used by recent Path of Building releases:
-- const declarations, continue, safe navigation (?.), and arrow functions.

local function check(expected, actual, message)
  assert(expected == actual, (message or "check") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

-- const declarations behave as locals
const constant = 7
const first, second = 10, 20
check(7, constant, "const")
check(30, first + second, "multiple const")
const getConstant = |value| -> value + constant
check(12, getConstant(5), "const upvalue")

-- continue in while, numeric for, generic for and repeat loops
local values = {}
local index = 0
while index < 5 do
  index = index + 1
  if index % 2 == 0 then continue end
  values[#values + 1] = index
end
check("1,3,5", table.concat(values, ","), "while continue")

values = {}
for i = 1, 4 do
  if i == 2 then continue end
  values[#values + 1] = i
end
check("1,3,4", table.concat(values, ","), "numeric for continue")

values = {}
for _, value in ipairs({ 1, 2, 3 }) do
  if value == 2 then continue end
  values[#values + 1] = value
end
check("1,3", table.concat(values, ","), "generic for continue")

values = {}
index = 0
repeat
  index = index + 1
  if index == 2 then continue end
  values[#values + 1] = index
until index >= 3
check("1,3", table.concat(values, ","), "repeat continue")

local closures = {}
for i = 1, 4 do
  local captured = i * 10
  closures[i] = function() return captured end
  if i % 2 == 0 then continue end
  captured = captured + 1
end
check("11,20,31,40", table.concat({ closures[1](), closures[2](), closures[3](), closures[4]() }, ","),
  "continue closes upvalues")

-- continue remains usable as an identifier and label
local continue = 3
check(3, continue, "continue identifier")
local total = 0
for i = 1, 3 do
  if i == 2 then goto continue end
  total = total + i
  ::continue::
end
check(4, total, "continue label")

-- safe navigation short-circuits nil lookups, calls and arguments
local object = {
  nested = { value = 42 },
  items = { "a", "b" },
  get = function(self, value) return self.nested.value + value end,
}
local nilValue = nil

check(nil, nilValue?.nested.value, "nil chain")
check(42, object?.nested.value, "field chain")
check(42, object?.["nested"]?.["value"], "index chain")
check("b", object?.items?.[2], "array index")
local letters = "ABC"
check("abc", letters?.:lower(), "safe method call")
check(nil, nilValue?.:lower(), "nil safe method call")
check(nil, nilValue?.missing?.value, "nil optional chain")
check(47, object?.:get(5), "method call")
check(false, pcall(function() return object?.missing.value end), "non-optional suffix still errors")

local sideEffects = 0
local function base()
  sideEffects = sideEffects + 1
  return object
end
check(42, base()?.nested.value, "base evaluated once")
check(1, sideEffects, "side effect count")

local keyCalls = 0
local function key()
  keyCalls = keyCalls + 1
  return "value"
end
local boxed = { value = 1 }
check(nil, nilValue?.[key()], "index expression skipped")
check(0, keyCalls, "index expression calls")
check(1, boxed?.[key()], "index expression evaluated")
check(1, keyCalls, "index expression call count")

check(true, pcall(function() local bool = false; return bool?.value end) == false, "false is not nil")

-- arrow functions
local identity = |value| -> value
check(5, identity(5), "single parameter")
local add = |left, right| -> left + right
check(9, add(4, 5), "multiple parameters")
local zero = || -> 42
check(42, zero(), "zero parameters")
local vararg = |...| -> select("#", ...)
check(3, vararg(1, nil, 3), "vararg parameters")
local callback = |prefix| -> function(value) return prefix .. value end
check("x1", callback("x")(1), "returned closure")
local multi = |value| -> (function() return value, value + 1 end)()
local firstResult, secondResult = multi(2)
check(2, firstResult, "multiple returns first")
check(3, secondResult, "multiple returns second")
local instance = {
  base = 10,
  add = |self, value| -> self.base + value,
}
check(15, instance:add(5), "method call")

print("LuaJIT syntax compatibility passed")
