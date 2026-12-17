local _, ns = ...
local ipairs, min, unpack = ipairs, math.min, unpack
local C_Map, Enum, InCombatLockdown, debugprofilestop = C_Map, Enum, InCombatLockdown, debugprofilestop
local L = ns.L
local QuestieDB, MapPins, MapTooltip, WorldMap = ns.QuestieDB, ns.MapPins, ns.MapTooltip, ns.WorldMap
local module = ns.NewModule("MapPoints", L.MAPPOINTS_DESC, {
enabled = false,
pins = true,
size = 100,
continents = true,
dungeons = true,
raids = true,
flights = true,
spirits = false,
transports = true,
opposing = false,
})
module.title = L.MAPPOINTS_TITLE
module.category = "map"
module.added = "1.12.0"
local PIXELS = 18
local FALLBACK = "Vehicle-TempleofKotmogu-CyanBall"
local KINDS = {
{ key = "dungeons", name = L.MAPPOINTS_DUNGEONS, desc = L.MAPPOINTS_DUNGEONS_DESC, atlases = { "Dungeon" } },
{ key = "raids", name = L.MAPPOINTS_RAIDS, desc = L.MAPPOINTS_RAIDS_DESC, atlases = { "Raid" } },
{ key = "flights", name = L.MAPPOINTS_FLIGHTS, desc = L.MAPPOINTS_FLIGHTS_DESC,
atlases = { "TaxiNode_Neutral", "FlightMaster" } },
{ key = "spirits", name = L.MAPPOINTS_SPIRITS, desc = L.MAPPOINTS_SPIRITS_DESC,
atlases = { "poi-graveyard-neutral", "Warfronts-BaseMapIcons-Empty-Graveyard" } },
{ key = "transports", name = L.MAPPOINTS_TRANSPORTS, desc = L.MAPPOINTS_TRANSPORTS_DESC,
atlases = { "Taxi_Frame_Gray", "TaxiNode_Continent_Neutral" } },
}
local byKey = {}
for _, kind in ipairs(KINDS) do
byKey[kind.key] = kind
end
local options = {
{ key = "pins", name = L.MAPPOINTS_PINS, description = L.MAPPOINTS_PINS_DESC },
MapPins.SizeOption("size", nil, { requires = "pins" }),
MapPins.ContinentOption("continents", nil, { requires = "pins" }),
}
for _, kind in ipairs(KINDS) do
options[#options + 1] = { key = kind.key, name = kind.name, description = kind.desc, requires = "pins",
section = L.MAPPOINTS_SECTION_SHOW }
end
options[#options + 1] = { key = "opposing", name = L.MAPPOINTS_OPPOSING, description = L.MAPPOINTS_OPPOSING_DESC,
requires = "pins", section = L.MAPPOINTS_SECTION_SHOW }
module.options = options
local function atlasOf(kind)
if not kind.found then
kind.atlases[#kind.atlases + 1] = FALLBACK
kind.found = MapPins.Atlas(unpack(kind.atlases))
end
return kind.found
end
local TRANSPORT_KINDS = {
boat = L.MAPPOINTS_BOAT, zeppelin = L.MAPPOINTS_ZEPPELIN, airship = L.MAPPOINTS_AIRSHIP, tram = L.MAPPOINTS_TRAM,
}
local SIDE_OF = { [1] = "A", [2] = "H" }
-- Transports: both ends of every route, merged by pier, from the suite's transport table.
local piers
local function buildPiers()
piers = {}
local seen = {}
for _, route in ipairs(ns.Data.Transports or {}) do
for _, ends in ipairs({ { route.a, route.b }, { route.b, route.a } }) do
local here, there = ends[1], ends[2]
local map, x, y = here and here[5], here and here[6], here and here[7]
if map and x and y and there then
local key = map .. ":" .. here[1]
local pier = seen[key]
if not pier then
pier = { name = here[1], x = x / 100, y = y / 100, side = SIDE_OF[route.faction], lines = {} }
seen[key] = pier
piers[map] = piers[map] or {}
local list = piers[map]
list[#list + 1] = pier
elseif pier.side ~= SIDE_OF[route.faction] then
pier.side = nil
end
pier.lines[#pier.lines + 1] = MapTooltip.Detail(L.MAPPOINTS_TO:format(TRANSPORT_KINDS[route.kind]
or route.kind, there[1]))
end
end
end
end
-- Spirit healers: the client's graveyard list when it has one, else QuestieDB's spirit healers.
local healers = { byMap = {}, ready = false }
local timer = ns.Frames.Timer(module)
local function indexHealers(ids, position, flag)
if not module.enabled then
return
end
if InCombatLockdown() then
timer:Start(1, function()
indexHealers(ids, position, flag)
end)
return
end
local started = debugprofilestop()
repeat
local last = min(position + 199, #ids)
for i = position, last do
if QuestieDB.HasFlag(QuestieDB.NpcFlags(ids[i]), flag) then
local npc = QuestieDB.Npc(ids[i])
for _, spawn in ipairs(npc and npc.spawns or {}) do
local list = healers.byMap[spawn.uiMapID] or {}
healers.byMap[spawn.uiMapID] = list
list[#list + 1] = { x = spawn.x, y = spawn.y, name = npc.name, side = npc.friendlyTo ~= "AH"
and npc.friendlyTo or nil }
end
end
end
position = last + 1
until position > #ids or debugprofilestop() - started >= 4
if position > #ids then
healers.ready = true
MapPins.RefreshMap()
else
timer:Start(0, function()
indexHealers(ids, position, flag)
end)
end
end
local function clientGraveyards()
local api = C_DeathInfo and C_DeathInfo.GetGraveyardsForMap
return api and api or nil
end
local function startHealers()
if healers.ready or healers.started or clientGraveyards() or not module.enabled then
return
end
local flag = QuestieDB.NpcFlag("SPIRIT_HEALER")
if not flag then
return
end
healers.started = true
indexHealers(QuestieDB.Ids("Npc"), 1, flag)
end
-- Dungeon and raid entrances, by map.
local entrances
local function buildEntrances()
entrances = {}
for _, dungeon in ipairs(QuestieDB.Dungeons()) do
local instance = ns.Instances.ByName(dungeon.name)
for _, spot in ipairs(dungeon.spots) do
local list = entrances[spot.uiMapID] or {}
entrances[spot.uiMapID] = list
list[#list + 1] = { x = spot.x, y = spot.y, name = dungeon.name, instance = instance,
raid = instance and instance[5] and true or false }
end
end
end
local function mapsFor(mapID, db)
local maps = { mapID }
local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
local types = Enum.UIMapType
if info and types and info.mapType == types.Continent and (db.continents or WorldMap.Stitched())
and C_Map.GetMapChildrenInfo then
for _, child in ipairs(C_Map.GetMapChildrenInfo(mapID, nil, true) or {}) do
maps[#maps + 1] = child.mapID
end
end
return maps
end
local function shownSide(side, db, mine)
return db.opposing or not side or side == mine
end
local function fill(mapID, add)
local db = module.db
local mine = WorldMap.PlayerSide()
local size = PIXELS * db.size / 100
local function put(zone, x, y, kind, info)
if zone ~= mapID then
x, y = MapPins.Translate(zone, mapID, x, y)
end
if x then
info.atlas, info.size, info.waypoint = info.atlas or atlasOf(kind), size, true
info.kind = info.kind or kind.name
add(x, y, info)
end
end
for _, zone in ipairs(mapsFor(mapID, db)) do
if db.dungeons or db.raids then
if not entrances and QuestieDB.IsReady() then
buildEntrances()
end
for _, spot in ipairs(entrances and entrances[zone] or {}) do
local kind = spot.raid and byKey.raids or byKey.dungeons
if db[kind.key] then
put(zone, spot.x, spot.y, kind, {
title = spot.instance and ns.Instances.Name(spot.instance) or spot.name,
lines = spot.instance and { MapTooltip.Detail(ns.Instances.Levels(spot.instance)) } or nil,
})
end
end
end
if db.transports then
if not piers then
buildPiers()
end
for _, pier in ipairs(piers[zone] or {}) do
if shownSide(pier.side, db, mine) then
put(zone, pier.x, pier.y, byKey.transports, { title = pier.name, lines = pier.lines })
end
end
end
end
-- Flight masters and graveyards come per map from the client, continent maps included.
local factions = Enum and Enum.FlightPathFaction
if db.flights and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap then
for _, node in ipairs(C_TaxiMap.GetTaxiNodesForMap(mapID) or {}) do
local side = factions and (node.faction == factions.Horde and "H" or node.faction == factions.Alliance and "A")
or nil
local position = node.position
if position and shownSide(side, db, mine) and ns.Taxi.Served(mapID, node) ~= false then
local atlas = node.atlasName and ns.Frames.HasAtlas(node.atlasName) and node.atlasName or nil
put(mapID, position.x, position.y, byKey.flights, { title = node.name, atlas = atlas,
lines = side and { MapTooltip.Side(side) } or nil })
end
end
end
if db.spirits then
local graveyards = clientGraveyards()
if graveyards then
for _, grave in ipairs(graveyards(mapID) or {}) do
local position = grave.position
if position then
put(mapID, position.x, position.y, byKey.spirits, { title = grave.name or byKey.spirits.name })
end
end
else
for _, zone in ipairs(mapsFor(mapID, db)) do
for _, spot in ipairs(healers.byMap[zone] or {}) do
if shownSide(spot.side, db, mine) then
put(zone, spot.x, spot.y, byKey.spirits, { title = spot.name or byKey.spirits.name })
end
end
end
end
end
end
local layer
local function apply()
if not layer then
return
end
if module.enabled and module.db.pins then
if module.db.spirits then
QuestieDB.OnReady(startHealers)
end
layer:Enable()
layer:Refresh()
else
layer:Disable()
end
end
local MENU_KINDS = {}
for i, kind in ipairs(KINDS) do
MENU_KINDS[i] = {
name = kind.name,
get = function()
return module.db[kind.key]
end,
set = function(on)
ns.SetOption(module.name, kind.key, on)
end,
}
end
WorldMap.AddFilter(5, function()
return module.enabled and true or false
end, function(root)
WorldMap.FilterLayer(root, L.MAPPOINTS_TITLE, function()
return module.db.pins
end, function(on)
ns.SetOption(module.name, "pins", on)
end, MENU_KINDS)
end)
local function ready()
entrances = nil
apply()
end
function module:OnEnable()
layer = layer or MapPins.New(fill)
apply()
QuestieDB.OnReady(ready)
ns.Taxi.WhenMasters(function()
if module.enabled then
MapPins.RefreshMap()
end
end)
end
function module:OnDisable()
QuestieDB.Cancel(ready)
QuestieDB.Cancel(startHealers)
timer:Cancel()
if not healers.ready then
healers.byMap, healers.started = {}, nil
end
if layer then
layer:Disable()
end
end
function module:OnOptionChanged()
apply()
end
