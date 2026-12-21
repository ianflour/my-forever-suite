-- Checks of Module:Hook: a hook asked for again from the same line (a new inline function each
-- refresh) must not wrap the game's function once more; different lines and named functions stay apart.
-- Usage: luajit test_hookonce.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
-- WoW's debugstack(start): start 2 is the function that calls it.
debugstack = function(start, count)
  local lines = {}
  for level = start, start + (count or 12) - 1 do
    local info = debug.getinfo(level, "Sl")
    if not info then break end
    local src = info.short_src:gsub("\\", "/"):gsub("^%./", "")
    lines[#lines + 1] = src .. ":" .. info.currentline .. ": in function"
  end
  return table.concat(lines, "\n")
end
securecallfunction = function(fn, ...) return fn(...) end
local layers = 0
hooksecurefunc = function(t, k, hook)
  local orig = t[k]
  layers = layers + 1
  t[k] = function(...) local r = orig(...) hook(...) return r end
end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
local fails, checks = 0, 0
local function check(what, cond)
  checks = checks + 1
  io.write((cond and "ok   " or "FAIL ") .. what .. "\n")
  if not cond then fails = fails + 1 end
end
local module = ns.NewModule and ns.NewModule("HookOnceTest") or setmetatable({ name = "HookOnceTest" }, { __index = ns.Module })
module.enabled = true
local form = { Init = function() end }
local calls, last = 0, nil
local function refresh(tag)
  module:Hook(form, "Init", function() calls = calls + 1 last = tag end)
end
for i = 1, 50 do refresh(i) end
check("50 refreshes from one line hook the form once", layers == 1)
form.Init()
check("the hook runs once per call", calls == 1)
check("the newest function is the one called", last == 50)
local named = 0
local function a() named = named + 1 end
local function b() named = named + 10 end
local function hookA() module:Hook(form, "Init", a) end
hookA()
module:Hook(form, "Init", b)
check("two lines hook it twice more", layers == 3)
hookA()
check("the same line again adds nothing", layers == 3)
named = 0
form.Init()
check("both named hooks run", named == 11)
module.enabled = false
calls = 0
form.Init()
check("nothing runs while the module is off", calls == 0)
print(checks .. " checks, " .. fails .. " failing")
os.exit(fails == 0 and 0 or 1)
