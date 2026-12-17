-- Checks of the Quest Log Guide (giver / where to do it / turn-in lines from QuestieDB, spots in
-- your zone first) and of the Quest Tracker's QuestieDB zones and text size.
-- Usage: luajit test_questguide.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local MAPS = { [1429] = "Elwynn Forest", [1436] = "Westfall", [1433] = "Redridge Mountains" }
C_Map = {
  GetMapInfo = function(id) return MAPS[id] and { mapID = id, name = MAPS[id], mapType = 3 } end,
  GetAreaInfo = function(id) return id == 1581 and "The Deadmines" or nil end,
  GetBestMapForUnit = function() return 1436 end,
}
Enum = { UIMapType = { Zone = 3 } }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
-- A QuestieDB with one quest: given in Elwynn, kill in Westfall, loot from two mobs, turned in in
-- Redridge; one mob only inside the Deadmines.
local Q = ns.QuestieDB
Q.IsReady = function() return true end
local quests = {
  [100] = { name = "Test", uiMapID = 1429, starters = { npcs = { 1 }, objects = {}, items = {} },
    finishers = { npcs = { 4 }, objects = {} },
    objectives = { { kind = "npc", id = 2 }, { kind = "item", id = 50 } }, extras = {} },
}
local npcs = {
  [1] = { name = "Giver", spawns = { { uiMapID = 1429, x = 0.42, y = 0.65 } } },
  [2] = { name = "Defias", spawns = { { uiMapID = 1429, x = 0.1, y = 0.1 }, { uiMapID = 1436, x = 0.5, y = 0.5 } } },
  [3] = { name = "Smite", spawns = {}, instances = { 1581 } },
  [4] = { name = "Ender", spawns = { { uiMapID = 1433, x = 0.3, y = 0.4 } } },
  [5] = { name = "Bandit", spawns = { { uiMapID = 1436, x = 0.6, y = 0.6 } } },
}
Q.Quest = function(id) return quests[id] end
Q.Npc = function(id) return npcs[id] end
Q.Object = function() return nil end
Q.Item = function(id) if id == 50 then return { name = "Red Cloth", npcDrops = { 3, 5 }, objectDrops = {} } end end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local function plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- Quest Log Guide.
assert(H.loadAddon(addons, "MyForeverSuite_QuestLogGuide"), "guide loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local G = ns.modules.QuestLogGuide.internal
local lines = G.Lines(100)
local text = {}
for _, l in ipairs(lines) do text[#text + 1] = plain(l.text) end
local all = table.concat(text, "\n")
check(all:find("Given by\nGiver - Elwynn Forest (42.0, 65.0)", 1, true), "giver with spot")
check(all:find("Kill: Defias - Westfall (50.0, 50.0)", 1, true), "kill target: the spawn in your zone")
check(all:find("Loot Red Cloth from:\n   Bandit - Westfall (60.0, 60.0)\n   Smite - The Deadmines", 1, true),
  "loot sources, yours first, one inside an instance")
check(all:find("Turn in to\nEnder - Redridge Mountains (30.0, 40.0)", 1, true), "turn-in")
local clickable = 0
for _, l in ipairs(lines) do if l.spot then clickable = clickable + 1 end end
check(clickable == 4, "lines with a map spot are clickable: " .. clickable)
check(G.Lines(999) == nil, "unknown quest: nothing")

-- Quest Tracker: the zones a quest takes you to.
assert(H.loadAddon(addons, "MyForeverSuite_QuestTracker"), "tracker loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local T = ns.modules.QuestTracker.internal
local zones = T.questZones(100, false)
check(zones and zones[1429] and zones[1436] and not zones[1433], "working: its zone and where its work is")
zones = T.questZones(100, true)
check(zones and zones[1433] and zones[1429] and not zones[1436], "complete: its zone and the turn-in's")
check(T.questZones(999, false) == nil, "unknown quest: no say")
local tracker = ns.modules.QuestTracker
check(tracker.defaults.textScale == 100, "text size defaults to 100%")
local found
for _, o in ipairs(tracker.options) do if o.key == "textScale" then found = o end end
check(found and found.min == 60 and found.max == 150 and ns.L[ "QUESTTRACKER_TEXT_SIZE" ] ~= nil, "text size option")

print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
