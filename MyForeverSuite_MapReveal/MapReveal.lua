local _, ns = ...
local ipairs, pairs, type, tonumber, ceil, floor, sort = ipairs, pairs, type, tonumber, math.ceil, math.floor, table.sort
local gmatch, format = string.gmatch, string.format
local C_Map, C_MapExplorationInfo, Enum = C_Map, C_MapExplorationInfo, Enum
local InCombatLockdown, debugprofilestop, pcall = InCombatLockdown, debugprofilestop, pcall
local L = ns.L
local QuestieDB, WorldMap = ns.QuestieDB, ns.WorldMap
local module = ns.NewModule("MapReveal", L.MAPREVEAL_DESC, {
enabled = false,
reveal = true,
tint = "blue",
levels = true,
})
module.title = L.MAPREVEAL_TITLE
module.category = "map"
module.added = "1.12.0"
module.options = {
{ key = "reveal", name = L.MAPREVEAL_REVEAL, description = L.MAPREVEAL_REVEAL_DESC },
{ key = "tint", name = L.MAPREVEAL_TINT, description = L.MAPREVEAL_TINT_DESC, requires = "reveal",
choices = {
{ "none", L.MAPREVEAL_TINT_NONE },
{ "dim", L.MAPREVEAL_TINT_DIM },
{ "blue", L.MAPREVEAL_TINT_BLUE },
},
},
{ key = "levels", name = L.MAPREVEAL_LEVELS, description = L.MAPREVEAL_LEVELS_DESC },
}
local TINTS = { none = { 1, 1, 1 }, dim = { 0.5, 0.5, 0.5 }, blue = { 0.45, 0.65, 1 } }
local TILE = 256
-- Unexplored areas: the client's overlay art for every area of a map (Overlays.lua, by map art),
-- drawn wherever the game didn't draw it because the area isn't explored yet.
local parsed = {}
local function overlaysOf(art)
local list = parsed[art]
if list == nil then
list = false
local raw = art and ns.MapOverlays and ns.MapOverlays[art]
if raw then
list = {}
for _, text in ipairs(raw) do
local w, h, x, y, files = text:match("^(%d+):(%d+):(%d+):(%d+):(.+)$")
if files then
local ids = {}
for id in gmatch(files, "%d+") do
ids[#ids + 1] = tonumber(id)
end
list[#list + 1] = { tonumber(w), tonumber(h), tonumber(x), tonumber(y), ids }
end
end
end
parsed[art] = list
end
return list or nil
end
local function fileSize(pixels)
local size = 16
while size < pixels do
size = size * 2
end
return size
end
local drawn = {}
local spare = {}
local function clear(pin)
local list = drawn[pin]
if not list then
return
end
for i = #list, 1, -1 do
local texture = list[i]
texture:Hide()
texture:ClearAllPoints()
spare[#spare + 1] = texture
list[i] = nil
end
end
local function texture(pin)
local tex = spare[#spare]
if tex then
spare[#spare] = nil
tex:SetParent(pin)
else
tex = pin:CreateTexture(nil, "ARTWORK", nil, -1)
end
local list = drawn[pin] or {}
drawn[pin] = list
list[#list + 1] = tex
return tex
end
local function draw(pin)
clear(pin)
local db = module.db
if not (module.enabled and db.reveal) then
return
end
local map = pin.GetMap and pin:GetMap()
local mapID = map and map:GetMapID()
local art = mapID and C_Map.GetMapArtID and C_Map.GetMapArtID(mapID)
local overlays = overlaysOf(art)
if not overlays then
return
end
local seen = {}
local explored = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures
for _, info in ipairs(explored and explored(mapID) or {}) do
seen[info.offsetX .. ":" .. info.offsetY] = true
end
local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(mapID)
local layer = layers and layers[1]
local tileW, tileH = layer and layer.tileWidth or TILE, layer and layer.tileHeight or TILE
local tint = TINTS[db.tint] or TINTS.none
for _, overlay in ipairs(overlays) do
local width, height, left, top, files = overlay[1], overlay[2], overlay[3], overlay[4], overlay[5]
local cols, rows = ceil(width / tileW), ceil(height / tileH)
if not seen[left .. ":" .. top] and cols * rows == #files then
for row = 1, rows do
local pixelH = row < rows and tileH or (height - tileH * (rows - 1))
local fileH = row < rows and tileH or fileSize(pixelH)
for col = 1, cols do
local pixelW = col < cols and tileW or (width - tileW * (cols - 1))
local fileW = col < cols and tileW or fileSize(pixelW)
local tex = texture(pin)
tex:SetSize(pixelW, pixelH)
tex:SetTexCoord(0, pixelW / fileW, 0, pixelH / fileH)
tex:SetPoint("TOPLEFT", pin, "TOPLEFT", left + tileW * (col - 1), -(top + tileH * (row - 1)))
tex:SetTexture(files[(row - 1) * cols + col], nil, nil, "TRILINEAR")
tex:SetVertexColor(tint[1], tint[2], tint[3])
tex:Show()
end
end
end
end
end
local TEMPLATE = "MapExplorationPinTemplate"
local hookedPins = {}
local function eachPin(fn)
local map = WorldMap.Get()
if not (map and map.EnumeratePinsByTemplate) then
return
end
for pin in map:EnumeratePinsByTemplate(TEMPLATE) do
fn(pin)
end
end
local function hookPin(pin)
if hookedPins[pin] then
return
end
hookedPins[pin] = true
if pin.RefreshOverlays then
hooksecurefunc(pin, "RefreshOverlays", draw)
end
if pin.OnReleased then
hooksecurefunc(pin, "OnReleased", clear)
end
draw(pin)
end
local function onAcquire(_, template)
if template == TEMPLATE then
eachPin(hookPin)
end
end
local function redraw()
eachPin(function(pin)
if hookedPins[pin] then
draw(pin)
else
hookPin(pin)
end
end)
end
-- Zone levels: the client's own range when it has one, else worked out from the levels of the
-- monsters QuestieDB places in the zone (the middle 80% of them).
local levels = { byMap = {}, ready = false }
local timer = ns.Frames.Timer(module)
local function finishLevels(found)
for map, list in pairs(found) do
if #list >= 8 then
sort(list)
local low, high = list[floor(#list * 0.1) + 1], list[ceil(#list * 0.9)]
levels.byMap[map] = { low, high }
end
end
levels.ready = true
end
local function scanLevels(ids, position, found)
if not module.enabled then
return
end
if InCombatLockdown() then
timer:Start(1, function()
scanLevels(ids, position, found)
end)
return
end
local started = debugprofilestop()
repeat
local last = position + 199
if last > #ids then
last = #ids
end
for i = position, last do
local id = ids[i]
local rank = QuestieDB.Field("Npc", id, "rank")
local friendly = QuestieDB.Field("Npc", id, "friendlyToFaction")
local low, high = QuestieDB.Field("Npc", id, "minLevel"), QuestieDB.Field("Npc", id, "maxLevel")
local zone = QuestieDB.Field("Npc", id, "zoneID")
if (rank == nil or rank == 0) and friendly == nil and type(low) == "number" and low > 1
and type(zone) == "number" and zone > 0 then
local map = QuestieDB.UiMapID(zone)
if map then
found[map] = found[map] or {}
local list = found[map]
list[#list + 1] = floor(((low + (type(high) == "number" and high or low)) / 2) + 0.5)
end
end
end
position = last + 1
until position > #ids or debugprofilestop() - started >= 4
if position > #ids then
finishLevels(found)
else
timer:Start(0, function()
scanLevels(ids, position, found)
end)
end
end
local function startLevels()
if levels.ready or levels.started or not (module.enabled and module.db.levels) then
return
end
levels.started = true
scanLevels(QuestieDB.Ids("Npc"), 1, {})
end
local function levelsOf(mapID)
if C_Map.GetMapLevels then
local ok, low, high = pcall(C_Map.GetMapLevels, mapID)
if ok and type(low) == "number" and type(high) == "number" and low > 0 and high >= low then
return low, high
end
end
local known = levels.byMap[mapID]
if known then
return known[1], known[2]
end
end
local function levelText(low, high)
local text = low == high and tostring(low) or format(L.MAPREVEAL_RANGE, low, high)
local color = ns.Colors.LevelRange(low, high)
return color and ns.Colors.Text(color, text) or text
end
local labelFrame
local function findLabel(map)
if labelFrame ~= nil then
return labelFrame
end
labelFrame = false
for provider in pairs(map.dataProviders or {}) do
local frame = type(provider) == "table" and provider.Label
if type(frame) == "table" and frame.SetLabel and frame.EvaluateLabels then
labelFrame = frame
break
end
end
return labelFrame
end
local function onLabelUpdate(frame)
if not (module.enabled and module.db.levels) then
return
end
local map = WorldMap.Get()
local types = _G.MAP_AREA_LABEL_TYPE
if not (map and types and types.AREA_NAME and map.IsCanvasMouseFocus and map:IsCanvasMouseFocus()) then
return
end
local mapID = map:GetMapID()
local x, y = map:GetNormalizedCursorPosition()
local info = mapID and x and C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(mapID, x, y)
if not (info and info.mapID ~= mapID and info.name) then
return
end
local low, high = levelsOf(info.mapID)
if not low then
return
end
frame:SetLabel(types.AREA_NAME, info.name .. " (" .. levelText(low, high) .. ")")
frame:EvaluateLabels()
end
local labelHooked = false
local function hookLabel(map)
local frame = findLabel(map)
if frame and not labelHooked then
labelHooked = true
frame:HookScript("OnUpdate", onLabelUpdate)
end
end
function module:OnEnable()
ns.MapPins.OnAcquire(onAcquire)
WorldMap.WhenLoaded(function(map)
hookLabel(map)
redraw()
end)
if self.db.levels then
QuestieDB.OnReady(startLevels)
end
end
function module:OnDisable()
QuestieDB.Cancel(startLevels)
timer:Cancel()
if not levels.ready then
levels.byMap, levels.started = {}, nil
end
eachPin(clear)
end
function module:OnOptionChanged(key)
if key == "levels" and self.db.levels then
QuestieDB.OnReady(startLevels)
end
redraw()
end
