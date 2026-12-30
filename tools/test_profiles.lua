-- Checks that a character logging in for the first time gets a profile of its own with every
-- module off (Lib/Profiles.lua), unless New Characters Use names a profile.
-- Usage: luajit test_profiles.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
StatusTrackingBarManager = { barContainers = {} }
local player = { name = "Tester", realm = "Deutschebank", guid = "Player-93-0001" }
UnitName = function() return player.name end
GetRealmName = function() return player.realm end
UnitGUID = function() return player.guid end
UnitClass = function() return "Warrior", "WARRIOR" end
UnitLevel = function() return 10 end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, {}
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
local P = ns.Profiles
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local function login(db, char, fresh)
  ns.db, ns.charDB = db, char
  ns.Store.profile = nil
  P.Login(fresh)
  return char.profile
end

-- A brand-new character with nothing chosen: its own profile, every module off.
local db = { characters = {} }
local id = login(db, {}, true)
check(id ~= nil and P.Exists(id), "a new character gets a profile of its own")
check(P.Name(id) == "Tester - Deutschebank", "named after the character: " .. tostring(P.Name(id)))
local all, off = 0, 0
for name in pairs(ns.modules) do
  all = all + 1
  if not ns.Packs.Wanted(name) then off = off + 1 end
end
check(all > 100 and off == all, ("every module off (%d of %d)"):format(off, all))
check(P.NewCharacters() == P.OWN, "New Characters Use shows Own Profile by default")

-- A second character of the same name on another realm, and one with the same name again.
player.guid, player.realm = "Player-94-0002", "Other"
local second = login(db, {}, true)
check(second ~= id and P.Name(second) == "Tester - Other", "each new character gets a different profile")
player.guid, player.realm = "Player-95-0003", "Deutschebank"
local third = login(db, {}, true)
check(P.Name(third) == "Tester - Deutschebank 2", "names don't clash: " .. tostring(P.Name(third)))

-- Logging in again keeps the character's profile; it isn't made again.
local count = #P.List()
local again = login(db, { profile = third }, false)
check(again == third and #P.List() == count, "a known character keeps its profile")

-- New Characters Use set to Default, or to a profile.
P.SetNewCharacters(P.DEFAULT)
check(db.newCharacters == "default" and P.NewCharacters() == P.DEFAULT, "Default can be chosen and is kept")
player.guid = "Player-96-0004"
check(login(db, {}, true) == nil and #P.List() == count, "with Default chosen, a new character shares Default")
check(db.newCharacters == "default", "login doesn't forget Default was chosen")
P.SetNewCharacters(id)
player.guid = "Player-97-0005"
check(login(db, {}, true) == id, "with a profile chosen, a new character uses it")
P.SetNewCharacters(P.OWN)
check(db.newCharacters == nil and P.NewCharacters() == P.OWN, "Own Profile can be chosen again")

-- A chosen profile that was deleted falls back to Own Profile.
db.newCharacters = "p999"
player.guid = "Player-98-0006"
local own = login(db, {}, true)
check(own ~= nil and own ~= id and db.newCharacters == nil, "a missing chosen profile falls back to Own Profile")


-- Positions and listed keys survive a login: settings without a default used to be wiped
-- (layout positions of Rotation, Group Buffs, Farm..., Action Bar Saver's backup).
do
  local sdb, schar = { characters = {} }, {}
  login(sdb, schar, true)
  local defaults = { enabled = false, size = 10 }
  local m = ns.Store.Load(sdb, schar, "Mover", defaults, nil, nil, nil, { backup = true })
  m.x, m.y, m.scale, m.backup, m.stale = 120, -40, 90, { 1, 2 }, "old"
  m = ns.Store.Load(sdb, schar, "Mover", defaults, nil, nil, nil, { backup = true })
  check(m.x == 120 and m.y == -40 and m.scale == 90, "layout position and scale kept after login")
  check(type(m.backup) == "table" and m.backup[2] == 2, "a listed key is kept after login")
  check(m.stale == nil, "an unknown old key is still cleaned up")
end

print(("%d checks, %d failed"):format(checks, fails))
print(fails == 0 and "ALL PASSED" or "FAILURES")
os.exit(fails == 0 and 0 or 1)
