-- Checks of Nameplate Threat: the percent and color for an enemy you're on the threat list of,
-- nothing for friends or units without threat, and a secret percent still shown.
-- Usage: luajit test_nameplatethreat.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
local secrets = {}
issecretvalue = function(v) return secrets[v] == true end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local threat = {}
UnitCanAttack = function(_, unit) return unit ~= "nameplate9" end
UnitDetailedThreatSituation = function(_, unit)
  local t = threat[unit]
  if t then return t[1], t[2], t[3], t[3], 1000 end
end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_NameplateThreat"), "module loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.NameplateThreat
M.db = M.db or {}
local I = M.internal
threat.nameplate1 = { false, 1, 87.6 }
threat.nameplate2 = { true, 3, 100 }
threat.nameplate3 = { false, nil, nil }
threat.nameplate9 = { false, 0, 50 }
local p, c = I.Threat("nameplate1")
check(p == 88 and c[1] == 1 and c[3] == 0.1, "about to pull: 88% in yellow")
p, c = I.Threat("nameplate2")
check(p == 100 and c[2] == 0.15, "tanking: 100% in red")
check(I.Threat("nameplate3") == nil, "not on its threat list: nothing")
check(I.Threat("nameplate9") == nil, "a friend: nothing")
check(I.Threat("nameplate5") == nil, "no threat data: nothing")
local hidden = { "secret" }
secrets[hidden] = true
threat.nameplate4 = { false, hidden, hidden }
p, c = I.Threat("nameplate4")
check(p == hidden and c[1] == 0.9, "secret percent kept for display, neutral color")
threat.nameplate6 = { false, 0, 196 }
check(I.Threat("nameplate6") == 100, "over 100: capped at 100")
M.db.minimum = 90
check(I.Threat("nameplate1") == nil and I.Threat("nameplate2") == 100, "hide below 90%")
check(I.Threat("nameplate4") == hidden, "secret percent still shown with a minimum")
M.db.minimum = 0
IsInGroup = function() return false end
IsInInstance = function() return false end
M.db.show = "group"
check(I.Threat("nameplate2") == nil, "only in a group: hidden when solo")
M.db.show = "instance"
check(I.Threat("nameplate2") == nil, "only in instances: hidden outside")
IsInInstance = function() return true, "party" end
check(I.Threat("nameplate2") == 100, "only in instances: shown inside")
M.db.show = "always"
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
