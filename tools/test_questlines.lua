-- Checks of Quest Lines: zones by continent, this character's quests, lines with their
-- prerequisites (also from other zones), each step's state and the zone cards.
-- Usage: luajit test_questlines.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
UnitRace = function() return "Orc", "Orc", 2 end
UnitClass = function() return "Warrior", "WARRIOR", 1 end
UnitLevel = function() return 20 end
local done = { [101] = true }
local log = { [102] = 4 }
C_QuestLog = {
  IsQuestFlaggedCompleted = function(id) return done[id] == true end,
  GetLogIndexForQuestID = function(id) return log[id] end,
  ReadyForTurnIn = function() return false end,
  IsComplete = function() return false end,
  GetTitleForQuestID = function() return nil end,
}
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
-- Durotar (area 14, map 1) and The Barrens (area 17, map 10) on Kalimdor (map 12); Ragefire (area 2437).
local MAPS = { [1] = { name = "Durotar", mapType = 3, parentMapID = 12 }, [10] = { name = "The Barrens", mapType = 3, parentMapID = 12 },
  [12] = { name = "Kalimdor", mapType = 2, parentMapID = 947 } }
ns.WorldMap.Up = function(mapID)
  local done2 = false
  return function()
    if done2 or not mapID then return nil end
    local current, info = mapID, MAPS[mapID]
    if not info or info.mapType <= 2 then done2 = true else mapID = info.parentMapID end
    return current, info
  end
