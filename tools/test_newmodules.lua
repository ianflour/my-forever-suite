-- Checks of the modules added together: Item Uses, Attunements, Action Bar Glow, Group Finder
-- Filters, Fishing Log, Alt Items, Twink Helper and Stance Keybinds (their logic, on stubs).
-- Usage: luajit test_newmodules.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local done, bag = {}, {}
C_QuestLog = { IsQuestFlaggedCompleted = function(q) return done[q] or false end }
C_Item = { GetItemCount = function(id) return bag[id] or 0 end, GetItemNameByID = function(id) return "Item " .. id end,
  GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, id == 2589 and 7 or 4 end,
  RequestLoadItemDataByID = function() end }
C_Spell = { GetSpellName = function(id) return "Spell " .. id end }
UnitFactionGroup = function() return "Alliance" end
UnitClass = function() return "Warrior", "WARRIOR" end
local level = 19
UnitLevel = function() return level end
UnitFullName = function() return "Me", "Tester" end
GetRealmName = function() return "Tester" end
time = function() return 1000 end
InCombatLockdown = function() return false end
LOCALIZED_CLASS_NAMES_MALE = { DRUID = "Druid", MAGE = "Mage" }
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local function load(name)
  check(H.loadAddon(addons, "MyForeverSuite_" .. name), name .. " loads")
  local m = ns.modules[name]
  local db = {}
  for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
  rawset(m, "db", db)
  rawset(m, "Print", function() end)
  return m, m.internal
end

