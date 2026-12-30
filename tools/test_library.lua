-- Checks of Library Books: each book's state (handed in, in the log, to find), its spot from
-- QuestieDB, the sort order, the milestones and the map pins.
-- Usage: luajit test_library.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
UnitFactionGroup = function() return "Horde" end
local done = { [78124] = true, [78127] = true }
local log = { [78142] = 3 }
C_QuestLog = {
  IsQuestFlaggedCompleted = function(id) return done[id] == true end,
  GetLogIndexForQuestID = function(id) return log[id] end,
  GetTitleForQuestID = function() return nil end,
}
C_Map = { GetMapInfo = function(id) return { name = id == 1 and "Durotar" or "Zone" .. id } end }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local Q = ns.QuestieDB
Q.IsReady = function() return true end
Q.Quest = function(id) return { name = "Book " .. id } end
Q.Object = function(id)
  if id == 409496 then return { name = "Obj", spawns = { { uiMapID = 1, x = 0.5, y = 0.25 } } } end
  if id == 409501 then return { name = "Obj", instances = { 33 } } end
  return { name = "Obj", spawns = { { uiMapID = 2, x = 0.1, y = 0.2 } } }
end
local NPCS = { [211022] = "Owen Thadd", [211033] = "Garion Wendell", [7825] = "Oran Snakewrithe", [5497] = "Jennea Cannon" }
Q.Npc = function(id) return { name = NPCS[id], spawns = { { uiMapID = 90, x = 0.7, y = 0.4 } } } end
local waypoints = {}
ns.WorldMap.SetWaypoint = function(map, x, y, text) waypoints[#waypoints + 1] = { map, x, y, text } end
assert(H.loadAddon(addons, "MyForeverSuite_Library"), "library load")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.Library
check(M ~= nil, "module registered")
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
local seen = {}
for _, b in ipairs(I.BOOKS) do
  check(not seen[b[1]], "book quest " .. b[1] .. " listed once")
  seen[b[1]] = true
end
check(#I.BOOKS >= 31, "all books listed: " .. #I.BOOKS)
local a = I.Book(I.BOOKS[1])
check(a.state == "done", "handed in book is done")
check(a.spot and a.spot.map == 1 and a.spot.x == 0.5, "spot from the book object")
check(a.zone == "Durotar", "zone name from the map")
check(a.name == "Book 78124", "name from QuestieDB")
local b = I.Book(I.BOOKS[2])
check(b.spot == nil and b.zone == ns.L.LIBRARY_IN_DUNGEON, "dungeon book says so")
local c = I.Book(I.BOOKS[3])
check(c.state == "log", "book in the log")
check(I.Book(I.BOOKS[4]).state == "find", "other book to find")
local list, count = I.Books()
check(count == 2, "two handed in")
check(list[1].quest == 78142, "books in the log come first")
check(list[#list].state == "done", "handed in books come last")
local ms = I.Milestones(10)
check(ms[1].books == 10 and ms[1].ready, "10 books milestone ready at 10")
check(not ms[2].ready, "20 books milestone not ready at 10")
check(ms[4].books == nil and not ms[4].ready, "Research Access has no count")
local name, spot = I.Librarian()
check(name == "Owen Thadd" and spot.uiMapID == 90, "Horde librarian")
UnitFactionGroup = function() return "Alliance" end
check(I.Librarian() == "Garion Wendell", "Alliance librarian")
I.Waypoint({ map = 1, x = 0.5, y = 0.25 }, "Book")
check(#waypoints == 1 and waypoints[1][1] == 1, "waypoint set")
I.Waypoint(nil, "none")
check(#waypoints == 1, "no waypoint without a spot")
-- the route: nearest book on your continent, then the next when you pick one up
CreateVector2D = function(x, y) return { x = x, y = y } end
C_Map.GetWorldPosFromMapPos = function(map, v) return map == 1 and 1 or 2, { x = v.x * 1000, y = v.y * 1000 } end
ns.WorldMap.PlayerPosition = function() return 1, 0.5, 0.3 end
local printed = {}
ns.Print = function(text) printed[#printed + 1] = text end
UnitFactionGroup = function() return "Horde" end
-- only book 78124 lies on map 1 in this fake data, and it's handed in: so the nearest is elsewhere
local n = I.Nearest()
check(n ~= nil and n.state == "find" and n.spot.map == 2, "nearest book to find")
done[78124] = nil
n = I.Nearest()
check(n and n.quest == 78124, "a book on your continent comes first")
waypoints = {}
ns.WorldMap.SetWaypoint = function(map, x, y, text) waypoints[#waypoints + 1] = { map, x, y, text } end
I.ToggleRoute()
check(I.routing and #waypoints == 1 and waypoints[1][4] == n.name, "route sets the first waypoint")
log[78124] = 5
I.RouteNext()
check(#waypoints == 2 and waypoints[2][4] ~= n.name, "picking a book up moves on")
check(I.IsBook(78124) and not I.IsBook(1), "book quests known")
for _, e in ipairs(I.BOOKS) do done[e[1]] = true end
I.RouteNext()
check(not I.routing and waypoints[#waypoints][4] == "Owen Thadd", "route ends at the librarian")
-- pins: only on zone maps
Enum = Enum or {}
Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4 }
local filled = {}
local layer = setmetatable({ zonesOnly = true, fill = function(map) filled[#filled + 1] = map end,
  provider = { GetMap = function() return { GetMapID = function() return 12 end } end },
  pins = {}, count = 0 }, { __index = getmetatable(ns.MapPins.New(function() end)).__index })
C_Map.GetMapInfo = function(id) return { mapType = id == 12 and 2 or 3, name = "x" } end
layer.Release = function() end
pcall(layer.Draw, layer)
check(#filled == 0, "no book pins on a continent map")
-- the second set and the books not on Forever
done = { [84395] = true }
log = {}
local _, first, sets = I.Books()
local n1, n2, unconfirmed = 0, 0, 0
for _, e in ipairs(I.BOOKS) do
  if e.unconfirmed then unconfirmed = unconfirmed + 1 elseif e.set == 2 then n2 = n2 + 1 else n1 = n1 + 1 end
end
check(n2 == 8 and unconfirmed == 2, "8 second-set books, 2 unconfirmed")
check(sets[1].total == n1 and sets[2].total == 8, "totals leave the unconfirmed books out: " .. sets[1].total)
check(first == 0 and sets[2].done == 1, "second-set book counts in its own set")
done[79096] = true
local _, first2 = I.Books()
check(first2 == 0, "an unconfirmed book never counts")
done[79096] = nil
local b2 = I.Book({ 84396, 463206, set = 2 })
check(b2.set == 2 and b2.quest == 84396, "second-set book reads")
log[84396] = 2
b2 = I.Book({ 84396, 463206, set = 2 })
UnitFactionGroup = function() return "Horde" end
check(I.StateText(b2):find("Oran Snakewrithe", 1, true) ~= nil, "second-set book goes to Oran Snakewrithe")
check(I.Librarian(2) == "Oran Snakewrithe", "Horde second librarian")
UnitFactionGroup = function() return "Alliance" end
check(I.Librarian(2) == "Jennea Cannon", "Alliance second librarian")
local found
for _, m in ipairs(I.Milestones(0, 8)) do
  if m.quest == 84394 then found = m end
  if m.quest == 82208 then check(m.rewards and #m.rewards == 3, "25-book rewards listed") end
end
check(found and found.set == 2 and not found.ready, "Greater Friend of the Library (84394) is the second set's")
for _, e in ipairs(I.BOOKS) do
  if e.unconfirmed then
    done[e[1]] = nil; log[e[1]] = nil
  end
end
for _, e in ipairs(I.BOOKS) do if not e.unconfirmed then done[e[1]] = true end end
check(I.Nearest() == nil, "the route skips books not on Forever")
C_Item = { GetItemNameByID = function(id) return id == 277203 and "Scholarly Pendant" or nil end,
  RequestLoadItemDataByID = function() end }
check(I.ItemName(277203) == "Scholarly Pendant" and I.ItemName(1) == "#1", "reward names from the game")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))

os.exit(fails == 0 and 0 or 1)
