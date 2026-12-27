-- Checks of Threat Meter (order and shares), Danger Alerts (what counts as danger), Trinket
-- Menu (combat queue and rotation) and Group Finder Zones (zone lookup).
-- Usage: luajit test_combatmodules.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local now = 100
GetTime = function() return now end
combat = false
InCombatLockdown = function() return combat end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
for _, pack in ipairs({ "ThreatMeter", "DangerAlerts", "TrinketMenu", "GroupFinderZone" }) do
  assert(H.loadAddon(addons, "MyForeverSuite_" .. pack), pack .. " loads")
end
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local function fresh(m)
  local db = {}
  for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
  rawset(m, "db", db)
  return db
end

-- Threat Meter
local T = ns.modules.ThreatMeter
fresh(T)
local threat = { player = { false, 400000 }, party1 = { true, 500000 }, party2 = { false, 100000 }, pet = { false, 0 } }
UnitExists = function(u) return threat[u] ~= nil or u == "target" end
UnitGUID = function(u) return "G-" .. u end
UnitClass = function() return "Warrior", "WARRIOR" end
UnitName = function(u) return u end
UnitDetailedThreatSituation = function(u) local t = threat[u]; if t then return t[1], 3, 0, 0, t[2] end end
IsInRaid = function() return false end
GetNumSubgroupMembers = function() return 2 end
local units = T.Units(true)
check(#units == 6 and units[1] == "player" and units[2] == "pet" and units[3] == "party1", "units with pets")
local list = T.List("target", units)
check(#list == 3, "units without threat are left out: " .. #list)
check(list[1].unit == "party1" and list[1].tanking and list[1].percent == 100, "tank first at 100%")
check(list[2].unit == "player" and list[2].percent == 80, "my share of the tank's: " .. tostring(list[2].percent))
check(T.Short(1234500) == "12.3k" and T.Short(5000) == "50", "threat in hundredths")
-- Secret threat values: no rows, and the list says threat is hidden.
local SECRET = setmetatable({}, { __tostring = function() return "secret" end })
local realSecret = ns.IsReadable
ns.IsReadable = function(v) return v ~= SECRET end
local saved = threat
threat = { player = { false, SECRET }, party1 = { true, SECRET } }
local hiddenList, hidden = T.List("target", units)
check(#hiddenList == 0 and hidden == true, "secret threat: empty list flagged hidden")
threat = saved
local _, notHidden = T.List("target", units)
check(notHidden == false, "readable threat: not flagged hidden")
UnitGUID = function() return nil end
check(#T.List("target", units) == 0, "units without a readable GUID are left out")
UnitGUID = function(u) return "G-" .. u end
ns.IsReadable = realSecret
local form, role, specRole = 0, "NONE", nil
GetShapeshiftFormID = function() return form end
IsInGroup = function() return true end
UnitGroupRolesAssigned = function() return role end
GetSpecialization = function() return specRole and 1 or nil end
C_SpecializationInfo = { GetSpecialization = function() return specRole and 1 or nil end }
GetSpecializationRole = function() return specRole end
C_UnitAuras = { GetPlayerAuraBySpellID = function() return nil end }
check(T.IsTank() == false, "damage dealer: not a tank")
form = 18
check(T.IsTank() == true, "Defensive Stance: tank")
form = 0; role = "TANK"
check(T.IsTank() == true, "group role tank")
role = "DAMAGER"; specRole = "TANK"
check(T.IsTank() == true, "tank spec")
specRole = "HEALER"
check(T.IsTank() == false, "healer spec")
UnitClass = function() return "Paladin", "PALADIN" end
C_UnitAuras = { GetPlayerAuraBySpellID = function(id) return id == 25780 and {} or nil end }
check(T.IsTank() == true, "Righteous Fury: tank")

-- Danger Alerts
local D = ns.modules.DangerAlerts
local ddb = fresh(D)
C_UnitAuras = { GetPlayerAuraBySpellID = function(id) if id == 99 then return {} end end }
UnitHealthMax = function() return 1000 end
local ME, MOB, BUDDY = "P-me", "C-mob", "P-buddy"
local function line(event, source, flags, ...) return 0, event, false, source, "x", flags, 0, ME, "me", 0, 0, ... end
check(D.Classify(ME, 1, line("ENVIRONMENTAL_DAMAGE", nil, 0, "Fire", 50)) == "environment", "fire underfoot")
check(D.Classify(ME, 1, line("ENVIRONMENTAL_DAMAGE", nil, 0, "Falling", 50)) == nil, "falling isn't")
check(D.Classify(ME, 1, line("SPELL_PERIODIC_DAMAGE", MOB, 0x848, 555, "Fire Patch", 4, 30)) == nil, "one tick: not yet")
check(D.Classify(ME, 2, line("SPELL_PERIODIC_DAMAGE", MOB, 0x848, 555, "Fire Patch", 4, 30)) == "ground", "second tick: ground effect")
check(D.Classify(ME, 2, line("SPELL_PERIODIC_DAMAGE", MOB, 0x848, 99, "Dot", 4, 30)) == nil, "a debuff on you isn't ground")
check(D.Classify(ME, 2, line("SPELL_DAMAGE", BUDDY, 0x514, 777, "Fireball", 4, 30)) == "friendly", "friendly fire")
check(D.Classify(ME, 2, line("SPELL_DAMAGE", MOB, 0x848, 777, "Fireball", 4, 30)) == nil, "a normal hit isn't")
ddb.ignored[555] = true
check(D.Classify(ME, 3, line("SPELL_PERIODIC_DAMAGE", MOB, 0x848, 555, "Fire Patch", 4, 30)) == nil, "ignored spell")
ddb.minimum = 10
check(D.Classify(ME, 3, line("ENVIRONMENTAL_DAMAGE", nil, 0, "Lava", 50)) == nil, "small hit below the minimum")
check(D.Classify(ME, 3, line("ENVIRONMENTAL_DAMAGE", nil, 0, "Lava", 150)) == "environment", "big hit counts")
local played = 0
ns.Sounds.PlayOption = function() played = played + 1 end
ddb.flash = false
check(D.Alert("ground", 555, 10) and not D.Alert("ground", 555, 10.5) and D.Alert("ground", 555, 12), "alerts spaced out")
check(played == 2, "two sounds")
-- the combat log is off limits while the client restricts it
local restricted, cleu = true, nil
C_CombatLog = { IsCombatLogRestricted = function() return restricted end }
rawset(D, "On", function(_, event) if event == "COMBAT_LOG_EVENT_UNFILTERED" then cleu = true end end)
rawset(D, "Off", function(_, event) if event == "COMBAT_LOG_EVENT_UNFILTERED" then cleu = false end end)
D:OnEnable()
check(cleu == nil, "restricted: combat log not registered")
restricted = false
D.SyncCombatLog()
check(cleu == true, "restriction lifted: registered")
restricted = true
D.SyncCombatLog()
check(cleu == false, "restricted again: unregistered")
check(ns.CombatLogRestricted() == true, "core sees the restriction")
rawset(D, "On", nil); rawset(D, "Off", nil); C_CombatLog = nil

-- Trinket Menu
local M = ns.modules.TrinketMenu
local mdb = fresh(M)
-- A cursor model: picking up from a bag slot or a worn slot, and dropping swaps the two.
local worn, bagItems, cursor = { [13] = 1, [14] = 2 }, { 3, 4 }, nil
local function place(from, id)
if from[1] == "bag" then bagItems[from[2]] = id else worn[from[2]] = id end
end
local function click(kind, key)
local here = kind == "bag" and bagItems[key] or worn[key]
if not cursor then
cursor = here and { item = here, from = { kind, key } } or nil
else
place({ kind, key }, cursor.item)
if cursor.from[1] ~= kind or cursor.from[2] ~= key then place(cursor.from, here) end
cursor = nil
end
end
PickupInventoryItem = function(slot) click("worn", slot) end
CursorHasItem = function() return cursor ~= nil end
combat = true
UnitIsDeadOrGhost = function() return false end
UnitCastingInfo = function() return nil end
UnitChannelInfo = function() return nil end
GetInventoryItemID = function(_, slot) return worn[slot] end
EquipItemByName = false
C_Item = { GetItemSpell = function(id) if id == 3 or id == 5 then return "Use" end end,
  GetItemInfoInstant = function(id) return id, nil, nil, "INVTYPE_TRINKET", 1 end }
C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end,
  GetContainerItemInfo = function(_, slot) return bagItems[slot] and { itemID = bagItems[slot] } end,
  PickupContainerItem = function(_, slot) click("bag", slot) end,
  GetItemCooldown = function() return 0, 0, 1 end }
check(M.equip(3, 13) == false and M.queued[13] == 3, "in combat: queued")
combat = false
M.flush()
check(worn[13] == 3 and bagItems[1] == 1 and cursor == nil and M.queued[13] == nil, "after combat: put on from the bags, old one into its bag slot")
check(M.equip(2, 13) == true and worn[13] == 2 and worn[14] == 3 and cursor == nil, "worn in the other slot: the two swap")
cursor = { item = 9, from = { "bag", 2 } }
check(M.equip(4, 14) == true and worn[14] == 3, "an item already on the cursor is left alone")
cursor = nil
worn = { [13] = 1, [14] = 2 }; bagItems = { 4, 5 }
-- Rotation: slot 13 has an on-use trinket on a long cooldown; bag has a ready one.
worn[13] = 3
GetInventoryItemCooldown = function(_, slot) if slot == 13 then return now - 10, 120, 1 end return 0, 0, 1 end
check(M.Rotation(13) == 5, "rotation picks the ready on-use trinket")
check(M.Rotation(14) == nil, "a passive trinket is never rotated")
check(#M.BagTrinkets() == 2, "bag trinkets")

-- Group Finder Zones
local G = ns.modules.GroupFinderZone
C_LFGList = { GetSearchResultLeaderInfo = function(id) return id == 1 and { areaName = "Duskwood" } or { areaName = "" } end }
check(G.Zone(1) == "Duskwood" and G.Zone(2) == nil and G.Zone(nil) == nil, "leader's zone")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