end
ns.WorldMap.MapName = function(id) return MAPS[id] and MAPS[id].name end
ns.WorldMap.Zone = function(id) return id end
C_Map = { GetBestMapForUnit = function() return 1 end }
Enum = Enum or {}
Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3 }
local Q = ns.QuestieDB
local quests = {
  -- A Durotar line: 101 (done) -> 102 (in log) -> 103; 103 also needs 201 from The Barrens.
  [101] = { level = 5, areaID = 14, all = {} },
  [102] = { level = 6, areaID = 14, all = { 101 } },
  [103] = { level = 8, areaID = 14, all = { 102, 201 } },
  [201] = { level = 12, areaID = 17, all = {} },
  -- A single Durotar quest, one for Alliance only, one repeatable, a junk one.
  [104] = { level = 30, areaID = 14, all = {}, needs = 30 },
  [105] = { level = 5, areaID = 14, all = {}, races = 1 },
  [106] = { level = 5, areaID = 14, all = {}, repeatable = true },
  [107] = { level = 5, areaID = 14, all = {}, name = "[DEPRECATED] old" },
  [301] = { level = 10, areaID = 2437, all = {} },
}
Q.IsReady = function() return true end
Q.IsAvailable = function() return true end
Q.OnReady = function(fn) fn() end
Q.Cancel = function() end
Q.AreasIndexed = function() return true end
Q.Areas = function() return { 14, 17, 2437 } end
Q.QuestsInArea = function(area)
  local out = {}
  for id, q in pairs(quests) do if q.areaID == area then out[#out + 1] = id end end
  table.sort(out)
  return out
end
Q.UiMapID = function(area) return area == 14 and 1 or area == 17 and 10 or nil end
Q.Dungeons = function() return { { areaID = 2437, name = "Ragefire Chasm", spots = {} } } end
Q.Quest = function(id)
  local q = quests[id]
  if not q then return nil end
  return { id = id, name = q.name or ("Quest " .. id), level = q.level, requiredLevel = q.needs, races = q.races or 0,
    classes = 0, areaID = q.areaID, repeatable = q.repeatable or false,
    prerequisites = { all = q.all, any = {} }, objectivesText = { "Do " .. id },
    starters = { npcs = { 900 }, objects = {}, items = {} }, finishers = { npcs = { 900 }, objects = {} } }
end
Q.Npc = function() return { name = "Gruk", spawns = { { uiMapID = 1, x = 0.5, y = 0.4 } } } end
Q.HasRace = function(mask, race) return mask == 0 or mask == race end
Q.HasClass = function() return true end
Q.Availability = function(id, q)
  q = q or Q.Quest(id)
  for _, b in ipairs(q.prerequisites.all) do if not done[b] then return false, "prerequisite", b end end
  if q.requiredLevel and q.requiredLevel > 20 then return false, "level", q.requiredLevel end
  return "available"
end
ns.Quests.Title = function() return nil end
assert(H.loadAddon(addons, "MyForeverSuite_QuestLines"), "questlines load")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.QuestLines
check(M ~= nil, "module registered")
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
db.view.hideDoneLines = true
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
local zones = I.Zones()
check(zones and #zones == 3, "three zones with quests")
check(zones[1].name == "Durotar" and zones[1].groupName == "Kalimdor", "zones sorted, grouped by continent")
check(zones[3].name == "Ragefire Chasm" and zones[3].group == "other", "dungeons go under Dungeons and Other")
check(I.HereArea() == 14, "current zone from the map you're on")
check(I.ZoneProgress(zones[1]) == nil, "not counted yet")
local durotar = zones[1]
I.CountStep(1, durotar)
check(durotar.counted, "selected zone counted first")
local got, of = I.ZoneProgress(durotar)
check(of == 4 and got == 1, "this character's Durotar quests: 4, 1 done (got " .. tostring(got) .. "/" .. tostring(of) .. ")")
local guard = 0
while not I.CountStep(2) and guard < 100 do guard = guard + 1 end
check(I.Counted(), "every zone counted")
local chain = I.Chain(103)
check(#chain == 4 and chain[1] == 101 and chain[4] == 103, "line has prerequisites in order, also from another zone")
local lines = I.Lines(durotar)
check(#lines == 2, "one line plus a single quest (" .. #lines .. ")")
check(I.State(101) == "done", "done step")
check(I.State(102) == "active", "in-log step")
local s, why = I.State(103)
check(s == "locked" and why and why:find("Quest 102"), "locked step names what it needs: " .. tostring(why))
s, why = I.State(104)
check(s == "locked" and why and why:find("30"), "level-locked step names the level")
check(I.State(201) == "available", "open step")
local cards, summary = I.ZoneCards(durotar, db.view)
check(cards[1].heading and cards[1].title:find("1/4"), "line heading with progress")
check(cards[2].title:find("%[x%]") and cards[2].body == nil, "done step folded")
check(cards[4].title:find("in The Barrens"), "step from another zone is marked")
check(cards[4].target and cards[4].target[4] == "Gruk", "open step has a waypoint to its giver")
check(summary:find("1/4 quests done") and summary:find("0/2 lines"), "summary: " .. summary)
check(cards[4].quest ~= nil, "step card knows its quest")
-- Completao!! link: only when its API is there and knows the quest
check(not ns.Quests.InCompletao(cards[4].quest), "no Completao: no link")
local shown
CompletaoAPI = { version = 1, HasQuest = function(id) return id == cards[4].quest end,
  ShowQuest = function(id) shown = id return true end }
check(ns.Quests.InCompletao(cards[4].quest), "Completao knows the quest")
check(not ns.Quests.InCompletao(999999), "Completao doesn't know another quest")
check(ns.Quests.ShowInCompletao(cards[4].quest) and shown == cards[4].quest, "opens it in Completao")
check(not ns.Quests.ShowInCompletao(999999), "unknown quest isn't opened")
CompletaoAPI.ShowQuest = function() error("boom") end
check(not ns.Quests.ShowInCompletao(cards[4].quest), "an error in Completao is caught")
CompletaoAPI = nil
done[102], done[103], done[201], done[104] = true, true, true, true
log[102] = nil
cards = I.ZoneCards(durotar, db.view)
check(#cards == 1 and cards[1].title:find("finished"), "all finished: one message")
db.view.hideDoneZones = true
local items = I.NavItems()
local shownDurotar = false
for _, it in ipairs(items) do if it.key == 14 then shownDurotar = true end end
check(not shownDurotar, "finished zone hidden")
for _, e in ipairs(H.errors) do print("ERROR " .. e) end
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
