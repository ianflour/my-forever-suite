-- Checks of Proc Windows' Execute window: only under 20% target health, and never when the health is secret.
-- Usage: luajit test_procwindows.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
local secret = {}
issecretvalue = function(v) return v == secret end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
local T = { exists = true, dead = false, hp = 100, max = 100 }
UnitExists = function() return T.exists end
UnitIsDead = function() return T.dead end
UnitHealth = function() return T.hp end
UnitHealthMax = function() return T.max end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_ProcWindows"), "ProcWindows loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local I = ns.modules.ProcWindows.internal
check(not I.TargetLow(), "full health: no Execute")
T.hp = 19
check(I.TargetLow(), "19%: Execute")
T.hp = 20
check(not I.TargetLow(), "20%: not yet")
T.hp = secret
check(not I.TargetLow(), "secret health: no icon")
T.hp, T.max = 5, 0
check(not I.TargetLow(), "no max health: no icon")
T.max, T.dead = 100, true
check(not I.TargetLow(), "dead target: no icon")
T.dead, T.exists = false, false
check(not I.TargetLow(), "no target: no icon")
print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
