-- Checks of Quest Pins: which quests you can pick up (race, class, level, prerequisites, done,
-- low level), objective pins and their finished state, turn-ins, pins merged per spawn, tooltips.
-- Usage: luajit test_questpins.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
UnitLevel = function() return 20 end
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Warrior", "WARRIOR", 1 end
UnitQuestTrivialLevelRange = function() return 8 end
local ELWYNN = 1429
local log = {
  { isHeader = true, title = "Elwynn Forest" },
  { questID = 10, title = "Wolves", level = 20 },
  { questID = 11, title = "Kobolds", level = 18 },
  { questID = 12, title = "Find the place", level = 19 },
}
local completedSet = { [1] = true }
local objectives = {
  [10] = { { text = "Wolf killed: 3/8", finished = false }, { text = "Wolf Pelt: 5/5", finished = true } },
}
local complete = { [11] = true }
C_QuestLog = {
  GetNumQuestLogEntries = function() return #log, 3 end,
  GetInfo = function(i) return log[i] end,
  GetQuestObjectives = function(id) return objectives[id] end,
  IsComplete = function(id) return complete[id] == true end,
  IsQuestFlaggedCompleted = function(id) return completedSet[id] == true end,
  GetLogIndexForQuestID = function(id) for i, e in ipairs(log) do if e.questID == id then return i end end end,
  GetTitleForQuestID = function() return nil end,
}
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
  t.requiredLevel = t.requiredLevel or 1
  return t
