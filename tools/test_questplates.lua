-- Checks of Quest Nameplates: which mark a unit gets (turn-in, kill, loot with progress, giver,
-- low level), priorities, and the settings that turn each off.
-- Usage: luajit test_questplates.lua <AddOns dir>
io.stdout:setvbuf("no")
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
local log = {
  { isHeader = true, title = "Elwynn Forest" },
  { questID = 10, title = "Wolves", level = 20 },
  { questID = 11, title = "Kobolds", level = 18 },
}
local objectives = {
  [10] = { { text = "Wolf killed: 3/8", finished = false }, { text = "Wolf Pelt: 2/5", finished = false } },
}
local complete = { [11] = true }
C_QuestLog = {
  GetNumQuestLogEntries = function() return #log, 2 end,
  GetInfo = function(i) return log[i] end,
  GetQuestObjectives = function(id) return objectives[id] end,
  IsComplete = function(id) return complete[id] == true end,
  IsQuestFlaggedCompleted = function() return false end,
  GetLogIndexForQuestID = function(id) for i, e in ipairs(log) do if e.questID == id then return i end end end,
  GetTitleForQuestID = function() return nil end,
}
local guids = {}
UnitGUID = function(unit) return guids[unit] end
local function creature(npcID) return "Creature-0-1-2-3-" .. npcID .. "-0000ABCD" end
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
  [10] = quest({ name = "Wolves", level = 20, objectives = { { kind = "npc", id = 100 }, { kind = "item", id = 500 } } }),
  [11] = quest({ name = "Kobolds", level = 18, finishers = { npcs = { 200 }, objects = {} } }),
  [2] = quest({ name = "Open", level = 19 }),
  [7] = quest({ name = "Gray", level = 8 }),
  [6] = quest({ name = "Too high", level = 30, requiredLevel = 25 }),
}
local npcs = {
  [300] = { name = "Giver", questStarts = { 2 } },
  [301] = { name = "Old giver", questStarts = { 7 } },
  [302] = { name = "Later giver", questStarts = { 6 } },
  [303] = { name = "Busy giver", questStarts = { 10 } },
}
Q.IsReady = function() return true end
Q.Quest = function(id) return quests[id] end
Q.Npc = function(id) return npcs[id] end
Q.Item = function(id) if id == 500 then return { name = "Wolf Pelt", npcDrops = { 101, 100 }, objectDrops = {} } end end
assert(H.loadAddon(addons, "MyForeverSuite_QuestPlates"), "plates load")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.QuestPlates
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
I.Build()
local function markOf(npcID)
  guids.nameplate1 = npcID and creature(npcID) or nil
  return I.MarkFor("nameplate1")
end
local m = markOf(100)
check(m and m.kind == "slay" and m.text == "3/8", "a kill target: skull and 3/8")
m = markOf(101)
check(m and m.kind == "loot" and m.text == "2/5", "a mob that drops a quest item: bag and 2/5")
m = markOf(200)
check(m and m.kind == "turnin", "who takes in a finished quest: ?")
m = markOf(300)
check(m and m.kind == "available", "a giver with a quest for you: !")
check(markOf(301) == nil, "gray quests: no mark by default")
check(markOf(302) == nil, "too high: no mark")
check(markOf(303) == nil, "its quest is already in your log: no mark")
check(markOf(999) == nil and markOf(nil) == nil, "unknown NPC or no GUID: nothing")
guids.nameplate1 = "Player-1-0000"
check(I.MarkFor("nameplate1") == nil, "players get nothing")
Q.DropRates = function(item) if item == 500 then return { [101] = 23.4567, [100] = 0.5 } end end
local lines = I.DropLines(101)
check(lines and #lines == 1 and lines[1][1] == "Wolf Pelt 2/5" and lines[1][2] == "23%", "tooltip: item, progress and 23%")
lines = I.DropLines(100)
check(lines and lines[1][2] == "0.50%", "tooltip: small chances keep decimals")
check(I.DropLines(300) == nil, "tooltip: nothing for a giver")
check(I.Percent(2.25) == "2.3%" or I.Percent(2.25) == "2.2%", "tooltip: 1-10% has one decimal")
Q.DropRates = function() return nil end
check(I.DropLines(101)[1][2] == ns.L.QUESTPLATES_DROPS_UNKNOWN, "tooltip: no rate known")
local added = {}
GameTooltip = { GetUnit = function() return "Wolf", "mouseover" end,
  AddDoubleLine = function(_, l, r) added[#added + 1] = l .. "|" .. r end }
guids.mouseover = creature(101)
I.OnUnit(GameTooltip)
check(#added == 1, "tooltip hook adds one line")
local function fs(t) return { t = t, shown = t ~= nil, GetText = function(f) return f.t end, SetText = function(f, v) f.t = v end,
  SetTextColor = function() end, Show = function(f) f.shown = true end, IsShown = function(f) return f.shown end } end
GameTooltipTextLeft2, GameTooltipTextRight2 = fs(" - 2/5 Wolf Pelt"), fs(nil)
GameTooltip.GetName = function() return "GameTooltip" end
GameTooltip.NumLines = function() return 2 end
GameTooltip.Show = function() end
added = {}
I.OnUnit(GameTooltip)
check(#added == 0 and GameTooltipTextLeft2.t == " - 2/5 Wolf Pelt |cffffffff(" .. ns.L.QUESTPLATES_DROPS_UNKNOWN .. ")|r", "objective line gets the chance, no extra line")
GameTooltip.NumLines = function() return 1 end
db.dropTooltip = false
added = {}
I.OnUnit(GameTooltip)
check(#added == 0, "tooltip option off: no line")
db.dropTooltip, db.objectives = true, false
I.Build()
check(markOf(101) == nil and I.DropLines(101) ~= nil, "icons off: tooltip still lists drops")
db.objectives = true
db.lowLevel = true
I.Build()
m = markOf(301)
check(m and m.kind == "low", "gray quests when asked")
objectives[10][1].finished = true
I.Build()
m = markOf(100)
check(m and m.kind == "loot", "kills done: the wolf still drops a pelt")
db.progress = false
m = markOf(101)
check(m and m.text == nil, "progress text off")
db.objectives, db.turnIns, db.givers = false, false, false
I.Build()
check(markOf(100) == nil and markOf(200) == nil and markOf(300) == nil, "everything off: no marks")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
