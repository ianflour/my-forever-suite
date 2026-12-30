-- Checks of the hunter and priest modules: Auto Shot phases, Feed Pet's food choice and learning,
-- Group Buffs' list of who's missing what.
-- Usage: luajit test_classmodules.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
C_Secrets = { ShouldAurasBeSecret = function() return false end }
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local now = 1000
time = function() return now end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return H.loaded[name] or false end
C_AddOns.LoadAddOn = function(name) if H.loaded[name] then return true end return H.loadAddon(addons, name) and true or false end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
for _, p in ipairs({ "AutoShotTimer", "FeedPetButton", "GroupBuffs" }) do
  assert(H.loadAddon(addons, "MyForeverSuite_" .. p), p)
end
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local function setup(name)
  local M = ns.modules[name]
  local db = {}
  for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
  rawset(M, "db", db)
  rawset(M, "enabled", true)
  return M, db, M.internal
end

-- Auto Shot.
local _, _, A = setup("AutoShotTimer")
UnitRangedDamage = function() return 3.0 end
local speedNow = 0
GetUnitSpeed = function() return speedNow end
A.OnStart()
A.Shot(10)
local phase, progress, left = A.Phase(11)
check(phase == "reload" and math.abs(left - 2) < 1e-9, "reloading after a shot")
phase = A.Phase(12.6)
check(phase == "aim", "aiming after the reload")
speedNow = 7
phase = A.Phase(12.7)
check(phase == "wait", "moving during the aim: waits")
speedNow = 0
phase, progress, left = A.Phase(12.8)
check(phase == "aim" and math.abs(left - 0.5) < 1e-9, "aim starts over when you stop")
A.OnStop()
check(A.Phase(20) == "idle", "idle when stopped")

-- Feed Pet.
local _, fdb, F = setup("FeedPetButton")
UnitCreatureFamily = function() return "Wolf" end
UnitLevel = function(u) return u == "pet" and 30 or 30 end
local foods = {
  { id = 1, level = 5 }, { id = 2, level = 25 }, { id = 3, level = 35 }, { id = 4, level = 45 },
}
check(F.Pick(foods, "Wolf", 30).id == 2, "lowest food close to the pet's level")
fdb.learned.Wolf = { [2] = "diet" }
check(F.Pick(foods, "Wolf", 30).id == 3, "refused food skipped")
check(F.Pick(foods, "Cat", 30).id == 2, "learning is per kind of pet")
fdb.learned.Wolf[3] = 30
check(F.Pick(foods, "Wolf", 30).id == 4, "too-low food skipped at that level")
check(F.Pick({ { id = 1, level = 5 } }, "Wolf", 30).id == 1, "only low food: still offered")
SPELL_FAILED_WRONG_PET_FOOD = "That food doesn't suit your pet."
UnitExists = function() return true end
UnitIsDead = function() return false end

-- Group Buffs.
local _, gdb, G = setup("GroupBuffs")
UnitClass = function(u) return "Priest", "PRIEST" end
IsPlayerSpell = function(id) return id == 1243 or id == 976 end
C_Spell = C_Spell or {}
local names = { [1243] = "Power Word: Fortitude", [21562] = "Prayer of Fortitude", [976] = "Shadow Protection", [27683] = "Prayer of Shadow Protection" }
C_Spell.GetSpellName = function(id) return names[id] end
IsInGroup = function() return true end
IsInRaid = function() return false end
GetNumSubgroupMembers = function() return 1 end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function() return false end
local auras = { player = { ["Power Word: Fortitude"] = 0, ["Shadow Protection"] = 0 }, party1 = { ["Prayer of Fortitude"] = 50 } }
C_UnitAuras = { GetAuraDataBySpellName = function(unit, name)
  local ends = auras[unit] and auras[unit][name]
  return ends and { expirationTime = ends } or nil
end }
local mine = G.Mine()
check(#mine == 2 and mine[1].group == nil, "known buffs only, group spell unknown")
gdb.refresh = 0
local wanted = G.Wanted(0)
check(#wanted == 1 and wanted[1].unit == "party1" and wanted[1].buff.name == "Shadow Protection", "party member missing Shadow Protection")
gdb.refresh = 1
wanted = G.Wanted(0)
check(#wanted == 2, "group version running out (50 s) listed too")
IsInGroup = function() return false end
check(#G.Wanted(0) == 0, "alone: nothing unless asked")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))

os.exit(fails == 0 and 0 or 1)
