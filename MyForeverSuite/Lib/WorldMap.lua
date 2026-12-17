local _, ns = ...
local ipairs, pairs, tonumber, setmetatable = ipairs, pairs, tonumber, setmetatable
local sqrt, atan2, pi = math.sqrt, math.atan2, math.pi
local UnitFactionGroup, CreateFromMixins = UnitFactionGroup, CreateFromMixins
local InCombatLockdown, GetTime = InCombatLockdown, GetTime
local FACTION_ALLIANCE, FACTION_HORDE = FACTION_ALLIANCE, FACTION_HORDE
local WorldMap = {}
ns.WorldMap = WorldMap
local ADDON = "Blizzard_WorldMap"
function WorldMap.Get()
return ns.AddOns.IsLoaded(ADDON) and WorldMapFrame or nil
end
function WorldMap.Stitched()
local api = WorldMap.OpenMap()
if not api then
return false
end
local ok, stitched = pcall(api.IsStitched)
return ok and stitched and true or false
end
function WorldMap.OpenMap()
local api = _G.OpenMapAPI
if type(api) == "table" and api.major == 1 and type(api.IsStitched) == "function" then
return api
end
end
function WorldMap.OnStitched(fromMap, hostMap, x, y)
local api = WorldMap.OpenMap()
if not (api and type(api.WorldFromMap) == "function" and type(api.MapFromWorld) == "function") then
return nil
end
local ok, u, v = pcall(api.WorldFromMap, fromMap, x, y)
if not (ok and u and v) then
return nil
end
local hx, hy
ok, hx, hy = pcall(api.MapFromWorld, hostMap, u, v)
if ok and hx and hy then
return hx, hy
end
end
function WorldMap.Show(mapID)
if not (WorldMap.Get() and mapID and C_Map and C_Map.OpenWorldMap) or InCombatLockdown() then
return false
end
C_Map.OpenWorldMap(mapID)
return true
end
local waiting = {}
function WorldMap.WhenLoaded(fn)
local map = WorldMap.Get()
if map then
fn(map)
return
end
waiting[fn] = waiting[fn] or function()
waiting[fn] = nil
if WorldMapFrame then
fn(WorldMapFrame)
end
end
ns.AddOns.WhenLoaded(ADDON, waiting[fn])
end
function WorldMap.Cancel(fn)
if waiting[fn] then
ns.AddOns.Cancel(ADDON, waiting[fn])
waiting[fn] = nil
end
end
function WorldMap.NewProvider(handlers)
local provider = CreateFromMixins(MapCanvasDataProviderMixin)
for name, fn in pairs(handlers) do
provider[name] = fn
end
return provider
end
function WorldMap.IsContinent(info, cosmic)
local types = Enum and Enum.UIMapType
if not (info and types) then
return false
end
local kind = info.mapType
return kind == types.Continent or kind == types.World or (cosmic and kind == types.Cosmic) or false
end
function WorldMap.Up(mapID)
local continent = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
local done = false
return function()
if done or not mapID or mapID == 0 then
return nil
end
local current = mapID
local info = C_Map.GetMapInfo(current)
if not info or (info.mapType and info.mapType <= continent) then
done = true
else
mapID = info.parentMapID
end
return current, info
end
end
local zoneOf = {}
function WorldMap.Zone(mapID)
local key = ns.IsNumber(mapID) and mapID or nil
local known = key and zoneOf[key]
if known ~= nil then
return known or nil
end
local zone = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
local found, sure = nil, true
for id, info in WorldMap.Up(mapID) do
if not info then
sure = false
break
elseif info.mapType == zone then
found = id
break
end
end
if key and sure then
zoneOf[key] = found or false
end
return found
end
function WorldMap.Root(mapID)
local info = mapID and C_Map.GetMapInfo(mapID)
while info and info.parentMapID and info.parentMapID ~= 0 do
local parent = C_Map.GetMapInfo(info.parentMapID)
if not parent then
break
end
info = parent
end
return info and info.mapID or nil
end
local AZEROTH = ns.GameData.Map(947, "Azeroth")
WorldMap.AZEROTH = AZEROTH
local function plain(text)
return (text:lower():gsub("[^%w]", ""))
end
function WorldMap.FindMap(name)
local id = tonumber(name:match("^#(%d+)$"))
if id then
return C_Map.GetMapInfo(id) and id or nil
end
local wanted = plain(name)
if wanted == "" or not C_Map.GetMapChildrenInfo then
return nil
end
local root = WorldMap.Root(C_Map.GetBestMapForUnit("player")) or AZEROTH
local zone = Enum and Enum.UIMapType and Enum.UIMapType.Zone
local exact, other, partial
for _, info in ipairs(C_Map.GetMapChildrenInfo(root, nil, true) or {}) do
local have = plain(info.name or "")
if have == wanted then
if info.mapType == zone then
exact = exact or info.mapID
else
other = other or info.mapID
end
elseif not partial and info.mapType == zone and have:sub(1, #wanted) == wanted then
partial = info.mapID
end
end
return exact or other or partial
end
function WorldMap.CanWaypoint()
return C_Map and C_Map.SetUserWaypoint and C_Map.CanSetUserWaypointOnMap and true or false
end
local note
local SAME_PIN = 0.0001
function WorldMap.WaypointNote(pin)
if not note then
return nil
end
if pin == nil then
pin = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
end
if not (pin and pin.uiMapID == note.mapID and pin.position) then
return nil
end
local x, y = pin.position.x, pin.position.y
if ns.IsNumber(x) and ns.IsNumber(y) and math.abs(x - note.x) < SAME_PIN
and math.abs(y - note.y) < SAME_PIN then
return note.text
end
return nil
end
function WorldMap.SetWaypoint(mapID, x, y, text)
if not WorldMap.CanWaypoint() then
return false, "unavailable"
end
if x < 0 or x > 1 or y < 0 or y > 1 then
return false, "range"
end
if not C_Map.CanSetUserWaypointOnMap(mapID) then
return false, "map"
end
local point
if UiMapPoint and UiMapPoint.CreateFromCoordinates then
point = UiMapPoint.CreateFromCoordinates(mapID, x, y)
else
point = { uiMapID = mapID, position = CreateVector2D(x, y) }
end
note = ns.IsText(text, true) and { mapID = mapID, x = x, y = y, text = text } or nil
C_Map.SetUserWaypoint(point)
if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
C_SuperTrack.SetSuperTrackedUserWaypoint(true)
local isTracked = C_SuperTrack.IsSuperTrackingUserWaypoint
if isTracked and C_Timer and C_Timer.After then
C_Timer.After(0, function()
if C_Map.HasUserWaypoint and ns.IsTrue(C_Map.HasUserWaypoint())
and not ns.IsTrueOrSecret(isTracked()) then
C_SuperTrack.SetSuperTrackedUserWaypoint(true)
end
end)
end
end
return true
end
function WorldMap.MapName(mapID, fallback)
local info = mapID and C_Map.GetMapInfo(mapID)
return info and info.name or fallback
end
local MOVING_EVERY = 0.05
local STILL_EVERY = 0.5
local spots = {}
local function moving()
local speed = GetUnitSpeed and GetUnitSpeed("player")
return not (ns.IsNumber(speed) and speed == 0)
end
function WorldMap.PlayerPosition(mapID)
if not (C_Map and C_Map.GetPlayerMapPosition) then
return nil
end
mapID = mapID or (C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
if not (ns.IsReadable(mapID) and mapID) then
return nil
end
local now = GetTime()
local spot = spots[mapID]
if spot and now - spot.at < (moving() and MOVING_EVERY or STILL_EVERY) and now >= spot.at then
return mapID, spot[1], spot[2]
end
local position = C_Map.GetPlayerMapPosition(mapID, "player")
local x, y = position and position.x, position and position.y
if not (ns.IsReadable(x) and ns.IsReadable(y) and x and y) then
if spot then
spot.at = -1
end
return nil
end
if not spot then
spot = {}
spots[mapID] = spot
end
spot[1], spot[2], spot.at = x, y, now
return mapID, x, y
end
function WorldMap.PlayerZonePosition()
local mapID, x, y = WorldMap.PlayerPosition()
local zone = mapID and WorldMap.Zone(mapID)
if zone and zone ~= mapID then
return WorldMap.PlayerPosition(zone)
end
return mapID, x, y
end
local spot
function WorldMap.Explored(mapID, x, y)
local at = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredAreaIDsAtPosition
local art = at and mapID and C_Map and C_Map.GetMapArtID and C_Map.GetMapArtID(mapID)
local explorable = ns.TableData and ns.TableData.explorableMaps
if not (art and explorable and explorable[art]) then
return true
end
spot = spot or CreateVector2D(0, 0)
spot:SetXY(x, y)
local areas = at(mapID, spot)
return type(areas) == "table" and #areas > 0
end
local sizes = {}
function WorldMap.Size(mapID)
if mapID == nil then
return nil
end
local size = sizes[mapID]
if size == nil then
size = false
local width, height
if C_Map and C_Map.GetMapWorldSize then
width, height = C_Map.GetMapWorldSize(mapID)
end
if ns.IsNumber(width) and ns.IsNumber(height) and width > 0 and height > 0 then
size = { width, height }
end
sizes[mapID] = size
end
if size then
return size[1], size[2]
end
end
function WorldMap.Toward(width, height, fromX, fromY, toX, toY)
local east = (toX - fromX) * width
local south = (toY - fromY) * height
return sqrt(east * east + south * south), atan2(-east, -south) % (2 * pi)
end
function WorldMap.QuestPoint(questID)
if not C_QuestLog then
return nil
end
if C_QuestLog.GetNextWaypoint then
local mapID, x, y = C_QuestLog.GetNextWaypoint(questID)
if mapID and x and y then
return { uiMapID = mapID, position = { x = x, y = y } }
end
end
if not C_QuestLog.GetQuestsOnMap then
return nil
end
for mapID in WorldMap.Up(C_Map.GetBestMapForUnit("player")) do
for _, quest in ipairs(C_QuestLog.GetQuestsOnMap(mapID) or {}) do
if quest.questID == questID and quest.x and quest.y then
return { uiMapID = mapID, position = { x = quest.x, y = quest.y } }
end
end
end
return nil
end
function WorldMap.CorpsePoint()
if not (C_DeathInfo and C_DeathInfo.GetCorpseMapPosition) then
return nil
end
for mapID in WorldMap.Up(C_Map.GetBestMapForUnit("player")) do
local position = C_DeathInfo.GetCorpseMapPosition(mapID)
if position then
return { uiMapID = mapID, position = position }
end
end
return nil
end
local routes = setmetatable({}, { __mode = "k" })
local function route(point)
local steps = {}
local pinMap = point.uiMapID
local continentType = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
local continent, world
if C_Map.GetWorldPosFromMapPos then
continent, world = C_Map.GetWorldPosFromMapPos(pinMap, point.position)
end
for mapID, info in WorldMap.Up(pinMap) do
if not info or (info.mapType and info.mapType < continentType) then
break
end
local target = point.position
if mapID ~= pinMap then
target = nil
if world and C_Map.GetMapPosFromWorldPos then
local _, pos = C_Map.GetMapPosFromWorldPos(continent, world, mapID)
target = pos
end
end
local width, height = WorldMap.Size(mapID)
steps[#steps + 1] = { mapID = mapID, target = target, width = width, height = height }
end
return steps
end
function WorldMap.FromPlayer(point)
if not (point and point.uiMapID and point.position) then
return nil
end
local steps = routes[point]
if not steps then
steps = route(point)
routes[point] = steps
end
for _, step in ipairs(steps) do
local _, px, py = WorldMap.PlayerPosition(step.mapID)
if px then
local target, width, height = step.target, step.width, step.height
if target and width and not (px == 0 and py == 0) then
local tx, ty = target.x, target.y
if ns.IsReadable(tx) and ns.IsReadable(ty) then
return WorldMap.Toward(width, height, px, py, tx, ty)
end
end
end
end
return nil
end
local SIDES = { Alliance = "A", Horde = "H" }
local SIDE_NAMES = { A = FACTION_ALLIANCE, H = FACTION_HORDE }
function WorldMap.PlayerSide()
return SIDES[UnitFactionGroup("player") or ""]
end
function WorldMap.SideName(side)
return SIDE_NAMES[side]
end
local FILTER_TAG = "MENU_WORLD_MAP_TRACKING"
local filters = {}
local filterAdded = false
local function buildFilters(_, root)
local titled = false
for _, filter in ipairs(filters) do
if filter.shown() then
if not titled then
titled = true
root:CreateDivider()
root:CreateTitle(ns.title)
end
filter.build(root)
end
end
end
function WorldMap.AddFilter(order, shown, build)
filters[#filters + 1] = { order = order, shown = shown, build = build }
table.sort(filters, function(a, b)
return a.order < b.order
end)
if not filterAdded and Menu and Menu.ModifyMenu then
filterAdded = true
Menu.ModifyMenu(FILTER_TAG, buildFilters)
end
end
function WorldMap.FilterLayer(root, name, get, set, kinds)
local box = root:CreateCheckbox(name, function()
return get() and true or false
end, function()
set(not get())
end)
for _, kind in ipairs(kinds) do
local entry = box:CreateCheckbox(kind.name, function()
return kind.get() and true or false
end, function()
kind.set(not kind.get())
return MenuResponse and MenuResponse.Refresh or nil
end)
if kind.disabled and entry.SetEnabled then
entry:SetEnabled(false)
if entry.SetTooltip then
entry:SetTooltip(function(tooltip)
GameTooltip_SetTitle(tooltip, kind.name)
GameTooltip_AddNormalLine(tooltip, kind.disabled)
end)
end
end
end
end
WorldMap.COORDS_CVARS = { "worldMapShowPlayerCoords", "worldMapShowCursorCoords" }
local coords
function WorldMap.CoordsPanel()
if coords == nil then
local map = WorldMap.Get()
if not map then
return nil
end
coords = false
for _, frame in ipairs(map.overlayFrames or {}) do
if frame.CursorCoords and frame.PlayerCoords then
coords = frame
break
end
end
end
return coords or nil
end
