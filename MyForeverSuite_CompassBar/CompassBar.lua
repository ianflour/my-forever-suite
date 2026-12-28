local _, ns = ...
local ipairs, format, floor, abs, min, max, deg, rad, pi, wipe, sort =
ipairs, string.format, math.floor, math.abs, math.min, math.max, math.deg, math.rad, math.pi,
wipe, table.sort
local _G, CreateFrame, UIParent, GetTime, GetPlayerFacing = _G, CreateFrame, UIParent, GetTime, GetPlayerFacing
local UnitIsGhost, UnitOnTaxi, InCombatLockdown = UnitIsGhost, UnitOnTaxi, InCombatLockdown
local C_Map, C_QuestLog = C_Map, C_QuestLog
local L = ns.L
local WorldMap, Text, MapTooltip = ns.WorldMap, ns.Text, ns.MapTooltip
local readable = ns.IsReadable
local module = ns.NewModule("CompassBar", L.COMPASSBAR_DESC, {
enabled = false,
x = 0,
y = 366,
scale = 100,
width = 600,
height = 24,
fov = 180,
letters = "all",
ticks = "dots",
numbers = true,
heading = false,
background = "frame",
opacity = 100,
quests = "selected",
pin = true,
corpse = true,
group = true,
flights = false,
gathering = false,
rares = false,
markerSize = 16,
maxDistance = 500,
distanceText = "selected",
names = false,
edgeArrows = true,
combat = "show",
hideEmpty = false,
hideTaxi = true,
outline = "default",
smooth = false,
})
module.title = L.COMPASSBAR_TITLE
module.category = "map"
module.added = "1.5.0"
module.quickToggle = "world"
local PIXELS = L.ICONMARK_PIXELS
module.options = {
{ key = "width", name = L.COMPASSBAR_WIDTH, description = L.COMPASSBAR_WIDTH_DESC, editMode = true,
min = 300, max = 1200, step = 20, format = PIXELS },
{ key = "height", name = L.COMPASSBAR_HEIGHT, description = L.COMPASSBAR_HEIGHT_DESC,
editMode = true, min = 16, max = 48, step = 2, format = PIXELS },
{ key = "quests", name = L.COMPASSBAR_QUESTS, description = L.COMPASSBAR_QUESTS_DESC,
section = L.COMPASSBAR_SECTION_MARKERS, choices = {
{ "selected", L.COMPASSBAR_QUESTS_SELECTED },
{ "all", L.COMPASSBAR_QUESTS_ALL },
{ "off", L.COMPASSBAR_OFF },
} },
{ key = "pin", name = L.COMPASSBAR_PIN, description = L.COMPASSBAR_PIN_DESC,
section = L.COMPASSBAR_SECTION_MARKERS },
{ key = "corpse", name = L.COMPASSBAR_CORPSE, description = L.COMPASSBAR_CORPSE_DESC,
section = L.COMPASSBAR_SECTION_MARKERS },
{ key = "group", name = L.COMPASSBAR_GROUP, description = L.COMPASSBAR_GROUP_DESC,
section = L.COMPASSBAR_SECTION_MARKERS },
{ key = "flights", name = L.COMPASSBAR_FLIGHTS, description = L.COMPASSBAR_FLIGHTS_DESC,
section = L.COMPASSBAR_SECTION_MARKERS },
{ key = "gathering", name = L.COMPASSBAR_GATHERING, description = L.COMPASSBAR_GATHERING_DESC,
section = L.COMPASSBAR_SECTION_MARKERS,
available = function() return ns.Providers.Get("gatheringNodes") ~= nil end,
needs = L.SETTINGS_NEEDS_MODULE:format(L.GATHERINGMAP_TITLE) },
{ key = "rares", name = L.COMPASSBAR_RARES, description = L.COMPASSBAR_RARES_DESC,
section = L.COMPASSBAR_SECTION_MARKERS,
available = function() return C_VignetteInfo ~= nil and C_VignetteInfo.GetVignettes ~= nil end,
needs = L.SETTINGS_NEEDS_CLIENT },
{ key = "markerSize", name = L.COMPASSBAR_MARKER_SIZE, description = L.COMPASSBAR_MARKER_SIZE_DESC,
section = L.COMPASSBAR_SECTION_TEXT, min = 12, max = 24, step = 2, format = PIXELS },
{ key = "distanceText", name = L.COMPASSBAR_DISTANCE_TEXT, description = L.COMPASSBAR_DISTANCE_TEXT_DESC,
section = L.COMPASSBAR_SECTION_TEXT, choices = {
{ "selected", L.COMPASSBAR_DISTANCE_SELECTED },
{ "all", L.COMPASSBAR_DISTANCE_ALL },
{ "off", L.COMPASSBAR_OFF },
} },
{ key = "names", name = L.COMPASSBAR_NAMES, description = L.COMPASSBAR_NAMES_DESC,
section = L.COMPASSBAR_SECTION_TEXT },
{ key = "edgeArrows", name = L.COMPASSBAR_EDGE_ARROWS, description = L.COMPASSBAR_EDGE_ARROWS_DESC,
section = L.COMPASSBAR_SECTION_TEXT },
{ key = "maxDistance", name = L.COMPASSBAR_MAX_DISTANCE, description = L.COMPASSBAR_MAX_DISTANCE_DESC,
section = L.COMPASSBAR_SECTION_DISTANCE, min = 100, max = 2000, step = 50,
format = L.SLIDER_YARDS },
{ key = "combat", name = L.COMPASSBAR_COMBAT, description = L.COMPASSBAR_COMBAT_DESC,
section = L.COMPASSBAR_SECTION_SHOW, choices = {
{ "show", L.COMPASSBAR_COMBAT_SHOW },
{ "hide", L.COMPASSBAR_COMBAT_HIDE },
} },
{ key = "hideEmpty", name = L.COMPASSBAR_HIDE_EMPTY, description = L.COMPASSBAR_HIDE_EMPTY_DESC,
section = L.COMPASSBAR_SECTION_SHOW },
{ key = "hideTaxi", name = L.COMPASSBAR_HIDE_TAXI, description = L.COMPASSBAR_HIDE_TAXI_DESC,
section = L.COMPASSBAR_SECTION_SHOW },
{ key = "fov", name = L.COMPASSBAR_FOV, description = L.COMPASSBAR_FOV_DESC, section = L.COMPASSBAR_SECTION_BAR,
min = 90, max = 360, step = 15, format = L.COMPASSBAR_DEGREES },
{ key = "letters", name = L.COMPASSBAR_LETTERS, description = L.COMPASSBAR_LETTERS_DESC,
section = L.COMPASSBAR_SECTION_BAR, choices = {
{ "all", L.COMPASSBAR_LETTERS_ALL },
{ "cardinal", L.COMPASSBAR_LETTERS_CARDINAL },
{ "off", L.COMPASSBAR_OFF },
} },
{ key = "ticks", name = L.COMPASSBAR_TICKS, description = L.COMPASSBAR_TICKS_DESC,
section = L.COMPASSBAR_SECTION_BAR, choices = {
{ "dots", L.COMPASSBAR_TICKS_DOTS },
{ "lines", L.COMPASSBAR_TICKS_LINES },
{ "off", L.COMPASSBAR_OFF },
} },
{ key = "numbers", name = L.COMPASSBAR_NUMBERS, description = L.COMPASSBAR_NUMBERS_DESC,
section = L.COMPASSBAR_SECTION_BAR },
ns.Fonts.OutlineOption("outline", L.COMPASSBAR_SECTION_BAR, { added = "1.10.0" }),
ns.Fonts.SmoothOption("smooth", L.COMPASSBAR_SECTION_BAR, { added = "1.10.0" }),
{ key = "heading", name = L.COMPASSBAR_HEADING, description = L.COMPASSBAR_HEADING_DESC,
section = L.COMPASSBAR_SECTION_BAR },
{ key = "background", name = L.COMPASSBAR_BACKGROUND, description = L.COMPASSBAR_BACKGROUND_DESC,
section = L.COMPASSBAR_SECTION_BAR, choices = {
{ "shade", L.COMPASSBAR_BACKGROUND_SHADE },
{ "frame", L.COMPASSBAR_BACKGROUND_FRAME },
{ "none", L.COMPASSBAR_BACKGROUND_NONE },
} },
{ key = "opacity", name = L.COMPASSBAR_OPACITY, description = L.COMPASSBAR_OPACITY_DESC,
section = L.COMPASSBAR_SECTION_BAR, min = 10, max = 100, step = 5, format = "%d%%" },
}
module.notice = {
text = L.COMPASSBAR_NOTICE,
description = L.COMPASSBAR_NOTICE_DESC,
}
local INTERVAL = 0
local LOOK_INTERVAL = 1
local STEP = 5
local MOST = 60
local NEAR = 1.5
local function art(atlases, texture)
for _, atlas in ipairs(atlases) do
if ns.Frames.HasAtlas(atlas) then
return { atlas = atlas }
end
end
return { texture = texture }
end
local ART
local function artOf(kind)
if not ART then
ART = {
quest = art({ "QuestNormal" }, "Interface\\GossipFrame\\AvailableQuestIcon"),
turnin = art({ "QuestTurnin" }, "Interface\\GossipFrame\\ActiveQuestIcon"),
pin = art({ "Waypoint-MapPin-Tracked", "Waypoint-MapPin-Untracked" },
"Interface\\Minimap\\MiniMap-QuestArrow"),
corpse = art({ "poi-graveyard-neutral" }, "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"),
flight = art({ "TaxiNode_Neutral", "FlightMaster" }, "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"),
rare = art({ "VignetteKill" }, "Interface\\Icons\\INV_Misc_Head_Dragon_01"),
dot = { texture = "Interface\\Buttons\\WHITE8X8", round = true },
arrow = art({ "Navigation-Tracked-Arrow" }, "Interface\\Minimap\\MiniMap-QuestArrow"),
}
end
return ART[kind]
end
local NODE_COLORS = {
herb = { 0.35, 0.85, 0.35 },
ore = { 0.95, 0.6, 0.25 },
treasure = { 1, 0.82, 0 },
fish = { 0.35, 0.65, 1 },
}
local LETTERS = {
[0] = L.COMPASSBAR_N, [45] = L.COMPASSBAR_NE, [90] = L.COMPASSBAR_E, [135] = L.COMPASSBAR_SE,
[180] = L.COMPASSBAR_S, [225] = L.COMPASSBAR_SW, [270] = L.COMPASSBAR_W, [315] = L.COMPASSBAR_NW,
}
local function wrap(a)
return (a + 180) % 360 - 180
end
local bar, content, strip, layer, notch, headingText, watcher
local backdrop = {}
local marks = {}
local fontStrings, textures = {}, {}
local function newBar()
bar = CreateFrame("Frame", nil, UIParent)
bar:SetFrameStrata("LOW")
content = CreateFrame("Frame", nil, bar)
content:SetAllPoints()
strip = CreateFrame("Frame", nil, content)
strip:SetAllPoints()
if strip.SetClipsChildren then
strip:SetClipsChildren(true)
end
layer = CreateFrame("Frame", nil, content)
layer:SetAllPoints()
layer:SetFrameLevel(strip:GetFrameLevel() + 2)
notch = layer:CreateTexture(nil, "OVERLAY")
notch:SetColorTexture(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, 0.85)
notch:SetPoint("TOP", bar, "TOP")
notch:SetWidth(2)
headingText = layer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headingText:SetPoint("TOP", bar, "BOTTOM", 0, -3)
bar:Hide()
end
local function paintBackground()
local kind = module.db.background
if kind == "shade" and not backdrop.middle then
local alpha = 0.55
local function part()
local t = content:CreateTexture(nil, "BACKGROUND")
t:SetColorTexture(0, 0, 0, alpha)
return t
end
backdrop.left, backdrop.middle, backdrop.right = part(), part(), part()
elseif kind == "frame" and not backdrop.box then
backdrop.box = ns.Frames.TooltipBox(content)
backdrop.box:SetPoint("TOPLEFT", -3, 3)
backdrop.box:SetPoint("BOTTOMRIGHT", 3, -3)
backdrop.box:SetFrameLevel(max(0, strip:GetFrameLevel() - 1))
end
if backdrop.middle then
local edge = floor(bar:GetWidth() * 0.18)
backdrop.left:ClearAllPoints()
backdrop.left:SetPoint("TOPLEFT")
backdrop.left:SetPoint("BOTTOMLEFT")
backdrop.left:SetWidth(edge)
backdrop.right:ClearAllPoints()
backdrop.right:SetPoint("TOPRIGHT")
backdrop.right:SetPoint("BOTTOMRIGHT")
backdrop.right:SetWidth(edge)
backdrop.middle:ClearAllPoints()
backdrop.middle:SetPoint("TOPLEFT", backdrop.left, "TOPRIGHT")
backdrop.middle:SetPoint("BOTTOMRIGHT", backdrop.right, "BOTTOMLEFT")
for _, key in ipairs({ "left", "middle", "right" }) do
backdrop[key]:SetShown(kind == "shade")
end
end
if backdrop.box then
backdrop.box:SetShown(kind == "frame")
end
end
local function fontOf(template)
local font = _G[template]
local path = font and font:GetFont()
return path or STANDARD_TEXT_FONT
end
local labelBase
local function labelSize()
if not labelBase then
local font = _G.GameFontNormalSmall
local size
if font then
size = select(2, font:GetFont())
end
labelBase = size or 10
end
return floor(labelBase * module.db.markerSize / 16 + 0.5)
end
local function setLabelFont(text, template, size)
local font = _G[template]
local path, flags, _
if font then
path, _, flags = font:GetFont()
end
local db = module.db
text:SetFont(path or STANDARD_TEXT_FONT, size, ns.Fonts.Flags(flags, db.outline, db.smooth))
end
-- The heading, width and field of view the marks were last placed for: standing still (or only
-- walking straight), they stay where they are instead of being re-anchored on every frame.
local marksAt, marksWidth, marksFov
local function build()
local db = module.db
marksAt = nil
for _, mark in ipairs(marks) do
mark.region:Hide()
end
wipe(marks)
local usedFonts, usedTextures = 0, 0
local function fontString(template, size)
usedFonts = usedFonts + 1
local text = fontStrings[usedFonts]
if not text then
text = strip:CreateFontString(nil, "ARTWORK")
fontStrings[usedFonts] = text
end
text:SetFont(fontOf(template), size, ns.Fonts.Flags("OUTLINE", db.outline, db.smooth))
return text
end
local function texture()
usedTextures = usedTextures + 1
local t = textures[usedTextures]
if not t then
t = strip:CreateTexture(nil, "ARTWORK")
textures[usedTextures] = t
end
return t
end
local height = db.height
for angle = 0, 360 - STEP, STEP do
local cardinal, between = angle % 90 == 0, angle % 45 == 0 and angle % 90 ~= 0
local region
if (cardinal and db.letters ~= "off") or (between and db.letters == "all") then
region = fontString("GameFontNormal", floor(height * (cardinal and 0.62 or 0.46)))
region:SetText(LETTERS[angle])
local color = angle == 0 and RED_FONT_COLOR or cardinal and NORMAL_FONT_COLOR
or HIGHLIGHT_FONT_COLOR
region:SetTextColor(color.r, color.g, color.b)
elseif db.numbers and angle % 15 == 0 then
region = fontString("GameFontHighlight", max(8, floor(height * 0.36)))
region:SetText(tostring(angle))
region:SetTextColor(0.8, 0.76, 0.68)
elseif db.ticks == "dots" and angle % 15 == 0 then
region = texture()
local size = angle % 45 == 0 and 4 or 3
region:SetColorTexture(0.85, 0.81, 0.7, 0.9)
region:SetSize(size, size)
elseif db.ticks == "lines" then
region = texture()
region:SetColorTexture(0.85, 0.81, 0.7, 0.9)
region:SetSize(1, floor(height * (angle % 15 == 0 and 0.42 or 0.22)))
end
if region then
marks[#marks + 1] = { angle = angle, region = region }
end
end
notch:SetHeight(db.ticks == "lines" and height or max(4, floor(height * 0.3)))
paintBackground()
end
local targets = {}
local lookedAt, dirty = 0, true
local cachedPin, cachedQuest, cachedQuestPoint, cachedCorpse
local zoneMap, zoneWidth, zoneHeight
local function near(x, y, px, py)
if not (px and zoneWidth) then
return false
end
local yards = WorldMap.Toward(zoneWidth, zoneHeight, px, py, x, y)
return yards <= module.db.maxDistance * NEAR
end
local selectedQuest = ns.Quests.Selected
local function questTitle(questID)
local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
return readable(title) and title or nil
end
local function questComplete(questID)
return C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID) and true or false
end
local function questNote(questID)
if questComplete(questID) then
return L.COMPASSBAR_READY
end
for _, objective in ipairs(C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(questID) or {}) do
if objective.text and not objective.finished and readable(objective.text) then
return objective.text
end
end
end
local function addQuests(px, py, selected)
local db = module.db
if db.quests == "off" then
return
end
if selected then
local point = WorldMap.QuestPoint(selected)
if not (point and cachedQuestPoint and cachedQuest == selected
and point.uiMapID == cachedQuestPoint.uiMapID
and point.position.x == cachedQuestPoint.position.x
and point.position.y == cachedQuestPoint.position.y) then
cachedQuestPoint = point
end
cachedQuest = selected
if cachedQuestPoint then
targets[#targets + 1] = { kind = L.COMPASSBAR_KIND_SELECTED, title = questTitle(selected),
questID = selected, art = artOf(questComplete(selected) and "turnin" or "quest"),
point = cachedQuestPoint, important = true }
end
end
if db.quests ~= "all" or not (zoneMap and C_QuestLog.GetQuestsOnMap) then
return
end
for _, quest in ipairs(C_QuestLog.GetQuestsOnMap(zoneMap) or {}) do
local questID, x, y = quest.questID, quest.x, quest.y
if questID ~= selected and readable(x) and readable(y) and x and y and near(x, y, px, py) then
local done = questComplete(questID)
targets[#targets + 1] = { kind = done and L.COMPASSBAR_KIND_TURNIN or L.COMPASSBAR_KIND_QUEST,
title = questTitle(questID), questID = questID, art = artOf(done and "turnin" or "quest"),
x = x, y = y }
end
end
end
local function addPin()
if not module.db.pin then
return
end
local pin = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
if not pin then
cachedPin = nil
return
end
if not (cachedPin and cachedPin.uiMapID == pin.uiMapID and pin.position and cachedPin.position
and cachedPin.position.x == pin.position.x and cachedPin.position.y == pin.position.y) then
cachedPin = pin
end
targets[#targets + 1] = { kind = L.COMPASSBAR_KIND_PIN,
title = ns.WorldMap.WaypointNote(cachedPin) or L.COMPASSBAR_PIN_TITLE,
art = artOf("pin"), point = cachedPin, important = true }
end
local function addCorpse()
if not (module.db.corpse and UnitIsGhost("player")) then
cachedCorpse = nil
return
end
local point = WorldMap.CorpsePoint()
if point and cachedCorpse and cachedCorpse.uiMapID == point.uiMapID
and cachedCorpse.position.x == point.position.x and cachedCorpse.position.y == point.position.y then
point = cachedCorpse
end
cachedCorpse = point
if point then
targets[#targets + 1] = { kind = L.COMPASSBAR_KIND_CORPSE, title = L.COMPASSBAR_CORPSE_TITLE,
art = artOf("corpse"), point = point, important = true }
end
end
local function addGroup()
if not (module.db.group and IsInGroup and IsInGroup()) then
return
end
local raid = IsInRaid and IsInRaid()
local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
local own = raid and UnitInRaid("player")
for i = 1, count do
local unit = (raid and "raid" or "party") .. i
local isSelf = false
if raid then
if ns.IsNumber(own) then
isSelf = own == i
else
isSelf = ns.IsTrueOrSecret(UnitIsUnit(unit, "player"))
end
end
if not isSelf then
local name = UnitName(unit)
local color = ns.Colors.Class(unit)
targets[#targets + 1] = { kind = L.COMPASSBAR_KIND_GROUP, title = readable(name) and name or nil,
unit = unit, art = { texture = artOf("dot").texture, round = true,
color = color and { color.r, color.g, color.b } or { 1, 1, 1 } } }
end
end
end
local function addFlights(px, py)
if not (module.db.flights and zoneMap and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then
return
end
local side = WorldMap.PlayerSide()
local factions = Enum and Enum.FlightPathFaction
for _, node in ipairs(C_TaxiMap.GetTaxiNodesForMap(zoneMap) or {}) do
local position = node.position
local x, y = position and position.x, position and position.y
local other = factions and ((side == "A" and node.faction == factions.Horde)
or (side == "H" and node.faction == factions.Alliance))
if not other and readable(x) and readable(y) and x and y and near(x, y, px, py)
and ns.Taxi.Served(zoneMap, node) ~= false then
local look = artOf("flight")
if node.atlasName and readable(node.atlasName) and ns.Frames.HasAtlas(node.atlasName) then
look = { atlas = node.atlasName }
end
targets[#targets + 1] = { kind = L.COMPASSBAR_KIND_FLIGHT, title = node.name, art = look,
x = x, y = y }
end
end
end
local function addGathering(px, py)
local nodes = module.db.gathering and ns.Providers.Get("gatheringNodes")
if not (nodes and zoneMap) then
return
end
for _, node in ipairs(nodes.Maps()[zoneMap] or {}) do
if node.x and node.y and near(node.x, node.y, px, py) and nodes.Shown(node) then
local icon = nodes.Icon(node)
local look = icon and { texture = icon, trim = true, round = true }
or { texture = artOf("dot").texture, round = true, color = NODE_COLORS[node.kind] or NODE_COLORS.herb }
targets[#targets + 1] = { kind = L.COMPASSBAR_KIND_NODE, title = node.name, art = look,
x = node.x, y = node.y }
end
end
end
local function addRares(px, py)
if not (module.db.rares and zoneMap and C_VignetteInfo and C_VignetteInfo.GetVignettes) then
return
end
for _, guid in ipairs(C_VignetteInfo.GetVignettes() or {}) do
local info = C_VignetteInfo.GetVignetteInfo(guid)
local position = info and C_VignetteInfo.GetVignettePosition(guid, zoneMap)
local x, y = position and position.x, position and position.y
if readable(x) and readable(y) and x and y and near(x, y, px, py) then
local atlas = info.atlasName
local look = atlas and readable(atlas) and ns.Frames.HasAtlas(atlas) and { atlas = atlas } or artOf("rare")
targets[#targets + 1] = { kind = L.COMPASSBAR_KIND_RARE,
title = readable(info.name) and info.name or nil, art = look, x = x, y = y }
end
end
end
local function lookUp()
wipe(targets)
lookedAt, dirty = GetTime(), false
local mapID, px, py = WorldMap.PlayerZonePosition()
zoneMap = mapID
zoneWidth, zoneHeight = nil, nil
if zoneMap then
zoneWidth, zoneHeight = WorldMap.Size(zoneMap)
end
addCorpse()
addQuests(px, py, selectedQuest())
addPin()
addGroup()
addFlights(px, py)
addGathering(px, py)
addRares(px, py)
end
local markers = {}
local used = 0
local function onEnter(self)
local target = self.target
if not target then
return
end
local lines = {}
if self.yards then
lines[#lines + 1] = MapTooltip.Pair(L.COMPASSBAR_DISTANCE, Text.Yards(self.yards))
end
local note = target.questID and questNote(target.questID)
if note then
lines[#lines + 1] = MapTooltip.Note(note)
end
MapTooltip.Show(self, target.title or target.kind, lines, target.title and target.kind or nil)
end
local function onLeave()
GameTooltip:Hide()
end
local function newMarker()
local marker = CreateFrame("Frame", nil, layer)
marker.texture = marker:CreateTexture(nil, "ARTWORK")
marker.texture:SetAllPoints()
marker.name = marker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
marker.distance = marker:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
marker.arrow = marker:CreateTexture(nil, "OVERLAY")
marker.arrow:SetSize(10, 10)
marker.arrow:Hide()
marker:EnableMouse(true)
if marker.SetMouseClickEnabled then
marker:SetMouseClickEnabled(false)
end
marker:SetScript("OnEnter", onEnter)
marker:SetScript("OnLeave", onLeave)
return marker
end
local function marker()
used = used + 1
local m = markers[used]
if not m then
m = newMarker()
markers[used] = m
end
return m
end
local function placeMarker(target, delta, yards, edge, alpha)
local db = module.db
local width = db.width
local m = marker()
if m.target ~= target or m.art ~= target.art then
m.target, m.art = target, target.art
ns.MapPins.SetArt(m, target.art)
m.shownYards, m.shownName = nil, nil
end
m.yards = yards
local text = labelSize()
local style = text .. ":" .. db.outline .. ":" .. tostring(db.smooth)
if m.labelStyle ~= style then
m.labelStyle = style
setLabelFont(m.name, "GameFontNormalSmall", text)
setLabelFont(m.distance, "GameFontHighlightSmall", text)
end
local size = floor(db.markerSize * (target.important and 1.15 or 1))
m:SetSize(size, size)
m:SetFrameLevel(layer:GetFrameLevel() + (target.important and 10 or 1))
local x = edge ~= 0 and (edge < 0 and 6 or width - 6) or (width / 2 + delta * width / db.fov)
m:ClearAllPoints()
m:SetPoint("CENTER", layer, "LEFT", x, 0)
m:SetAlpha(alpha)
if edge ~= m.edge then
m.edge = edge
if edge ~= 0 then
local arrow = artOf("arrow")
if arrow.atlas then
m.arrow:SetAtlas(arrow.atlas)
else
m.arrow:SetTexture(arrow.texture)
end
m.arrow:SetRotation(edge < 0 and pi / 2 or -pi / 2)
m.arrow:ClearAllPoints()
m.arrow:SetPoint(edge < 0 and "RIGHT" or "LEFT", m, edge < 0 and "LEFT" or "RIGHT", 0, 0)
m.arrow:Show()
else
m.arrow:Hide()
end
end
local name = db.names and target.important and target.title or nil
local wantDistance = yards and (db.distanceText == "all" or (db.distanceText == "selected" and target.important))
if name ~= m.shownName then
m.shownName = name
m.name:SetText(name or "")
end
local rounded = wantDistance and floor(yards + 0.5) or nil
if rounded ~= m.shownYards then
m.shownYards = rounded
m.distance:SetText(rounded and Text.Yards(yards) or "")
end
local top = -(db.height - size) / 2 - 2
local named = name ~= nil
if top ~= m.labelTop or named ~= m.named then
m.labelTop, m.named = top, named
m.name:ClearAllPoints()
m.name:SetPoint("TOP", m, "BOTTOM", 0, top)
m.distance:ClearAllPoints()
if named then
m.distance:SetPoint("TOP", m.name, "BOTTOM", 0, -1)
else
m.distance:SetPoint("TOP", m, "BOTTOM", 0, top)
end
end
m:Show()
return (name or rounded) and abs(x - width / 2) < 40
end
local SAMPLES
local function hidden()
local db = module.db
return (db.combat == "hide" and InCombatLockdown()) or (db.hideTaxi and UnitOnTaxi("player"))
end
local function opacity()
return module.db.opacity / 100
end
local UNIT_EVERY = 0.05
local function unitSpot(target)
local now = GetTime()
local readAt = target.readAt
if not readAt or now - readAt >= UNIT_EVERY or now < readAt then
target.readAt = now
local position = C_Map.GetPlayerMapPosition(zoneMap, target.unit)
local x, y = position and position.x, position and position.y
if readable(x) and readable(y) and x and y and not (x == 0 and y == 0) then
target.ux, target.uy = x, y
else
target.ux, target.uy = nil, nil
end
end
return target.ux, target.uy
end
local function locate(target, px, py)
if target.point then
return WorldMap.FromPlayer(target.point)
elseif target.unit then
if not (zoneMap and px and zoneWidth) then
return nil
end
local x, y = unitSpot(target)
if not x then
return nil
end
return WorldMap.Toward(zoneWidth, zoneHeight, px, py, x, y)
elseif px and zoneWidth then
return WorldMap.Toward(zoneWidth, zoneHeight, px, py, target.x, target.y)
end
end
local shownList = {}
local shownPool = {}
local shownHeading
local function byWeight(a, b)
if a.target.important ~= b.target.important then
return b.target.important and true or false
end
return (a.yards or 0) > (b.yards or 0)
end
local function draw(heading, facing, sample)
local db = module.db
local width, half = db.width, db.fov / 2
if heading ~= marksAt or width ~= marksWidth or db.fov ~= marksFov then
marksAt, marksWidth, marksFov = heading, width, db.fov
for _, mark in ipairs(marks) do
local delta = wrap(mark.angle - heading)
local region = mark.region
if abs(delta) > half then
region:Hide()
else
local x = width / 2 + delta * width / db.fov
region:ClearAllPoints()
region:SetPoint("CENTER", strip, "LEFT", x, 0)
region:SetAlpha(1)
region:Show()
end
end
end
used = 0
wipe(shownList)
local list = targets
local _, px, py
if sample then
list = SAMPLES
else
_, px, py = WorldMap.PlayerZonePosition()
end
for _, target in ipairs(list) do
local yards, angle
if sample then
yards, angle = target.yards, target.angle
else
yards, angle = locate(target, px, py)
end
if yards and (target.important or yards <= db.maxDistance) then
local delta = wrap(deg(facing - angle))
local edge = 0
if abs(delta) > half then
edge = (db.edgeArrows and target.important) and (delta < 0 and -1 or 1) or nil
end
if edge then
local n = #shownList + 1
local each = shownPool[n]
if not each then
each = {}
shownPool[n] = each
end
each.target, each.delta, each.yards, each.edge = target, delta, yards, edge
shownList[n] = each
end
end
end
sort(shownList, byWeight)
local under = false
for i = max(1, #shownList - MOST + 1), #shownList do
local each = shownList[i]
local alpha = 1
if each.edge ~= 0 then
alpha = 0.85
end
if placeMarker(each.target, each.delta, each.yards, each.edge, alpha) then
under = true
end
end
for i = used + 1, #markers do
markers[i]:Hide()
markers[i].target = nil
end
if db.heading then
local letter = (floor((heading + 22.5) / 45) % 8) * 45
local degrees = floor(heading + 0.5) % 360
local key = letter * 1000 + degrees
if key ~= shownHeading then
shownHeading = key
headingText:SetText(format(L.COMPASSBAR_HEADING_TEXT, LETTERS[letter], degrees))
end
local offset = under and -(2 * labelSize() + 10) or -3
if offset ~= headingText.offset then
headingText.offset = offset
headingText:ClearAllPoints()
headingText:SetPoint("TOP", bar, "BOTTOM", 0, offset)
end
headingText:Show()
else
headingText:Hide()
end
end
local function update()
if ns.EditMode.IsActive() then
return
end
local facing = GetPlayerFacing and GetPlayerFacing()
if not (facing and readable(facing)) or hidden() then
bar:Hide()
return
end
if dirty or GetTime() - lookedAt >= LOOK_INTERVAL then
lookUp()
end
draw((360 - deg(facing)) % 360, facing, false)
if used == 0 and module.db.hideEmpty then
bar:Hide()
return
end
content:SetAlpha(opacity())
bar:Show()
end
local function changed()
dirty = true
end
local function place()
local db = module.db
bar:SetScale(db.scale / 100)
bar:SetSize(db.width, db.height)
ns.EditMode.Place(bar, db.x, db.y)
build()
end
local function sample(active)
if active then
if not SAMPLES then
SAMPLES = {
{ kind = L.COMPASSBAR_KIND_SELECTED, title = L.COMPASSBAR_SAMPLE_QUEST, art = artOf("quest"),
important = true, yards = 312, angle = 2 * pi - rad(35) },
{ kind = L.COMPASSBAR_KIND_PIN, title = L.COMPASSBAR_PIN_TITLE, art = artOf("pin"),
important = true, yards = 520, angle = rad(60) },
}
end
draw(0, 0, true)
content:SetAlpha(module.db.opacity / 100)
bar:Show()
else
bar:Hide()
dirty = true
update()
end
end
function module:OnEnable()
if self.db.combat == "fade" then
self.db.combat = "show"
end
if not bar then
newBar()
watcher = ns.Frames.Watcher(module, INTERVAL, update)
end
place()
ns.EditMode.RegisterModule(module, bar, L.COMPASSBAR_TITLE, place, sample)
for _, event in ipairs({ "USER_WAYPOINT_UPDATED", "SUPER_TRACKING_CHANGED", "PLAYER_ENTERING_WORLD",
"ZONE_CHANGED_NEW_AREA", "PLAYER_ALIVE", "PLAYER_UNGHOST", "GROUP_ROSTER_UPDATE" }) do
self:On(event, changed)
end
dirty = true
watcher:Show()
end
function module:OnDisable()
watcher:Hide()
ns.EditMode.Unregister(bar)
bar:Hide()
wipe(targets)
cachedPin, cachedQuest, cachedQuestPoint, cachedCorpse = nil, nil, nil, nil
end
function module:OnOptionChanged(key)
if key == "width" or key == "height" or key == "letters" or key == "ticks" or key == "numbers"
or key == "background" or key == "outline" or key == "smooth" then
place()
end
dirty = true
if ns.EditMode.IsActive() then
sample(true)
end
end
