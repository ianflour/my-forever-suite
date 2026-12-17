local _, ns = ...
local GetTime = GetTime
local abs, floor, ipairs, pairs, sort, type = math.abs, math.floor, ipairs, pairs, table.sort, type
local match, tonumber, tostring = string.match, tonumber, tostring
local Taxi = {}
ns.Taxi = Taxi
Taxi.SPEED = 30
Taxi.ROUTES = {}
Taxi.SHORTCUTS = {}
function Taxi.RouteYards(from, to)
local routes = Taxi.ROUTES[from]
return routes and routes[to] or nil
end
function Taxi.FlightEstimate(hops)
if type(hops) ~= "table" or #hops < 2 then
return nil
end
local yards = 0
for i = 2, #hops do
local leg = Taxi.RouteYards(hops[i - 1], hops[i])
if not leg then
return nil
end
yards = yards + leg
if i > 2 then
local stop = Taxi.SHORTCUTS[hops[i - 1]]
local from = stop and stop[hops[i - 2]]
yards = yards - (from and from[hops[i]] or 0)
end
end
if yards <= 0 then
return nil
end
return floor(yards / Taxi.SPEED + 0.5), #hops == 2
end
local RESUME_SLACK, RESUME_LONGEST = 60, 1800
function Taxi.ResumeElapsed(at, total, now)
if type(at) ~= "number" or type(now) ~= "number" then
return nil
end
local elapsed = now - at
local longest = type(total) == "number" and total * 1.5 + RESUME_SLACK or RESUME_LONGEST
if elapsed < 0 or elapsed > longest then
return nil
end
return elapsed
end
local function median(list)
sort(list)
local n = #list
if n % 2 == 1 then
return list[(n + 1) / 2]
end
return (list[n / 2] + list[n / 2 + 1]) / 2
end
function Taxi.CheckEstimates(times)
local errors, speeds = {}, {}
local worst, worstRoute
for route, seconds in pairs(times or {}) do
local from, to = match(tostring(route), "^(%d+)>(%d+)$")
local yards = from and Taxi.RouteYards(tonumber(from), tonumber(to))
if yards and type(seconds) == "number" and seconds > 0 then
local off = (yards / Taxi.SPEED - seconds) / seconds * 100
errors[#errors + 1] = off
speeds[#speeds + 1] = yards / seconds
if not worst or abs(off) > abs(worst) or (abs(off) == abs(worst) and route < worstRoute) then
worst, worstRoute = off, route
end
end
end
if #errors == 0 then
return nil
end
return { count = #errors, median = median(errors), worst = worst, worstRoute = worstRoute,
speed = median(speeds) }
end
local nodes, mapID, readAt = {}, nil, nil
function Taxi.Nodes()
local now = GetTime()
if readAt == now then
return nodes, mapID
end
nodes, mapID, readAt = {}, nil, now
if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and GetTaxiMapID then
mapID = GetTaxiMapID()
nodes = mapID and C_TaxiMap.GetAllTaxiNodes(mapID) or nodes
end
return nodes, mapID
end

-- Flight masters QuestieDB knows, so taxi nodes the client lists but WoW Forever has no flight
-- master at can be left off maps. Built a few NPCs at a time once QuestieDB is ready.
-- Taxi.Served(mapID, node) is true when a flight master stands within REACH yards of the node,
-- false when none does, and nil while the list is still being built (or QuestieDB is missing).
local REACH = 80
local masters, mastersReady, mastersStarted
local servedCache = {}
local mastersWaiting = {}
local function worldOf(mapID, x, y)
if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then
return nil
end
local ok, continent, world = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
if ok and continent and world then
local wx, wy = world:GetXY()
return continent, wx, wy
end
end
local function mastersDone()
mastersReady = true
servedCache = {}
for fn in pairs(mastersWaiting) do
mastersWaiting[fn] = nil
fn()
end
end
local function indexMasters(ids, position, flag)
if InCombatLockdown and InCombatLockdown() then
C_Timer.After(1, function()
indexMasters(ids, position, flag)
end)
return
end
local QuestieDB = ns.QuestieDB
local started = debugprofilestop()
repeat
local last = math.min(position + 199, #ids)
for i = position, last do
if QuestieDB.HasFlag(QuestieDB.NpcFlags(ids[i]), flag) then
local npc = QuestieDB.Npc(ids[i])
for _, spawn in ipairs(npc and npc.spawns or {}) do
local continent, wx, wy = worldOf(spawn.uiMapID, spawn.x, spawn.y)
if continent then
masters[#masters + 1] = { continent, wx, wy }
end
end
end
end
position = last + 1
until position > #ids or debugprofilestop() - started >= 4
if position > #ids then
mastersDone()
else
C_Timer.After(0, function()
indexMasters(ids, position, flag)
end)
end
end
local function startMasters()
if mastersStarted then
return
end
local QuestieDB = ns.QuestieDB
if not (QuestieDB and QuestieDB.IsAvailable and QuestieDB.IsAvailable()) then
return
end
mastersStarted = true
QuestieDB.OnReady(function()
local flag = QuestieDB.NpcFlag("FLIGHT_MASTER")
if not flag then
masters = nil
return
end
masters = {}
indexMasters(QuestieDB.Ids("Npc"), 1, flag)
end)
end
-- Calls fn once the flight master list is built (right away when it already is).
function Taxi.WhenMasters(fn)
startMasters()
if mastersReady then
fn()
elseif mastersStarted then
mastersWaiting[fn] = true
end
end
function Taxi.Served(mapID, node)
startMasters()
if not (mastersReady and masters) then
return nil
end
local position = node and node.position
if not position then
return false
end
local key = node.nodeID and ("n" .. node.nodeID) or (mapID .. ":" .. position.x .. ":" .. position.y)
local known = servedCache[key]
if known ~= nil then
return known
end
known = false
local continent, x, y = worldOf(mapID, position.x, position.y)
if continent then
for _, spot in ipairs(masters) do
if spot[1] == continent then
local dx, dy = spot[2] - x, spot[3] - y
if dx * dx + dy * dy <= REACH * REACH then
known = true
break
end
end
end
else
known = true
end
servedCache[key] = known
return known
end