-- Item Uses.
local _, IU = load("ItemUses")
local linen = IU.Recipes(2589, false)
local skills = {}
for _, g in ipairs(linen) do skills[g.name] = #g.list end
check(skills.Tailoring and skills.Engineering and skills["First Aid"], "Linen Cloth: tailoring, engineering, first aid")
check(linen[1] and #linen[1].list >= #linen[#linen].list, "most recipes first")
ns.Professions.Rank = function(line) if line == 197 then return 150 end end
local mine = IU.Recipes(2589, true)
check(#mine == 1 and mine[1].name == "Tailoring", "only your professions: " .. #mine)
check(IU.spells[17034] and IU.ClassNames(IU.spells[17034][1]) == "Druid", "Maple Seed: a druid spell")
check(IU.crates[2447] and IU.writs[3391], "crate fills and writs")

-- Attunements.
local _, AT = load("Attunements")
local progress = AT.Progress("A")
local byKey = {}
for _, p in ipairs(progress) do byKey[p.key] = p end
check(byKey.onyA and not byKey.onyH, "only your side's Onyxia chain")
check(byKey.onyA.got == 0 and byKey.onyA.next[1] == 4182, "starts at Dragonkin Menace")
done[4182], done[4183] = true, true
check(AT.Progress("A")[2].got == 2, "two steps done")
done[9123] = true
for _, p in ipairs(AT.Progress("A")) do
  if p.key == "naxx" then check(p.complete, "Naxxramas: any of the three versions") end
end
bag[12344] = 1
for _, p in ipairs(AT.Progress("A")) do
  if p.key == "ubrs" then check(p.complete, "the Seal of Ascension counts as attuned") end
end
AT.Save()
check(ns.modules.Attunements.db.chars["Me-Tester"], "saved for this character")
local lines = table.concat(AT.Lines(), "\n")
check(lines:find("Onyxia's Lair", 1, true) and lines:find("Barrow Deeps", 1, true), "window lines")

-- Action Bar Glow.
local _, AB = load("ActionBarGlow")
check(AB.IsWeaponItem("Instant Poison II") and AB.IsWeaponItem("Dense Sharpening Stone")
  and not AB.IsWeaponItem("Linen Cloth"), "weapon buff items by name")

-- Group Finder Filters.
local gff, GF = load("GroupFinderFilters")
local s5, s40 = GF.Slots(5), GF.Slots(40)
check(s5.TANK == 1 and s5.DAMAGER == 3 and s40.TANK == 4 and s40.HEALER == 8, "role slots by size")
local results = {
  [1] = { info = { numMembers = 1 }, player = { lfgRoles = { tank = true }, classFilename = "WARRIOR" } },
  [2] = { info = { numMembers = 1 }, player = { lfgRoles = { dps = true }, classFilename = "MAGE" } },
  [3] = { info = { numMembers = 3, activityIDs = { 9 } }, counts = { TANK = 1, HEALER = 0, DAMAGER = 2 } },
  [4] = { info = { numMembers = 5, activityIDs = { 9 } }, counts = { TANK = 1, HEALER = 1, DAMAGER = 3 } },
}
C_LFGList = {
  GetSearchResultInfo = function(id) return results[id].info end,
  GetSearchResultPlayerInfo = function(id) return results[id].player end,
  GetSearchResultMemberCounts = function(id) return results[id].counts end,
  GetActivityInfoTable = function() return { maxNumPlayers = 5 } end,
}
check(GF.Matches(1) and GF.Matches(2) and GF.Matches(3) and GF.Matches(4), "no filter: everything")
gff.db.offer.TANK = true
check(GF.Matches(1) and not GF.Matches(2) and GF.Matches(3), "players offering tank; groups untouched")
gff.db.offer.TANK = nil
gff.db.classes.MAGE = true
check(not GF.Matches(1) and GF.Matches(2), "players of a class")
gff.db.classes.MAGE = nil
gff.db.need.HEALER = true
check(GF.Matches(3) and not GF.Matches(4), "groups needing a healer")
results[4].counts = nil
check(GF.Matches(4), "a listing whose roles can't be read is never hidden")

-- Fishing Log.
local fl, FL = load("FishingLog")
check(FL.ObjectID("GameObject-0-4170-0-12345-180655-0000123456") == 180655, "pool object from its GUID")
check(FL.ObjectID("Creature-0-1-0-1-2-3") == nil, "not a game object")
FL.Record("Stranglethorn Vale", "Oily Blackmouth School", { [6358] = 1 })
FL.Record("Stranglethorn Vale", "Oily Blackmouth School", { [6358] = 1 })
FL.Record("Stranglethorn Vale", "-", { [6358] = 1 })
FL.Record("Stranglethorn Vale", "-", { [6303] = 1 })
local spots = FL.Spots(6358)
check(#spots == 2 and spots[1].pool == "Oily Blackmouth School" and spots[1].share == 1, "the pool is the best spot")
check(fl.db.log["Stranglethorn Vale"].catches == 4, "catches counted")

-- Alt Items.
local ai, AI = load("AltItems")
ai.db.chars["Alt-Tester"] = { class = "MAGE", bags = { [2589] = 5 }, bank = { [2589] = 20 }, mail = {}, worn = {} }
ai.db.chars["Me-Tester"] = { class = "WARRIOR", bags = { [2589] = 1 }, bank = {}, mail = {}, worn = {} }
local holders = AI.Holders(2589, true)
check(#holders == 1 and holders[1].key == "Alt-Tester" and holders[1].total == 25, "others' counts")
check(AI.Where(holders[1]) == "bags 5, bank 20", "where: " .. AI.Where(holders[1]))
check(#AI.Holders(2589) == 2, "with this character")
check(AI.KindOf(2589) == "trade", "Linen Cloth is a trade good")

-- Twink Helper.
local th, TH = load("TwinkHelper")
level = 17
check(TH.Cap() == 19, "automatic: the bracket you're in")
th.db.cap = "29"
check(TH.Cap() == 29, "a picked cap")
th.db.cap = "off"
check(TH.Cap() == nil, "off")
th.db.cap = "auto"
check(TH.WouldPass(500, 19, 1000, 1400, 19) and not TH.WouldPass(300, 19, 1000, 1400, 19), "a quest that would ding")
check(not TH.WouldPass(5000, 18, 0, 1400, 19), "below the cap, leveling is fine")
local builds = TH.Builds(19, "WARRIOR")
check(#builds > 0, "warrior builds for 19")
local rowsA, rowsH = TH.Rows(builds[1], false), TH.Rows(builds[1], true)
check(#rowsA > 5 and #rowsA == #rowsH and rowsA[1].item, "build rows for each side")
level = 19

-- Stance Keybinds.
local _, SK = load("StanceKeybinds")
local binds = { { "ACTIONBUTTON1", nil, "1" }, { "JUMP", nil, nil, "SPACE" }, { "MOVEFORWARD", nil, "W" } }
GetNumBindings = function() return #binds end
GetBinding = function(i) local b = binds[i] return b[1], "", b[3], b[4] end
local set = {}
SetBinding = function(key, command) set[#set + 1] = { key, command } end
SaveBindings = function() end
GetCurrentBindingSet = function() return 2 end
local snap = SK.Snapshot()
check(snap.JUMP and snap.JUMP[2] == "SPACE" and snap.ACTIONBUTTON1[1] == "1", "snapshot keeps both key slots")
SK.Restore({ ACTIONBUTTON1 = { "Q" } })
local cleared, bound = 0, false
for _, s in ipairs(set) do
  if s[2] == nil then cleared = cleared + 1 end
  if s[1] == "Q" and s[2] == "ACTIONBUTTON1" then bound = true end
end
check(cleared == 2 and bound, "restore clears others and binds the saved keys")
IsAltKeyDown, IsControlKeyDown, IsShiftKeyDown = function() return false end, function() return true end,
  function() return true end
check(SK.combo("F") == "CTRL-SHIFT-F" and SK.combo("LSHIFT") == nil, "key combos")

check(#H.errors == 0, table.concat(H.errors, " | "))
print(("%d checks, %d failed"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
