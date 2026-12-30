-- Checks of Secrets: the data's shape, step progress (quest, item, ticked), the faction, class
-- and beta filters, and waypoints.
-- Usage: luajit test_secrets.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
date, time = os.date, os.time
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
UnitFactionGroup = function() return "Horde" end
UnitClass = function() return "Mage", "MAGE", 8 end
local done, items = {}, {}
inLog = {}
PlayerHasToy = function() return false end
C_MountJournal = {}
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return done[id] == true end, GetLogIndexForQuestID = function(id) return inLog[id] and 1 or nil end }
C_Item = { GetItemCount = function(id) return items[id] or 0 end, GetItemNameByID = function() return nil end }
C_Map = { GetMapInfo = function() return nil end, GetMapChildrenInfo = function() return { { name = "Duskwood", mapID = 1431 } } end,
  GetBestMapForUnit = function() return nil end }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local waypoints = {}
ns.WorldMap.SetWaypoint = function(map, x, y, text) waypoints[#waypoints + 1] = { map, x, y, text } end
ns.WorldMap.FindMap = function(name) return name == "Duskwood" and 1431 or nil end
assert(H.loadAddon(addons, "MyForeverSuite_Secrets"), "secrets load")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.Secrets
check(M ~= nil, "module registered")
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
check(#I.DATA >= 15, "secrets listed: " .. #I.DATA)
local keys = {}
for _, s in ipairs(I.DATA) do
  check(not keys[s.key], s.key .. " key once")
  keys[s.key] = true
  check(type(s.name) == "string" and type(s.desc) == "string" and #s.steps > 0, s.key .. " has name, text, steps")
  check(ns.L["SECRETS_STATUS_" .. s.status:upper()] ~= nil, s.key .. " status has a text")
  for i, step in ipairs(s.steps) do
    check(type(step[1]) == "string", s.key .. " step " .. i .. " text")
    check((step[3] == nil) == (step[4] == nil) and (step[3] == nil or (step[3] > 0 and step[3] < 100)), s.key .. " step " .. i .. " spot")
  end
end
local torch
for _, s in ipairs(I.DATA) do if s.key == "torch" then torch = s end end
check(select(1, I.Progress(torch)) == 0, "nothing done yet")
done[98372] = true
check(I.StepDone(torch, 2) == "auto", "quest handed in marks the step")
I.Toggle(torch, 1)
check(I.StepDone(torch, 1) == "auto", "ticked step with the later step done: done by the game")
check(db.ticked.torch[1] == true, "tick stored per character")
local d, t, all = I.Progress(torch)
check(d == 2 and t == 2 and all, "torch secret done")
I.Toggle(torch, 1)
check(I.StepDone(torch, 1) == "auto", "untick: still done, because the later step's quest is handed in")
-- A later step done marks the earlier ones; a quest in your log shows as active.
done[98372] = nil
check(not I.StepDone(torch, 1), "untick, later step not done: not done")
inLog[98372] = true
check(I.StepDone(torch, 2) == "active", "quest in the log: active")
check(select(1, I.Progress(torch)) == 0, "active doesn't count as done")
-- Where to pick the quest up, and where to hand it in while it's in the log.
local npcs = { [500] = { name = "Dead Watchman", spawns = { { uiMapID = 1431, x = 0.17, y = 0.548 } } },
  [501] = { name = "Captain", spawns = { { uiMapID = 1431, x = 0.5, y = 0.5 } } } }
ns.QuestieDB.IsReady = function() return true end
ns.QuestieDB.Quest = function(id) return id == 98372 and { name = "An Unfortunate End",
  starters = { npcs = { 500 }, objects = {}, items = {} }, finishers = { npcs = { 501 }, objects = {} } } or nil end
ns.QuestieDB.Npc = function(id) return npcs[id] end
ns.QuestieDB.Object = function() return nil end
ns.WorldMap.MapName = function() return "Duskwood" end
local place = I.QuestPlace(98372)
check(place and place.turnIn and place.name == "Captain", "in the log: hand in to the Captain")
inLog[98372] = nil
I.ResetPlaces()
place = I.QuestPlace(98372)
check(place and not place.turnIn and place.name == "Dead Watchman" and place.where == "Duskwood 17.0, 54.8", "quest giver and spot")
waypoints = {}
check(I.Waypoint({ "no spot", quest = 98372 }, "x") and waypoints[1] and waypoints[1][1] == 1431, "no spot of its own: waypoint to the giver")
check(not I.QuestPlace(nil), "no quest: no place")
done[98372] = true
items[280612] = 1
check(select(3, I.Progress(torch)), "reward in bags finishes it")
-- filters
local function listed(key) for _, s in ipairs(I.List()) do if s.key == key then return true end end return false end
check(not listed("rotheap"), "Alliance secret hidden for Horde")
check(listed("slime"), "Horde secret shown")
check(listed("coldflame") and not listed("tashkal"), "class filter")
db.onlyMine = false
check(listed("rotheap") and listed("tashkal"), "all shown without the filter")
db.showBeta = false
check(not listed("crocolisk"), "beta hidden")
-- waypoints
check(I.Waypoint(torch.steps[1], "Torch") and waypoints[1][1] == 1431 and math.abs(waypoints[1][2] - 0.17) < 1e-9, "waypoint in Duskwood")
check(not I.Waypoint({ "x", nil, 10, 10 }, "none"), "no waypoint without a zone")
-- world events
db.view = "events"
check(#I.List() >= 7 and I.List()[1].key == "darkmoon", "events view lists the events")
for _, e in ipairs(I.List()) do
  check(e.status == "event" and e.when and #e.steps > 0 and #e.steps <= 10, "event shape: " .. e.key)
  for i, s in ipairs(e.steps) do
    if s[3] and not s[2] then check(false, e.key .. " step " .. i .. " has a spot but no zone") end
    if s.h and s.h[2] and not s.h[1] then check(false, e.key .. " step " .. i .. " Horde spot without zone") end
  end
end
local veil = I.List()[2]
local zone, x = I.Spot(veil.steps[2])
check(zone == "Orgrimmar" and x == 52.4, "Horde spot for a Horde character")
check(I.Period(veil, os.time({ year = 2026, month = 12, day = 20 })) == ":2026"
  and I.Period(veil, os.time({ year = 2027, month = 1, day = 1 })) == ":2026", "Winter Veil season spans the new year")
local faire = I.List()[1]
check(I.Period(faire, os.time({ year = 2027, month = 1, day = 5 })) == ":2027-1", "Faire season is the month")
I.Toggle(veil, 2)
check(I.StepDone(veil, 2) == "ticked" and db.ticked["winterveil" .. I.Period(veil)][2], "event tick stored per season")
db.view = "secrets"
check(listed("torch"), "back to secrets")
if os.getenv("SHOWSHORT") then for _, list in ipairs({ I.DATA, I.EVENTS }) do for _, s in ipairs(list) do for i, st in ipairs(s.steps) do print("SHORT " .. s.key .. " " .. i .. ": " .. I.Short(st[1])) end end end end
check(I.Short("Walk to the old tower by the lake and climb it (north side). Then more.") == "Walk to the old tower by the lake and climb it.", "short: first sentence, no brackets")
check(I.Short("Metzen. Free him at the camp.") == "Metzen. Free him at the camp.", "short: a very short first sentence takes the next one")
check(I.Short("Horde: the burnt tower south of the big camp; the next one is on a board.") == "Horde: the burnt tower south of the big camp", "short: up to a semicolon, without it")
check(#I.Short(string.rep("word ", 60)) <= 105, "short: long text cut")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))

os.exit(fails == 0 and 0 or 1)
