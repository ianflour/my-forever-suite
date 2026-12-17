local _, ns = ...
local ipairs, pairs, select, setmetatable, hooksecurefunc = ipairs, pairs, select, setmetatable, hooksecurefunc
local CreateFrame, InCombatLockdown = CreateFrame, InCombatLockdown
local C_Map, GameTooltip = C_Map, GameTooltip
local CreateVector2D = CreateVector2D
local L = ns.L
local MapPins = {}
ns.MapPins = MapPins
local WorldMap = ns.WorldMap
local worldMap = WorldMap.Get
local function withExtra(option, extra)
for key, value in pairs(extra or {}) do
option[key] = value
end
return option
end
function MapPins.SizeOption(key, section, extra)
return withExtra({
key = key, name = L.MAPPINS_SIZE, description = L.MAPPINS_SIZE_DESC, section = section,
min = 50, max = 200, step = 10, format = "%d%%",
}, extra)
end
function MapPins.OpacityOption(key, section, extra)
return withExtra({
key = key, name = L.MAPPINS_OPACITY, description = L.MAPPINS_OPACITY_DESC, section = section,
min = 10, max = 100, step = 5, format = "%d%%",
}, extra)
end
function MapPins.ContinentOption(key, section, extra)
return withExtra({
key = key, name = L.MAPPINS_CONTINENTS, description = L.MAPPINS_CONTINENTS_DESC,
section = section,
}, extra)
end
function MapPins.Atlas(...)
return ns.Frames.FirstAtlas(...) or (select(select("#", ...), ...))
end
local rects = {}
function MapPins.Translate(fromMap, toMap, x, y)
local key = fromMap * 100000 + toMap
local rect = rects[key]
if rect == nil then
rect = false
if C_Map and C_Map.GetMapRectOnMap then
local left, right, top, bottom = C_Map.GetMapRectOnMap(fromMap, toMap)
if left and right > left and bottom > top then
rect = { left, right, top, bottom }
end
end
rects[key] = rect
end
local tx, ty
if rect then
tx, ty = rect[1] + (rect[2] - rect[1]) * x, rect[3] + (rect[4] - rect[3]) * y
elseif C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
local continent, world = C_Map.GetWorldPosFromMapPos(fromMap, CreateVector2D(x, y))
if continent and world then
local _, position = C_Map.GetMapPosFromWorldPos(continent, world, toMap)
if position then
tx, ty = position:GetXY()
end
end
end
if tx and tx >= 0 and tx <= 1 and ty >= 0 and ty <= 1 then
return tx, ty
end
end
local seamless = true
local REACH = 1
function MapPins.SetSeamless(on)
on = on and true or false
if seamless ~= on then
seamless = on
MapPins.RefreshMap()
end
end
local besides = {}
local function mapsBeside(mapID)
local list = besides[mapID]
if list then
return list
end
list = {}
besides[mapID] = list
local types = Enum.UIMapType
local top, info = mapID, C_Map.GetMapInfo(mapID)
if not (types and info and info.mapType > types.Continent and C_Map.GetMapChildrenInfo) then
return list
end
local parent = info.parentMapID and C_Map.GetMapInfo(info.parentMapID)
while parent and parent.mapType > types.Continent do
top = parent.mapID
parent = parent.parentMapID and C_Map.GetMapInfo(parent.parentMapID)
end
if not (parent and parent.mapType == types.Continent) then
return list
end
for _, child in ipairs(C_Map.GetMapChildrenInfo(parent.mapID, nil, false) or {}) do
if child.mapID ~= mapID then
list[#list + 1] = child.mapID
end
end
return list
end
local IsShiftKeyDown, IsControlKeyDown = IsShiftKeyDown, IsControlKeyDown
local function hints(info)
local Note, Gamepad = ns.MapTooltip.Hint, ns.Gamepad
local pad = Gamepad.On()
local list = {}
if info.click and info.clickHint then
list[#list + 1] = Note(Gamepad.Hint(info.clickHint))
end
if (info.waypoint or info.ctrlClick) and not pad then
list[#list + 1] = Note(ns.L.MAPPINS_HINT_WAYPOINT)
end
if info.shiftClick and info.shiftHint then
list[#list + 1] = Note(Gamepad.Hint(info.shiftHint, Gamepad.BUTTON.RIGHT_STICK))
end
return list
end
local function showTooltip(pin)
local info = pin.info
local lines = info.lines
if type(lines) == "function" then
lines = lines(info)
end
if ns.Keys.Detail() then
local all = {}
for _, line in ipairs(lines or {}) do
all[#all + 1] = line
end
for _, line in ipairs(hints(info)) do
all[#all + 1] = line
end
lines = all
end
ns.MapTooltip.Show(pin, info.title, lines, info.kind)
end
local function takesClick(info)
if info.click then
return true
end
if (info.ctrlClick or info.waypoint) and IsControlKeyDown() then
return true
end
return info.shiftClick ~= nil and IsShiftKeyDown()
end
local function setMouse(frame, method, value, later)
if InCombatLockdown() and frame:IsProtected() then
if later then
ns.AfterCombat(function() frame[method](frame, value) end)
end
return
end
frame[method](frame, value)
end
local function watchKeys(pin)
if pin.SetMouseClickEnabled then
setMouse(pin, "SetMouseClickEnabled", takesClick(pin.info))
end
local shift = IsShiftKeyDown() and true or false
if shift ~= pin.shiftWas then
local first = pin.shiftWas == nil
pin.shiftWas = shift
if not first and GameTooltip:IsOwned(pin) then
showTooltip(pin)
end
end
end
local function onMouseUp(pin, button)
local info = pin.info
if not info then
return
end
if IsControlKeyDown() and (info.ctrlClick or info.waypoint) then
if button ~= "LeftButton" then
return
end
if info.ctrlClick then
info.ctrlClick(pin)
elseif pin.mapID then
local title = info.title
if type(title) == "table" then
title = title[1]
end
ns.WorldMap.SetWaypoint(pin.mapID, pin.mapX, pin.mapY, title)
end
elseif IsShiftKeyDown() and info.shiftClick then
info.shiftClick(pin, button)
elseif info.click and button == "LeftButton" then
info.click(pin, button)
end
end
local function onEnter(pin)
showTooltip(pin)
if not pin.info.hollow then
pin.highlight:Show()
end
watchKeys(pin)
pin:SetScript("OnUpdate", watchKeys)
end
local function onLeave(pin)
if GameTooltip:IsOwned(pin) then
GameTooltip:Hide()
end
pin.highlight:Hide()
pin:SetScript("OnUpdate", nil)
pin.shiftWas = nil
if pin.SetMouseClickEnabled then
setMouse(pin, "SetMouseClickEnabled", false, true)
end
end
local function newPin(canvas)
local pin = CreateFrame("Frame", nil, canvas)
pin.ringAbove = true
pin.texture = pin:CreateTexture(nil, "ARTWORK")
pin.texture:SetAllPoints()
pin.highlight = pin:CreateTexture(nil, "OVERLAY")
pin.highlight:SetAllPoints()
pin.highlight:SetBlendMode("ADD")
pin.highlight:SetAlpha(0.5)
pin.highlight:Hide()
if pin.SetMouseMotionEnabled and pin.SetMouseClickEnabled then
setMouse(pin, "SetMouseMotionEnabled", true, true)
setMouse(pin, "SetMouseClickEnabled", false, true)
else
setMouse(pin, "EnableMouse", true, true)
end
pin:SetScript("OnEnter", onEnter)
pin:SetScript("OnLeave", onLeave)
pin:SetScript("OnMouseUp", onMouseUp)
return pin
end
local function place(pin, map)
local canvas = map:GetCanvas()
local scale = map.GetCanvasScale and map:GetCanvasScale() or 1
local size = pin.info.size / (scale > 0 and scale or 1)
pin:SetSize(size, size)
if pin.info.ring then
ns.MinimapPins.PlaceRing(pin.ring, pin, size)
end
pin:ClearAllPoints()
pin:SetPoint("CENTER", canvas, "TOPLEFT", canvas:GetWidth() * pin.x,
-canvas:GetHeight() * pin.y)
end
local acquireHooks = {}
local hooked = false
local function hookAcquire(map)
if hooked then
return
end
hooked = true
hooksecurefunc(map, "AcquirePin", function(self, template, ...)
for _, fn in ipairs(acquireHooks) do
fn(self, template, ...)
end
end)
end
function MapPins.OnAcquire(fn)
for _, known in ipairs(acquireHooks) do
if known == fn then
return
end
end
acquireHooks[#acquireHooks + 1] = fn
WorldMap.WhenLoaded(hookAcquire)
end
local refreshWaiting = false
function MapPins.RefreshMap()
if InCombatLockdown() then
if not refreshWaiting then
refreshWaiting = true
ns.AfterCombat(function()
refreshWaiting = false
MapPins.RefreshMap()
end)
end
return
end
local map = worldMap()
if map and map:IsShown() and map.RefreshAllDataProviders then
map:RefreshAllDataProviders()
end
end
local Layer = {}
Layer.__index = Layer
local padPin
function Layer:Release()
for i = 1, self.count do
local pin = self.pins[i]
if GameTooltip:IsOwned(pin) then
GameTooltip:Hide()
end
if pin == padPin then
padPin = nil
onLeave(pin)
end
pin:Hide()
pin.info = nil
end
self.count = 0
end
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local TRIM = 0.08
function MapPins.SetArt(pin, info)
local texture, highlight = pin.texture, pin.highlight
if info.atlas then
texture:SetAtlas(info.atlas)
if highlight then
highlight:SetAtlas(info.atlas)
end
else
local trim = info.trim and TRIM or 0
texture:SetTexture(info.texture)
texture:SetTexCoord(trim, 1 - trim, trim, 1 - trim)
if highlight then
highlight:SetTexture(info.texture)
highlight:SetTexCoord(trim, 1 - trim, trim, 1 - trim)
end
end
local round = info.round and true or false
if round ~= (pin.round or false) then
if not pin.mask then
pin.mask = pin:CreateMaskTexture()
pin.mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
pin.mask:SetAllPoints(texture)
end
if round then
texture:AddMaskTexture(pin.mask)
if highlight then
highlight:AddMaskTexture(pin.mask)
end
else
texture:RemoveMaskTexture(pin.mask)
if highlight then
highlight:RemoveMaskTexture(pin.mask)
end
end
pin.round = round
end
if info.rotation or pin.rotated then
texture:SetRotation(info.rotation or 0)
if highlight then
highlight:SetRotation(info.rotation or 0)
end
pin.rotated = info.rotation ~= nil
end
local color = info.color
texture:SetVertexColor(color and color[1] or 1, color and color[2] or 1, color and color[3] or 1)
texture:SetDesaturated(info.desaturated or false)
texture:SetShown(not info.hollow)
pin:SetAlpha(info.alpha or 1)
if info.ring then
if not pin.ring then
local holder = pin
if pin.ringAbove then
holder = CreateFrame("Frame", nil, pin)
holder:SetAllPoints(pin)
setMouse(holder, "EnableMouse", false, true)
holder:SetFrameLevel(pin:GetFrameLevel() + 1)
pin.ringFrame = holder
end
pin.ring = ns.MinimapPins.NewRing(holder)
end
pin.ring:Show()
elseif pin.ring then
pin.ring:Hide()
end
end
function Layer:Add(map, x, y, info, fromMap, fromX, fromY)
self.count = self.count + 1
local pin = self.pins[self.count]
if not pin then
pin = newPin(map:GetCanvas())
self.pins[self.count] = pin
end
pin.x, pin.y, pin.info = x, y, info
pin.mapID, pin.mapX, pin.mapY = fromMap or map:GetMapID(), fromX or x, fromY or y
MapPins.SetArt(pin, info)
local manager = map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
if manager then
local level = manager:GetValidFrameLevel("PIN_FRAME_LEVEL_DUNGEON_ENTRANCE")
pin:SetFrameLevel(info.below and level > 1 and level - 1 or level)
if pin.ringFrame then
pin.ringFrame:SetFrameLevel(pin:GetFrameLevel() + 1)
end
end
place(pin, map)
pin:Show()
end
function Layer:Draw()
self:Release()
local map = self.provider:GetMap()
local mapID = map and map:GetMapID()
if not mapID then
return
end
if self.zonesOnly then
local info, types = C_Map.GetMapInfo(mapID), Enum.UIMapType
if not (info and types and info.mapType >= types.Zone) then
return
end
end
self.fill(mapID, function(x, y, info)
self:Add(map, x, y, info)
end)
if not (seamless and WorldMap.Stitched()) then
return
end
for _, beside in ipairs(mapsBeside(mapID)) do
self.fill(beside, function(x, y, info)
local hx, hy = WorldMap.OnStitched(beside, mapID, x, y)
if hx and hx > -REACH and hx < 1 + REACH and hy > -REACH and hy < 1 + REACH then
self:Add(map, hx, hy, info, beside, x, y)
end
end)
end
end
function Layer:Place()
local map = self.provider:GetMap()
if not map then
return
end
for i = 1, self.count do
place(self.pins[i], map)
end
end
local function newProvider(layer)
return WorldMap.NewProvider({
RemoveAllData = function() layer:Release() end,
RefreshAllData = function() layer:Draw() end,
OnCanvasScaleChanged = function() layer:Place() end,
OnCanvasSizeChanged = function() layer:Place() end,
})
end
local layers = {}
local PAD_INTERVAL = 0.05
local PAD_REACH = 6
local padWatcher, padElapsed = nil, 0
local function screenCenter(frame)
local x, y = frame:GetCenter()
if not x then
return nil
end
local scale = frame:GetEffectiveScale()
return x * scale, y * scale
end
local function padLeave()
if padPin then
local pin = padPin
padPin = nil
pin:SetScript("OnUpdate", nil)
if pin.info then
onLeave(pin)
end
end
end
local padSecond
local function padLook(_, elapsed)
if padSecond:Fired() then
local info = padPin and padPin.info
if info and info.shiftClick then
info.shiftClick(padPin, "RightButton")
end
end
padElapsed = padElapsed + elapsed
if padElapsed < PAD_INTERVAL then
return
end
padElapsed = 0
local cursor = _G.SoftCursor
local cx, cy
local map = padWatcher:GetParent()
local focused = not map.IsCanvasGamepadFocus or map:IsCanvasGamepadFocus()
if focused and ns.DungeonMaps and ns.DungeonMaps.Shown() then
focused = false
end
if focused and cursor and cursor:IsShown() then
cx, cy = screenCenter(cursor)
end
local best, bestDistance
if cx then
for _, layer in ipairs(layers) do
for i = 1, layer.count do
local pin = layer.pins[i]
local px, py = screenCenter(pin)
if px and pin:IsVisible() then
local dx, dy = px - cx, py - cy
local distance = dx * dx + dy * dy
local reach = pin:GetWidth() * pin:GetEffectiveScale() / 2 + PAD_REACH
if distance <= reach * reach and (not bestDistance or distance < bestDistance) then
best, bestDistance = pin, distance
end
end
end
end
end
if best ~= padPin then
padLeave()
if best then
padPin = best
onEnter(best)
end
end
end
local function padWatch(map)
if padWatcher or not map or not ns.Gamepad.On() then
return
end
padSecond = ns.Gamepad.Press(ns.Gamepad.BUTTON.RIGHT_STICK)
padWatcher = CreateFrame("Frame", nil, map)
padWatcher:SetScript("OnShow", function(self)
padElapsed = 0
self:SetScript("OnUpdate", ns.Gamepad.On() and _G.SoftCursor and padLook or nil)
end)
padWatcher:SetScript("OnHide", padLeave)
if map.ClickHoveredPins then
hooksecurefunc(map, "ClickHoveredPins", function()
local pin = padPin
local info = pin and pin.info
if info and info.click then
info.click(pin, "LeftButton")
end
end)
end
if map:IsVisible() then
padWatcher:GetScript("OnShow")(padWatcher)
end
end
function Layer:Attach(map)
padWatch(map)
self.provider = self.provider or newProvider(self)
if not self.attached then
self.attached = true
map:AddDataProvider(self.provider)
if map:IsShown() then
self:Draw()
end
end
end
function Layer:Enable()
self.onLoad = self.onLoad or function(map)
self:Attach(map)
end
WorldMap.WhenLoaded(self.onLoad)
end
function Layer:Disable()
if self.onLoad then
WorldMap.Cancel(self.onLoad)
end
if self.attached then
self.attached = false
worldMap():RemoveDataProvider(self.provider)
end
self:Release()
end
function Layer:Refresh()
if self.attached then
self:Draw()
end
end
-- options.zonesOnly: no pins on continent and world maps, only on zones and the maps in them.
function MapPins.New(fill, options)
local layer = setmetatable({ fill = fill, pins = {}, count = 0,
zonesOnly = options and options.zonesOnly or nil }, Layer)
layers[#layers + 1] = layer
return layer
end
