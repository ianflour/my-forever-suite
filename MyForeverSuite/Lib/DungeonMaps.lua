local _, ns = ...
local type, pcall, rawget, ipairs, pairs = type, pcall, rawget, ipairs, pairs
local GetTime = GetTime
local min, CreateFrame, hooksecurefunc = math.min, CreateFrame, hooksecurefunc
local L = ns.L
local DungeonMaps = {}
ns.DungeonMaps = DungeonMaps
local function global(name)
return rawget(_G, name)
end
local ART_PATH = "Interface\\WorldMap\\"
local ART = {}
for key, art in pairs(ns.Data.dungeonArt) do
local instance = ns.Data.instances[key]
if instance then
ART[instance[1]] = art
end
end
local COLUMNS, ROWS, TILE = 4, 3, 256
local LAST_WIDTH, LAST_HEIGHT = 234, 156
local MAP_WIDTH = TILE * (COLUMNS - 1) + LAST_WIDTH
local MAP_HEIGHT = TILE * (ROWS - 1) + LAST_HEIGHT
local inClient = {}
local function artOf(instanceID)
local art = instanceID and ART[instanceID]
local fileID = art and global("GetFileIDFromPath")
if not fileID then
return nil
end
if inClient[instanceID] == nil then
local first = art.wings and art.wings[1].floors[1] or art[1]
local ok, id = pcall(fileID, ART_PATH .. first .. "1")
inClient[instanceID] = ok and type(id) == "number" and id > 0
end
return inClient[instanceID] and art or nil
end
local function floorsOf(instanceID, wingKey)
local art = artOf(instanceID)
if not (art and art.wings) then
return art
end
for _, one in ipairs(art.wings) do
if not wingKey or one.key == wingKey then
return one.floors
end
end
end
local VIEW_LEVEL = 9000
local view
local shown
local function layout()
local width, height = view:GetSize()
local scale = min(width / MAP_WIDTH, height / MAP_HEIGHT)
if not (scale > 0) then
return
end
local left = (width - MAP_WIDTH * scale) / 2
local top = (height - MAP_HEIGHT * scale) / 2
for i, tile in ipairs(view.tiles) do
local column, row = (i - 1) % COLUMNS, (i - 1 - (i - 1) % COLUMNS) / COLUMNS
local w = column == COLUMNS - 1 and LAST_WIDTH or TILE
local h = row == ROWS - 1 and LAST_HEIGHT or TILE
tile:SetSize(w * scale, h * scale)
tile:SetTexCoord(0, w / TILE, 0, h / TILE)
tile:ClearAllPoints()
tile:SetPoint("TOPLEFT", view, "TOPLEFT", left + column * TILE * scale, -(top + row * TILE * scale))
end
end
local function draw()
local floors, floor = shown.floors, shown.floor
for i, tile in ipairs(view.tiles) do
tile:SetTexture(ART_PATH .. floors[floor] .. i)
end
view.previous:SetShown(#floors > 1 and not view.pad)
view.next:SetShown(#floors > 1)
end
local areaLabel
local function fadeAreaLabel(hide)
if areaLabel == nil then
areaLabel = false
local map = ns.WorldMap.Get()
for provider in pairs(map and map.dataProviders or {}) do
if type(provider) == "table" and provider.OnSetAreaLabel and provider.Label then
areaLabel = provider.Label
break
end
end
end
if areaLabel then
areaLabel:SetAlpha(hide and 0 or 1)
end
end
local function close()
shown = nil
fadeAreaLabel(false)
if view then
view:Hide()
end
end
local function onMouseUp(_, button)
if shown and button == "RightButton" then
close()
end
end
local function turn(step)
return function(_, button)
if not shown then
return
end
if button == "RightButton" then
close()
return
end
shown.floor = (shown.floor - 1 + step) % #shown.floors + 1
draw()
end
end
local function textButton(text, point, x, onClick)
local button = CreateFrame("Button", nil, view)
button:SetNormalFontObject("GameFontHighlight")
button:SetHighlightFontObject("GameFontNormal")
button:SetText(text)
local label = button:GetFontString()
button:SetSize(label:GetStringWidth() + 16, label:GetStringHeight() + 12)
button:SetPoint(point, view, point, x, 16)
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:SetScript("OnClick", onClick)
return button
end
local function build(map)
local canvas = map.ScrollContainer
view = CreateFrame("Frame", nil, canvas)
view:SetAllPoints(canvas)
view:SetFrameLevel(VIEW_LEVEL)
view:Hide()
view:EnableMouse(true)
view:EnableMouseWheel(true)
view:SetScript("OnMouseUp", onMouseUp)
view:SetScript("OnMouseWheel", function() end)
view:SetScript("OnSizeChanged", layout)
view:SetScript("OnHide", close)
local back = view:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints(view)
back:SetColorTexture(0, 0, 0, 1)
view.tiles = {}
for i = 1, COLUMNS * ROWS do
view.tiles[i] = view:CreateTexture(nil, "ARTWORK")
end
view.previous = textButton(L.DUNGEONMAPS_PREVIOUS, "BOTTOMLEFT", 24, turn(-1))
view.next = textButton(L.DUNGEONMAPS_NEXT, "BOTTOMRIGHT", -24, turn(1))
if map.OnMapChanged then
hooksecurefunc(map, "OnMapChanged", function()
if shown and shown.at == GetTime() then
return
end
close()
end)
end
local Gamepad = ns.Gamepad
if Gamepad.On() then
if map.SmartNavigationCloseHandler == nil then
map.SmartNavigationCloseHandler = function()
if shown then
close()
return true
end
return false
end
end
local stick = Gamepad.BUTTON.RIGHT_STICK
local press = Gamepad.Press(stick, true)
view:SetScript("OnShow", function()
press:Reset(true)
end)
view:SetScript("OnUpdate", function()
if press:Fired() and shown and #shown.floors > 1 then
shown.floor = shown.floor % #shown.floors + 1
draw()
end
end)
view.next:SetText(L.DUNGEONMAPS_NEXT_PAD:format(Gamepad.Label(stick)))
view.next:SetWidth(view.next:GetFontString():GetStringWidth() + 16)
view.pad = true
end
end
function DungeonMaps.Shown()
return shown ~= nil
end
local function show(floors)
local map = ns.WorldMap.Get()
if not (map and map.ScrollContainer and map:IsShown()) then
return false
end
if not view then
build(map)
end
shown = { floors = floors, floor = 1, at = GetTime() }
draw()
view:Show()
fadeAreaLabel(true)
layout()
return true
end
local function journal()
local shared = global("ForeverDungeonJournal_NS")
if type(shared) == "table" and type(shared.OpenDungeonMap) == "function"
and type(shared.DungeonFromInstanceName) == "function" and type(shared.DUNGEON_MAPS) == "table"
and type(global("ForeverDungeonJournal_Toggle")) == "function" then
return shared
end
end
local function journalKey(shared, name)
local ok, key = pcall(shared.DungeonFromInstanceName, name)
if ok and key ~= nil and shared.DUNGEON_MAPS[key] then
return key
end
end
local function journalCan(name)
local shared = journal()
return shared ~= nil and type(name) == "string" and journalKey(shared, name) ~= nil
end
function DungeonMaps.Has()
return global("GetFileIDFromPath") ~= nil or journal() ~= nil
end
function DungeonMaps.Can(name, instanceID)
return artOf(instanceID) ~= nil or journalCan(name)
end
function DungeonMaps.Wings(instanceID)
local art = artOf(instanceID)
if not (art and art.wings) then
return nil
end
local wings = {}
for i, one in ipairs(art.wings) do
wings[i] = { key = one.key, name = one.name }
end
return wings
end
function DungeonMaps.HasJournal()
return journal() ~= nil
end
function DungeonMaps.InJournal(name)
return journalCan(name)
end
local function openJournal(name)
if InCombatLockdown() or not journalCan(name) then
return false
end
local shared = journal()
local key = journalKey(shared, name)
local window = global("ForeverDungeonJournalFrame")
local open = type(window) == "table" and window.IsShown and window:IsShown()
if not open and not pcall(global("ForeverDungeonJournal_Toggle")) then
return false
end
return (pcall(shared.OpenDungeonMap, key))
end
function DungeonMaps.Open(name, instanceID, wingKey, journalFirst)
if journalFirst and openJournal(name) then
return true
end
local floors = floorsOf(instanceID, wingKey)
if floors and show(floors) then
return true
end
return not journalFirst and openJournal(name)
end
