-- Checks of Nameplate Combo Points for druids: sockets only in Cat Form or while points remain.
-- Usage: luajit test_nameplatecombopoints.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
local secret = {}
issecretvalue = function(v) return v == secret end
securecallfunction = function(fn, ...) return fn(...) end
local form = 0
GetShapeshiftFormID = function() return form end
UnitClass = function() return "Druid", "DRUID", 11 end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_NameplateComboPoints"), "loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.NameplateComboPoints
rawset(M, "db", { preview = false })
local I = M.internal
check(I.DruidHides(0), "caster form, no points: hidden")
check(not I.DruidHides(2), "caster form, points left: shown")
check(I.DruidHides(secret), "caster form, secret count: hidden")
form = 1
check(not I.DruidHides(0), "Cat Form: shown")
check(not I.DruidHides(secret), "Cat Form, secret count: shown")
form = 0
M.db.preview = true
check(not I.DruidHides(0), "preview always shows")
M.db.preview = false
I.SetDruid(false)
check(not I.DruidHides(0), "rogues always see them")
print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
