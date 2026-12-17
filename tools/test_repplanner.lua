-- Checks of the Reputation Planner: standings and distances, turn-in sums from bag counts, caps,
-- sides, the QuestieDB quest groups (log / now / later / done), the detail lines, the faction list,
-- and the core's reputation index built from a small fake LibQuestieDB.
-- Usage: luajit test_repplanner.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
UnitLevel = function() return 20 end
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Warrior", "WARRIOR", 1 end
UnitFactionGroup = function() return "Alliance" end
BreakUpLargeNumbers = function(n) local s = tostring(n) local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse() return (out:gsub("^,", "")) end
for i, name in ipairs({ "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }) do _G["FACTION_STANDING_LABEL" .. i] = name end
UnitQuestTrivialLevelRange = function() return 8 end
local inLog = { [21] = true }
local doneSet = { [24] = true }
C_QuestLog = {
  GetNumQuestLogEntries = function() return 1, 1 end,
  GetInfo = function() return { questID = 21, title = "In log", level = 20 } end,
  GetQuestObjectives = function() return {} end,
  IsComplete = function() return false end,
  IsQuestFlaggedCompleted = function(id) return doneSet[id] == true end,
  GetLogIndexForQuestID = function(id) return inLog[id] and 1 or nil end,
  GetTitleForQuestID = function() return nil end,
}
-- Factions: Barkskin Burrow (Neutral 1,000 in), Stormwind (Exalted), Orgrimmar (Horde).
local standing = {
  [2747] = { name = "Barkskin Burrow", reaction = 4, currentStanding = 1000, currentReactionThreshold = 0,
    nextReactionThreshold = 3000 },
  [72] = { name = "Stormwind", reaction = 8, currentStanding = 42999, currentReactionThreshold = 42000,
    nextReactionThreshold = 42999 },
  [76] = { name = "Orgrimmar", reaction = 4, currentStanding = 0, currentReactionThreshold = 0,
    nextReactionThreshold = 3000 },
  [2740] = { name = "Kirin Tor", reaction = 6, currentStanding = 9500, currentReactionThreshold = 9000,
    nextReactionThreshold = 21000 },
}
C_Reputation = { GetFactionDataByID = function(id) return standing[id] end }
local bags = { [9001] = 17, [9002] = 12 }
C_Item = { GetItemCount = function(id) return bags[id] or 0 end }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local Q = ns.QuestieDB
local function quest(t)
  t.prerequisites = t.prerequisites or { all = {}, any = {} }
  t.exclusiveTo = t.exclusiveTo or {}
  t.objectives = t.objectives or {}
  t.extras = t.extras or {}
  t.finishers = t.finishers or { npcs = {}, objects = {} }
  t.starters = t.starters or { npcs = { 300 }, objects = {}, items = {} }
  t.requiredLevel = t.requiredLevel or 1
  return t
end
local quests = {
  [20] = quest({ name = "Open", level = 19 }),
  [21] = quest({ name = "In log", level = 20 }),
  [22] = quest({ name = "Too high", level = 30, requiredLevel = 28 }),
  [23] = quest({ name = "After 99", level = 19, prerequisites = { all = { 99 }, any = {} } }),
  [24] = quest({ name = "Done", level = 18 }),
  [25] = quest({ name = "Big", level = 20 }),
}
local npcs = { [300] = { name = "Brerufa", spawns = { { uiMapID = 1450, x = 0.2, y = 0.8 } } } }
Q.IsReady = function() return true end
Q.Quest = function(id) return quests[id] end
Q.Npc = function(id) return npcs[id] end
Q.Object = function() return nil end
Q.Item = function() return nil end
Q.IdsByName = function(kind, name)
  if kind == "Item" and name == "Deadwood Tribal Beads" then return { 9001 } end
  if kind == "Item" and name == "Mote of Unstable Magic" then return { 9002 } end
  return {}
end
local repData = { [2747] = { { quest = 20, amount = 250 }, { quest = 21, amount = 500 }, { quest = 22, amount = 75 },
  { quest = 23, amount = 10 }, { quest = 24, amount = 250 }, { quest = 25, amount = 1000 } } }
local realRepQuests, realRepFactions = Q.ReputationQuests, Q.ReputationFactions
Q.ReputationQuests = function(id) return repData[id] or {} end
Q.ReputationFactions = function() return { 2747, 72, 76 } end
assert(H.loadAddon(addons, "MyForeverSuite_RepPlanner"), "planner loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.RepPlanner
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
check(I.METHODS and I.METHODS[2747] and I.SOURCES.CC, "guide methods loaded after the module")

local bark = I.Info(2747)
local toNext, toExalted = I.Distance(bark)
check(toNext == 2000 and toExalted == 41000, "distances: 2,000 to Friendly, 41,000 to Exalted")
local beads = I.METHODS[2747][2]
local sums = I.TurnIns(beads, bark)
check(sums.have == 17 and sums.ready == 2 and sums.worth == 300, "beads in bags: 2 turn-ins, 300 rep")
check(sums.nextTurns == 14 and sums.nextItems == 112, "turn-ins to Friendly: 14 (112 beads)")
check(sums.allTurns == 274 and sums.allItems == 2192, "turn-ins to Exalted: 274")
local kirin = I.Info(2740)
local motes
for _, m in ipairs(I.METHODS[2740]) do if m.item == "Mote of Unstable Magic" then motes = m end end
check(I.Stopped(motes, kirin), "motes stop at Honored: Kirin Tor is Honored, so done")
kirin.reaction, kirin.value, kirin.to = 5, 4000, 9000
sums = I.TurnIns(motes, kirin)
check(sums.allTurns == 34, "motes to their Honored cap: 5,000 / 150 = 34 turn-ins")

local groups = I.Quests(2747)
check(#groups.log == 1 and groups.log[1].id == 21, "in your log")
check(#groups.now == 2 and groups.now[1].id == 25 and groups.now[2].id == 20, "now, biggest first")
check(groups.nowTotal == 1250, "now total 1,250")
check(#groups.later == 2 and groups.done == 1, "later: level and prerequisite; one done")
check(groups.later[1].id == 23 and groups.later[2].id == 22, "later sorted by level needed")
check(I.LaterNote(groups.later[2]) == "level 28", "later note: " .. I.LaterNote(groups.later[2]))
local giver = I.Giver(quests[20])
check(giver and giver.name == "Brerufa" and giver.map == 1450, "quest giver and spot")

local lines = I.Lines(bark)
local all = {}
for _, l in ipairs(lines) do all[#all + 1] = l.text end
local text = table.concat(all, "\n")
check(text:find("2,000 to Friendly", 1, true) ~= nil, "lines: to next standing: " .. lines[1].text)
check(text:find("You have 17 Deadwood Tribal Beads", 1, true) ~= nil, "lines: bag count")
check(text:find("Guides: ", 1, true) ~= nil and text:find("Zockify", 1, true) ~= nil, "lines: guide sources")
check(text:find("Open", 1, true) ~= nil and text:find("Brerufa", 1, true) ~= nil, "lines: quest and where it starts")
local clickable = 0
for _, l in ipairs(lines) do if l.click then clickable = clickable + 1 end end
check(clickable == 5, "five quest lines can be clicked (" .. clickable .. ")")
local exalted = table.concat((function() local t = {} for _, l in ipairs(I.Lines(I.Info(72))) do t[#t + 1] = l.text end return t end)(), "\n")
check(exalted:find("nothing left", 1, true) ~= nil, "exalted faction")

local list = I.Factions()
local ids, newFirst = {}, list[1] and list[1].new
for _, f in ipairs(list) do ids[f.id] = true end
check(ids[2747] and ids[72] and ids[2740] and not ids[76], "factions: yours, not the Horde's")
check(newFirst, "new Forever factions first")

local ok, err = pcall(M.Toggle)
check(ok, "window opens: " .. tostring(err))

-- Auction prices: beads at 2s each.
ns.Prices.Auction = function(id) if id == 9001 then return 200 end end
ns.Money = function(c) return tostring(c) .. "c" end
local priced = I.TurnIns(beads, bark)
check(priced.each == 200 and math.abs(priced.perRep - 200 * 8 / 150) < 1e-9, "beads: price each and per reputation")
check(priced.buyNext == (112 - 17) * 200, "buying the beads still needed to Friendly")
local text2 = {}
for _, l in ipairs(I.Lines(bark)) do text2[#text2 + 1] = l.text end
check(table.concat(text2, "\n"):find("At auction: 200c each", 1, true) ~= nil, "the price line shows")
-- A quest that asks for an item with an auction price.
quests[20].objectives = { { kind = "item", id = 9001 } }
C_Item.GetItemNameByID = function(id) return id == 9001 and "Deadwood Tribal Beads" or nil end
check(I.QuestLine({ id = 20, quest = quests[20], amount = 250 }):find("AH: Deadwood Tribal Beads 200c each", 1, true) ~= nil,
  "a quest line names its item's auction price")
-- A faction you haven't met: listed as Neutral, not met yet.
local unmet = I.Info(2586)
check(unmet and unmet.name == "Azeroth Commerce Authority" and unmet.unmet and unmet.reaction == 4, "unmet faction from the names")
-- The supply faction: Favor, receipts and writs from Waylaid Crates.
C_CurrencyInfo = { GetCurrencyInfo = function(id) if id == 3402 then return { quantity = 47 } end end }
bags[262902] = 1
local writsDone = { [7001] = true }
C_QuestLog.IsQuestFlaggedCompleted = function(id) return writsDone[id] == true end
bags[264040] = 1
local wcInternal = {
  writs = { [264040] = { 1, 7000 }, [264041] = { 2, 7001 }, [264120] = { 3, 7002 } },
  WritRep = function(w) return w >= 264116 and 300 or 175 end,
  WritTier = function(w) return { level = w >= 264116 and 35 or 1 } end,
  WritCost = function(w) return w == 264040 and 40 or nil end,
  ReceiptRep = function() return 50 end,
  receipt = { item = 262902, favor = 15, standing = 5 },
  BestFavorCost = function() return 300, "Expert Ore" end,
  ReceiptCost = function(f) return (f * 15 + 500) / 50 end,
}
ns.modules.WaylaidCrates = { enabled = true, internal = wcInternal }
local supply = I.Info(2587) or { id = 2587, name = "Durotar Supply and Logistics", reaction = 4, value = 0, from = 0, to = 3000 }
supply.id = 2587
local sText = {}
I.SupplyLines(supply, function(t) sText[#sText + 1] = t end)
local st = table.concat(sText, "\n")
check(st:find("Merchant's Favor: 47, 4 receipts", 1, true) ~= nil, "Favor and receipts (3 from Favor + 1 in bags): " .. st)
check(st:find("still hand in: 1,", 1, true) ~= nil and st:find("1 handed in", 1, true) ~= nil, "open writs and done ones")
check(st:find("1 more need a higher level", 1, true) ~= nil, "writs for later")
check(st:find("In your bags: 1 writs", 1, true) ~= nil, "writs in your bags")
check(st:find("Writs are the cheaper", 1, true) ~= nil, "writ at 40c beats receipt at 100c")
-- The core's reputation index from a fake LibQuestieDB.
Q.ReputationQuests, Q.ReputationFactions = realRepQuests, realRepFactions
local meta = {}
local rows = { [1] = { reputationReward = { { 2747, 250 }, { 72, 75 } } }, [2] = { reputationReward = { { 2747, 500 } } },
  [3] = {}, [4] = { reputationReward = { { 2747, -100 } } } }
local fake = { RequireContract = function() return true end, Meta = meta }
local FIELDS = {
  Quest = { "name", "questLevel", "requiredLevel", "requiredMaxLevel", "startedBy", "finishedBy", "objectives",
    "objectivesText", "preQuestGroup", "preQuestSingle", "nextQuestInChain", "exclusiveTo", "zoneOrSort",
    "requiredRaces", "requiredClasses", "sourceItemId", "requiredSourceItems", "requiredSkill",
    "breadcrumbForQuestId", "questFlags", "specialFlags", "requiredMinRep", "requiredMaxRep", "childQuests",
    "parentQuest", "extraObjectives", "reputationReward" },
  Npc = { "name", "subName", "minLevel", "maxLevel", "rank", "spawns", "zoneID", "questStarts", "questEnds",
    "friendlyToFaction", "npcFlags" },
  Item = { "name", "npcDrops", "objectDrops", "itemDrops", "vendors", "questRewards", "startQuest",
    "relatedQuests", "itemLevel", "requiredLevel", "class", "subClass", "teachesSpell" },
  Object = { "name", "spawns", "zoneID", "questStarts", "questEnds" },
}
for _, kind in ipairs({ "Quest", "Npc", "Item", "Object" }) do
  local keys = {}
  for i, k in ipairs(FIELDS[kind]) do keys[k] = i end
  meta[kind] = { keys = keys }
  fake[kind] = {
    GetAll = function() return nil end,
    Get = function(id, f) local r = kind == "Quest" and rows[id] return r and r[f] end,
    GetAllIds = function() if kind ~= "Quest" then return {} end return { 1, 2, 3, 4 } end,
  }
end
rawset(_G, "LibQuestieDB", fake)
Q.Reset()
check(Q.ReputationQuests(2747) == nil, "index: nothing before it's built")
local d1, p1 = Q.IndexReputation(3)
local d2 = Q.IndexReputation(3)
check(d1 == false and p1 == 0.75 and d2 == true, "index: a few quests at a time " .. tostring(d1) .. " " .. tostring(p1) .. " " .. tostring(d2))
local got = Q.ReputationQuests(2747)
check(#got == 2 and got[1].amount + got[2].amount == 750, "index: two quests for Barkskin, the loss skipped")
check(#Q.ReputationQuests(72) == 1 and #Q.ReputationFactions() == 2, "index: Stormwind too")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