end
local quests = {
  [2] = quest({ name = "Open to you", level = 18 }),
  [3] = quest({ name = "Needs quest 1", level = 19, prerequisites = { all = { 1 }, any = {} } }),
  [4] = quest({ name = "Needs quest 99", level = 19, prerequisites = { all = { 99 }, any = {} } }),
  [5] = quest({ name = "Horde only", level = 18, races = 2 }),
  [6] = quest({ name = "Too high", level = 30, requiredLevel = 25 }),
  [7] = quest({ name = "Gray", level = 8 }),
  [8] = quest({ name = "Already done", level = 18 }),
  [9] = quest({ name = "Mage only", level = 18, classes = 128 }),
  [13] = quest({ name = "[DEPRECATED] old", level = 18 }),
  [10] = quest({ name = "Wolves", level = 20, objectives = { { kind = "npc", id = 100 }, { kind = "item", id = 500 } } }),
  [11] = quest({ name = "Kobolds", level = 18, finishers = { npcs = { 200 }, objects = {} } }),
  [12] = quest({ name = "Find the place", level = 19,
    extras = { { text = "Find the hut", spawns = { { uiMapID = ELWYNN, x = 0.7, y = 0.7 } } } } }),
}
completedSet[8] = true
local npcs = {
  [100] = { name = "Wolf", spawns = { { uiMapID = ELWYNN, x = 0.1, y = 0.1 }, { uiMapID = ELWYNN, x = 0.2, y = 0.2 } } },
  [101] = { name = "Bear", spawns = { { uiMapID = ELWYNN, x = 0.3, y = 0.3 } } },
  [200] = { name = "Marshal", spawns = { { uiMapID = ELWYNN, x = 0.5, y = 0.5 } } },
  [300] = { name = "Giver", spawns = { { uiMapID = ELWYNN, x = 0.4, y = 0.4 } } },
}
Q.IsReady = function() return true end
Q.Quest = function(id) return quests[id] end
Q.Npc = function(id) return npcs[id] end
Q.Object = function() return nil end
Q.Item = function(id) if id == 500 then return { name = "Pelt", npcDrops = { 101 }, objectDrops = {} } end end
local starters = {}
for _, id in ipairs({ 2, 3, 4, 5, 6, 7, 8, 9, 13 }) do
  starters[#starters + 1] = { quest = id, kind = "npc", id = 300, x = 0.4, y = 0.4 }
end
local realStartersIn = Q.StartersIn
Q.StartersIn = function(map) return map == ELWYNN and starters or {} end
assert(H.loadAddon(addons, "MyForeverSuite_QuestPins"), "pins load")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.QuestPins
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
I.Changed()

local pins = I.Pins(ELWYNN)
local function find(entity, x)
  for _, p in ipairs(pins) do if p.entity == entity and (not x or math.abs(p.x - x) < 1e-6) then return p end end
end
local giver = find("n300")
check(giver ~= nil and giver.kind == "available", "the giver gets a ! pin")
local offered = {}
for _, e in ipairs(giver and giver.entries or {}) do offered[e.quest] = e.kind end
check(offered[2] == "available" and offered[3] == "available", "open quests and ones whose prerequisite is done")
check(not offered[4] and not offered[5] and not offered[6] and not offered[8] and not offered[9] and not offered[13],
  "not: missing prerequisite, other race, too high, done, other class, junk")
check(offered[7] == nil, "gray quests hidden by default")
db.lowLevel = true
I.Changed()
pins = I.Pins(ELWYNN)
giver = find("n300")
offered = {}
for _, e in ipairs(giver.entries) do offered[e.quest] = e.kind end
check(offered[7] == "low", "gray quests shown when asked")
check(find("n100", 0.1) and find("n100", 0.2) and find("n100", 0.1).kind == "slay", "a kill target on each spawn")
check(find("n101") == nil, "a finished loot objective has no pins")
objectives[10][2].finished = false
I.Changed()
pins = I.Pins(ELWYNN)
check(find("n101") and find("n101").kind == "loot", "an unfinished loot objective pins its droppers")
check(find("n200") and find("n200").kind == "turnin", "the turn-in of a complete quest")
check(find("e12-1") and find("e12-1").kind == "event", "an extra objective spot")
local title = I.Title(find("n200"))
local lines = I.Lines(find("n200"))
check(title == "Marshal" and lines[1][1]:find("Turn in: %[18%] Kobolds") ~= nil, "turn-in tooltip: " .. tostring(lines[1][1]))
lines = I.Lines(find("n100", 0.1))
check(lines[1][1]:find("Kill for: %[20%] Wolves") and lines[2][1]:find("Wolf killed: 3/8", 1, true), "objective tooltip")
check(I.MainQuest(find("n200")) == 11, "clicking opens the quest in your log")
db.objectives, db.turnIns, db.available = false, false, false
I.Changed()
check(#I.Pins(ELWYNN) == 0, "everything off: no pins")
check(#I.Pins(1436) == 0, "another zone: none")

-- The core's quest giver index, from a small fake LibQuestieDB.
local FIELDS = {
  Quest = { "name", "questLevel", "requiredLevel", "requiredMaxLevel", "startedBy", "finishedBy", "objectives",
    "objectivesText", "preQuestGroup", "preQuestSingle", "nextQuestInChain", "exclusiveTo", "zoneOrSort",
    "requiredRaces", "requiredClasses", "sourceItemId", "requiredSourceItems", "requiredSkill",
    "breadcrumbForQuestId", "questFlags", "specialFlags", "requiredMinRep", "requiredMaxRep", "childQuests",
    "parentQuest", "extraObjectives" },
  Npc = { "name", "subName", "minLevel", "maxLevel", "rank", "spawns", "zoneID", "questStarts", "questEnds",
    "friendlyToFaction", "npcFlags" },
  Item = { "name", "npcDrops", "objectDrops", "itemDrops", "vendors", "questRewards", "startQuest",
    "relatedQuests", "itemLevel", "requiredLevel", "class", "subClass", "teachesSpell" },
  Object = { "name", "spawns", "zoneID", "questStarts", "questEnds" },
}
local rows = {
  Quest = { [1] = { startedBy = { { 300 }, { 400 } } }, [2] = { startedBy = { { 300 } } }, [3] = {} },
  Npc = { [300] = { spawns = { [12] = { { 40, 40 }, { 41, 42 } }, [40] = { { -1, -1 } } } } },
  Object = { [400] = { spawns = { [12] = { { 70, 20 } } } } },
  Item = {},
}
local meta = {}
local fake = { RequireContract = function() return true end, Meta = meta }
for kind, fields in pairs(FIELDS) do
  local keys = {}
  for i, f in ipairs(fields) do keys[f] = i end
  meta[kind] = { keys = keys }
  fake[kind] = {
    GetAll = function(id, list) local r = rows[kind][id] if not r then return nil end local out = {} for i, f in ipairs(list) do out[i] = r[f] end return out end,
    Get = function(id, f) local r = rows[kind][id] return r and r[f] end,
    GetAllIds = function() local out = {} for id in pairs(rows[kind]) do out[#out + 1] = id end table.sort(out) return out end,
  }
end
rawset(_G, "LibQuestieDB", fake)
Q.Reset()
Q.StartersIn = realStartersIn
Q.UiMapID = function(area) return area == 12 and ELWYNN or nil end
check(Q.StartersIn(ELWYNN) == nil, "index: nothing before it's built")
check(Q.IndexStarters(2) == false and Q.IndexStarters(2) == true, "index: built a few quests at a time")
local got = Q.StartersIn(ELWYNN)
local count, objectSeen = #got, false
for _, s in ipairs(got) do if s.kind == "object" and s.id == 400 and math.abs(s.x - 0.7) < 1e-6 then objectSeen = true end end
check(count == 5 and objectSeen, "index: npc spawns of two quests and an object (" .. count .. ")")
check(#Q.StartersIn(1436) == 0, "index: another map is empty")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
