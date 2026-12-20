-- Checks of Gear Score: the formula, the hunter and two-hander rules, an inspect from queue to
-- remembered score, the tooltip line, Group Finder names and forgetting old scores.
-- Usage: luajit test_gearscore.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
combat = false
time = os.time
InCombatLockdown = function() return combat end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
-- The module keeps these as locals from load time: they call through T, which the checks change.
local T = {}
for _, name in ipairs({ "UnitGUID", "UnitName", "UnitClass", "UnitLevel", "UnitExists", "UnitIsPlayer",
  "GetInventoryItemLink", "GetInventoryItemTexture" }) do
  _G[name] = function(...) return T[name](...) end
end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_GearScore"), "GearScore loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.GearScore
local I = M.internal
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)

-- The formula.
check(I.ItemScore(4, 66, "INVTYPE_CHEST") == 62, "epic 66 chest is 62")
check(I.ItemScore(3, 60, "INVTYPE_LEGS") == 61, "rare 60 legs is 61")
check(I.ItemScore(2, 20, "INVTYPE_TRINKET") == 6, "green 20 trinket is 6")
check(I.ItemScore(5, 80, "INVTYPE_2HWEAPON") == 217, "legendary 80 two-hander is 217")
check(I.ItemScore(0, 10, "INVTYPE_CHEST") == 0, "grey items count for almost nothing")
check(I.ItemScore(4, 66, "INVTYPE_BODY") == 0, "shirts don't count")
check(I.ItemScore(4, 10, "INVTYPE_CHEST") == 0, "never below zero")

-- Items: "item:<id>" -> quality, level, kind.
local ITEMS = {
  ["item:1"] = { 4, 66, "INVTYPE_CHEST" },
  ["item:2"] = { 4, 66, "INVTYPE_2HWEAPON" },
  ["item:3"] = { 3, 60, "INVTYPE_RANGED" },
  ["item:4"] = { 3, 60, "INVTYPE_WEAPON" },
}
C_Item = {
  GetItemInfo = function(link)
    local d = ITEMS[link]
    if d then return "Item", link, d[1], d[2], 0, "", "", 1, d[3] end
  end,
}
GetDetailedItemLevelInfo = false
local gs, ilvl, q = I.Score({ [5] = "item:1", [16] = "item:2" }, "WARRIOR")
check(gs == 62 + 124, "score adds the items")
check(ilvl == math.floor((66 * 3) / 17 * 10 + 0.5) / 10, "a lone two-hander counts for both hands in the average")
check(q == 4, "average quality")
local hgs = I.Score({ [16] = "item:4", [18] = "item:3" }, "HUNTER")
local melee, ranged = I.ItemScore(3, 60, "INVTYPE_WEAPON"), I.ItemScore(3, 60, "INVTYPE_RANGED")
check(hgs == math.floor(melee * 0.3164) + math.floor(ranged * 5.3224), "hunters: ranged weighs more than melee")
check(I.Score({ [5] = "item:99" }, "MAGE") == nil, "an item the game hasn't loaded yet: no score")

-- An inspect, from the queue to the remembered score.
local worn = { [5] = "item:1", [16] = "item:2" }
local units = { mouseover = "G-Bob" }
T.UnitGUID = function(u) return units[u] end
T.UnitName = function(u) if units[u] then return "Bob" end end
T.UnitClass = function() return "Warrior", "WARRIOR" end
T.UnitLevel = function() return 60 end
T.UnitExists = function(u) return units[u] ~= nil end
T.UnitIsPlayer = function(u) return units[u] ~= nil end
UnitIsUnit = function(a, b) return a == b end
UnitIsConnected = function() return true end
CanInspect = function() return true end
CheckInteractDistance = function() return true end
IsInRaid = function() return false end
GetNumGroupMembers = function() return 0 end
InspectFrame = false
T.GetInventoryItemLink = function(u, slot) return u == "mouseover" and worn[slot] or nil end
T.GetInventoryItemTexture = function(u, slot) return u == "mouseover" and worn[slot] and 1 or nil end
local inspected, cleared = {}, 0
NotifyInspect = function(u) inspected[#inspected + 1] = u end
ClearInspectPlayer = function() cleared = cleared + 1 end
combat = true
I.Queue("G-Bob")
I.Pump()
check(#inspected == 0, "no inspect in combat")
combat = false
I.Pump()
check(inspected[1] == "mouseover", "inspects the player")
I.OnInspectReady("G-Bob")
local bob = M.Lookup("Bob")
check(bob and bob.gs == 186 and bob.class == "WARRIOR" and bob.level == 60, "remembers the score")
check(cleared == 1, "lets the inspect go")
I.Queue("G-Gone")
I.Pump()
check(#inspected == 1, "a player who isn't around leaves the queue without an inspect")

-- Text.
check(I.Line(bob):find("186", 1, true) and I.Line(bob):find("11.6", 1, true), "tooltip line has score and item level")

-- Group Finder.
C_LFGList = {
  GetSearchResultInfo = function(id) return id == 1 and { numMembers = 1 } or { numMembers = 4, leaderName = "Lead" } end,
  GetSearchResultPlayerInfo = function() return { name = "Bob" } end,
}
check(I.ListingName(1) == "Bob" and I.ListingName(2) == "Lead", "listing names: the player, or the leader")

-- The group list, best first.
db.players.Amy = { gs = 900, ilvl = 70, at = time() }
units = { player = "G-Me", party1 = "G-Amy", party2 = "G-Bob" }
local names = { player = "Me", party1 = "Amy", party2 = "Bob" }
T.UnitName = function(u) return names[u] end
GetNumGroupMembers = function() return 2 end
T.GetInventoryItemLink = function(u, slot) return u == "player" and worn[slot] or nil end
T.GetInventoryItemTexture = function(u, slot) return u == "player" and worn[slot] and 1 or nil end
local list = I.members()
check(#list == 3 and list[1].name == "Amy" and list[2].entry and list[3].entry, "group list, best score first")

-- Forgetting.
db.players.Old = { gs = 1, at = time() - 61 * 86400 }
I.prune()
check(db.players.Old == nil and db.players.Amy, "scores older than 60 days are forgotten")

print(checks .. " checks, " .. fails .. " failing")
os.exit(fails == 0 and 0 or 1)
