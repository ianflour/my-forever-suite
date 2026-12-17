local _, ns = ...
local pairs = pairs
local C_Map = C_Map
local module = ns.modules.GatheringMap
local internal = module.internal
local MapPins = ns.MapPins
local MAP_PIXELS = 14
local CONTINENT = 0.75
local continents = {}
local function continentOf(zone)
local found = continents[zone]
if found == nil then
found = false
for id, info in ns.WorldMap.Up(zone) do
if ns.WorldMap.IsContinent(info) then
found = id
end
end
continents[zone] = found
end
return found
end
local infos = setmetatable({}, { __mode = "k" })
local function ctrlClick(pin)
local info = pin.info
if info and info.node then
ns.WorldMap.SetWaypoint(info.zone, info.node.x, info.node.y, info.node.name)
end
end
local function shiftClick(pin, button)
local info = pin.info
if info and info.node and button == "RightButton" then
internal.Forget(info.zone, info.node)
end
end
local function linesFor(info)
return internal.TooltipLines(info.node)
end
local function infoFor(node, size, zone)
local info = infos[node]
if not info then
info = { ctrlClick = ctrlClick, shiftClick = shiftClick, shiftHint = ns.L.GATHERINGMAP_FORGET_HINT }
infos[node] = info
end
info.node, info.zone = node, zone
internal.Look(node, info, "world")
info.size = size
local db = module.db
info.alpha = info.just and select(2, internal.JustLook("world")) or db.mapAlpha / 100
info.title = internal.Title(node)
info.lines = linesFor
return info
end
local function fill(mapID, add)
local db = module.db
local shown = internal.ShownOnWorld
local own = db.nodes[mapID]
if own then
local size = MAP_PIXELS * db.mapSize / 100
for _, node in pairs(own) do
if shown(node) then
add(node.x, node.y, infoFor(node, size, mapID))
end
end
end
if not db.mapContinents then
return
end
local info = C_Map.GetMapInfo(mapID)
if not ns.WorldMap.IsContinent(info) then
return
end
local size = MAP_PIXELS * db.mapSize / 100 * CONTINENT
for zone, list in pairs(db.nodes) do
if zone ~= mapID and continentOf(zone) == mapID then
for _, node in pairs(list) do
if shown(node) then
local x, y = MapPins.Translate(zone, mapID, node.x, node.y)
if x then
add(x, y, infoFor(node, size, zone))
end
end
end
end
end
end
local layer = MapPins.New(fill)
local function apply()
if module.enabled and module.db.worldMap then
layer:Enable()
layer:Refresh()
else
layer:Disable()
end
end
function internal.EnableMap()
apply()
end
function internal.DisableMap()
layer:Disable()
end
internal.OnChanged(function()
if module.enabled then
apply()
end
end)
