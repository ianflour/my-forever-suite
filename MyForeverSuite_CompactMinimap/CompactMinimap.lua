local _, ns = ...
local ipairs, pairs, type, select, rawget, setmetatable = ipairs, pairs, type, select, rawget, setmetatable
local ceil, min, max = math.ceil, math.min, math.max
local unpack, pcall, getmetatable, format = unpack, pcall, getmetatable, string.format
local CreateFrame, UIParent, Minimap, C_Timer = CreateFrame, UIParent, Minimap, C_Timer
local GameTooltip, GetMinimapZoneText = GameTooltip, GetMinimapZoneText
local L = ns.L
local module = ns.NewModule("CompactMinimap", L.COMPACTMINIMAP_DESC, {
enabled = false,
square = true,
size = 140,
hideBorder = true,
hideZone = true,
hideButtons = true,
hideClock = false,
hideDayNight = true,
hideRings = true,
ownFrame = true,
hideCompartment = true,
zoomButtons = true,
wheelZoom = true,
collect = true,
corner = "BOTTOMRIGHT",
columns = 6,
-- The drawer stays open until you click its button again or a button in it.
autoClose = false,
closeOnClick = true,
})
module.title = L.COMPACTMINIMAP_TITLE
-- Saved without a default: kept when settings are loaded.
module.keep = { "mapX", "mapY" }
module.category = "interface"
module.added = "1.12.0"
local LOOK, BUTTONS = L.COMPACTMINIMAP_SECTION_LOOK, L.COMPACTMINIMAP_SECTION_BUTTONS
module.options = {
{ key = "square", name = L.COMPACTMINIMAP_SQUARE, description = L.COMPACTMINIMAP_SQUARE_DESC, section = LOOK },
{ key = "size", name = L.COMPACTMINIMAP_SIZE, description = L.COMPACTMINIMAP_SIZE_DESC, section = LOOK,
min = 100, max = 260, step = 5, format = "%d" },
{ key = "hideBorder", name = L.COMPACTMINIMAP_BORDER, description = L.COMPACTMINIMAP_BORDER_DESC, section = LOOK },
{ key = "hideZone", name = L.COMPACTMINIMAP_ZONE, description = L.COMPACTMINIMAP_ZONE_DESC, section = LOOK },
{ key = "hideButtons", name = L.COMPACTMINIMAP_BUTTONS, description = L.COMPACTMINIMAP_BUTTONS_DESC,
section = LOOK },
{ key = "hideClock", name = L.COMPACTMINIMAP_CLOCK, description = L.COMPACTMINIMAP_CLOCK_DESC, section = LOOK },
{ key = "hideDayNight", name = L.COMPACTMINIMAP_DAYNIGHT, description = L.COMPACTMINIMAP_DAYNIGHT_DESC,
section = LOOK, added = "1.12.0" },
{ key = "ownFrame", name = L.COMPACTMINIMAP_OWNFRAME, description = L.COMPACTMINIMAP_OWNFRAME_DESC,
section = LOOK, added = "1.12.0" },
{ key = "hideCompartment", name = L.COMPACTMINIMAP_COMPARTMENT, description = L.COMPACTMINIMAP_COMPARTMENT_DESC,
section = LOOK, added = "1.12.0" },
{ key = "hideRings", name = L.COMPACTMINIMAP_RINGS, description = L.COMPACTMINIMAP_RINGS_DESC,
section = LOOK, added = "1.12.0" },
{ key = "wheelZoom", name = L.COMPACTMINIMAP_WHEEL, description = L.COMPACTMINIMAP_WHEEL_DESC, section = LOOK },
{ key = "zoomButtons", name = L.COMPACTMINIMAP_ZOOMBUTTONS, description = L.COMPACTMINIMAP_ZOOMBUTTONS_DESC,
section = LOOK, added = "1.12.0" },
{ key = "collect", name = L.COMPACTMINIMAP_COLLECT, description = L.COMPACTMINIMAP_COLLECT_DESC,
section = BUTTONS },
{ key = "corner", name = L.COMPACTMINIMAP_CORNER, description = L.COMPACTMINIMAP_CORNER_DESC,
section = BUTTONS, requires = "collect",
choices = {
{ "TOPLEFT", L.COMPACTMINIMAP_TOPLEFT },
{ "TOPRIGHT", L.COMPACTMINIMAP_TOPRIGHT },
{ "BOTTOMLEFT", L.COMPACTMINIMAP_BOTTOMLEFT },
{ "BOTTOMRIGHT", L.COMPACTMINIMAP_BOTTOMRIGHT },
},
},
{ key = "columns", name = L.COMPACTMINIMAP_COLUMNS, description = L.COMPACTMINIMAP_COLUMNS_DESC,
section = BUTTONS, requires = "collect", min = 1, max = 12, step = 1, format = "%d" },
{ key = "closeOnClick", name = L.COMPACTMINIMAP_CLOSEONCLICK, description = L.COMPACTMINIMAP_CLOSEONCLICK_DESC,
section = BUTTONS, requires = "collect", added = "1.12.0" },
{ key = "autoClose", name = L.COMPACTMINIMAP_AUTOCLOSE, description = L.COMPACTMINIMAP_AUTOCLOSE_DESC,
section = BUTTONS, requires = "collect" },
}
local ROUND_MASK = "Textures\\MinimapMask"
local SQUARE_MASK = "Interface\\ChatFrame\\ChatFrameBackground"
-- A global by name, or a frame's child by a dotted path ("MinimapCluster.ZoneTextButton"):
-- read only, never written.
local function global(name)
local value
for part in name:gmatch("[^%.]+") do
if value == nil then
value = rawget(_G, part)
elseif type(value) == "table" then
value = rawget(value, part)
else
return nil
end
end
return value
end
-- Blizzard parts around the minimap: hidden by moving them into a hidden frame, and put back after.
local hider = CreateFrame("Frame")
hider:Hide()
local GROUPS = {
hideBorder = { "MinimapBorder", "MinimapBorderTop", "MinimapCompassTexture", "MinimapNorthTag" },
-- The zone bar: MinimapZoneTextButton in the old layout, MinimapCluster.ZoneTextButton in the new.
hideZone = { "MinimapZoneTextButton", "MinimapCluster.ZoneTextButton" },
-- Minimap.ZoomIn/ZoomOut: the newer client's zoom buttons (a yellow + and -, shown on hover).
hideButtons = { "MinimapZoomIn", "MinimapZoomOut", "Minimap.ZoomIn", "Minimap.ZoomOut", "Minimap.ZoomHitArea",
"MiniMapWorldMapButton", "MinimapToggleButton" },
-- GameTimeFrame is the classic sun/moon button: hidden with the day and night option, and kept
-- hidden when something (the game's layout, Leatrix Plus) puts it back.
hideDayNight = { "GameTimeFrame" },
-- The game's AddOns menu button: on the Forever client it shows a sun or moon for the time of day.
hideCompartment = { "AddonCompartmentFrame" },
hideClock = { "TimeManagerClockButton" },
}
local parents = {}
local watched = {}
local function hideRegion(region)
if parents[region] == nil then
parents[region] = region:GetParent() or false
end
region:SetParent(hider)
-- Something that gives it another parent makes it show again: then it goes back in the hider.
if not watched[region] and region.HookScript then
watched[region] = true
region:HookScript("OnShow", function(self)
if parents[self] ~= nil and self:GetParent() ~= hider then
self:SetParent(hider)
end
end)
end
end
local function showRegion(region)
local parent = parents[region]
if parent ~= nil then
region:SetParent(parent or nil)
parents[region] = nil
end
end
local points = {}
local function remember(frame)
if points[frame] then
return
end
local list = {}
for i = 1, frame:GetNumPoints() do
list[i] = { frame:GetPoint(i) }
end
points[frame] = list
end
local function restore(frame)
local list = points[frame]
if not list then
return
end
frame:ClearAllPoints()
for _, point in ipairs(list) do
frame:SetPoint(unpack(point))
end
points[frame] = nil
end
-- The small Blizzard icons that sat on the border go into the minimap's corners instead.
local CORNER_ICONS = {
{ "MiniMapTrackingFrame", "TOPLEFT" },
{ "MiniMapTracking", "TOPLEFT" },
{ "MiniMapMailFrame", "TOPRIGHT" },
{ "MiniMapBattlefieldFrame", "BOTTOMLEFT" },
{ "LFGMinimapFrame", "BOTTOMLEFT", 24 },
{ "MiniMapLFGFrame", "BOTTOMLEFT", 24 },
-- The newer client layout keeps tracking and mail on MinimapCluster.
{ "MinimapCluster.Tracking", "TOPLEFT" },
{ "MinimapCluster.IndicatorFrame", "TOPRIGHT" },
-- The clock, centered along the bottom edge.
{ "TimeManagerClockButton", "BOTTOM" },
}
local INSET = { TOPLEFT = { 1, -1 }, TOPRIGHT = { -1, -1 }, BOTTOMLEFT = { 1, 1 }, BOTTOMRIGHT = { -1, 1 },
BOTTOM = { 0, 1 } }
local BUTTON_STRATA, DRAWER_LEVEL, BUTTON_LEVEL = "MEDIUM", 4, 8
-- The clock draws over the minimap and the addon buttons on its edge (they sit in MEDIUM strata).
local clockLayer
local function raiseClock(on)
local clock = global("TimeManagerClockButton")
if type(clock) ~= "table" or not clock.SetFrameStrata then
return
end
if on then
clockLayer = clockLayer or { clock:GetFrameStrata(), clock:GetFrameLevel() }
clock:SetFrameStrata("MEDIUM")
clock:SetFrameLevel(BUTTON_LEVEL + 12)
elseif clockLayer then
clock:SetFrameStrata(clockLayer[1])
clock:SetFrameLevel(clockLayer[2])
clockLayer = nil
end
end
local function placeCorners(on)
raiseClock(on)
for _, entry in ipairs(CORNER_ICONS) do
local frame = global(entry[1])
if type(frame) == "table" and frame.SetPoint then
if on then
remember(frame)
local inset = INSET[entry[2]]
local shift = entry[3] or 0
frame:ClearAllPoints()
frame:SetPoint(entry[2], Minimap, entry[2], inset[1] + shift, inset[2])
else
restore(frame)
end
end
end
end
local savedShape
local shaped = false
local function squareShape()
return "SQUARE"
end
local function setSquare(on)
if on == shaped then
return
end
shaped = on
if on then
savedShape = global("GetMinimapShape")
_G.GetMinimapShape = squareShape
Minimap:SetMaskTexture(SQUARE_MASK)
else
_G.GetMinimapShape = savedShape
Minimap:SetMaskTexture(ROUND_MASK)
end
ns.MinimapPins.ShapeChanged()
end
local zoneHolder, zoneText
local function updateZone()
if zoneText then
zoneText:SetText(GetMinimapZoneText and GetMinimapZoneText() or "")
end
end
local function zoneOverlay()
if not zoneHolder then
zoneHolder = CreateFrame("Frame", nil, Minimap)
zoneHolder:SetAllPoints()
zoneHolder:SetFrameLevel(Minimap:GetFrameLevel() + 6)
zoneHolder:Hide()
local shade = zoneHolder:CreateTexture(nil, "BACKGROUND")
shade:SetColorTexture(0, 0, 0, 0.55)
shade:SetPoint("TOPLEFT")
shade:SetPoint("TOPRIGHT")
shade:SetHeight(16)
zoneText = zoneHolder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
zoneText:SetPoint("TOPLEFT", 2, -2)
zoneText:SetPoint("TOPRIGHT", -2, -2)
zoneText:SetWordWrap(false)
end
return zoneHolder
end
-- Whether the game's own zone name still shows (another addon put it back, or it lives somewhere
-- not hidden): then the name on hover would only lie on top of it.
local function gameZoneShown()
for _, name in ipairs({ "MinimapZoneText", "MinimapZoneTextButton", "MinimapCluster.ZoneTextButton" }) do
local region = global(name)
if type(region) == "table" and region.IsVisible and region:IsVisible() then
return true
end
end
return false
end
module.gameZoneShown = gameZoneShown
local function onMinimapEnter()
if module.enabled and module.db.hideZone and not gameZoneShown() then
updateZone()
zoneOverlay():Show()
end
end
local function onMinimapLeave()
if zoneHolder then
zoneHolder:Hide()
end
end
local blizzardWheel
local function onWheel(_, delta)
if not (module.enabled and module.db.wheelZoom) or blizzardWheel then
return
end
local zoom = Minimap:GetZoom() + (delta > 0 and 1 or -1)
Minimap:SetZoom(max(0, min(zoom, Minimap:GetZoomLevels() - 1)))
end
-- Our own small + and - buttons on the minimap's right edge (the game's zoom buttons sit on the
-- round border, which is hidden).
local zoomButtons
local function zoomBy(step)
local zoom = Minimap:GetZoom() + step
Minimap:SetZoom(max(0, min(zoom, Minimap:GetZoomLevels() - 1)))
end
local function makeZoomButton(text, step, tip)
local button = CreateFrame("Button", nil, Minimap)
button:SetSize(18, 18)
button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
local back = button:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints()
back:SetColorTexture(0, 0, 0, 0.6)
local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
label:SetPoint("CENTER", 0, 1)
label:SetText(text)
button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
button:SetScript("OnClick", function()
zoomBy(step)
end)
button:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
GameTooltip:SetText(tip)
GameTooltip:Show()
end)
button:SetScript("OnLeave", GameTooltip_Hide)
return button
end
local function applyZoomButtons(on)
if on and not zoomButtons then
local zoomIn = makeZoomButton("+", 1, L.COMPACTMINIMAP_ZOOM_IN)
local zoomOut = makeZoomButton("-", -1, L.COMPACTMINIMAP_ZOOM_OUT)
zoomIn:SetPoint("BOTTOMRIGHT", Minimap, "RIGHT", -1, 1)
zoomOut:SetPoint("TOPRIGHT", Minimap, "RIGHT", -1, -1)
zoomButtons = { zoomIn, zoomOut }
end
if zoomButtons then
for _, button in ipairs(zoomButtons) do
button:SetShown(on)
end
end
end
module.applyZoomButtons = applyZoomButtons
local collected, order = {}, {}
-- The day/night (sun/moon) indicator: the Forever client draws its own, under a name no addon
-- knows, so it's found by what it shows: a small frame around the minimap whose name or
-- texture says moon, sun, night or day. What was found is saved (dayNightFound) so the name
-- can be added here once it's known.
local DAYNIGHT_WORDS = { "moon", "sun", "night", "daynight", "dayandnight", "timeofday", "time%-of%-day" }
local SKIP_WORDS = { "pin", "node", "note", "arrow", "questie", "gathermate", "handynotes", "tomtom",
"vignette", "libdbicon", "myforeversuite", "clock", "tracking", "zone", "mail" }
local function says(text, words)
if type(text) ~= "string" or not ns.IsText(text) then
return false
end
text = text:lower()
for _, word in ipairs(words) do
if text:find(word) then
return true
end
end
return false
end
local function nameOf(frame)
local ok, name = pcall(frame.GetDebugName, frame)
if ok and type(name) == "string" then
return name
end
return frame.GetName and frame:GetName() or nil
end
local function looksDayNight(frame)
local name = nameOf(frame)
if says(name, SKIP_WORDS) then
return false
end
if says(name, DAYNIGHT_WORDS) then
return true
end
for i = 1, select("#", frame:GetRegions()) do
local region = select(i, frame:GetRegions())
if region and region.IsObjectType and region:IsObjectType("Texture") then
local atlas = region.GetAtlas and region:GetAtlas()
local file = region:GetTexture()
if says(atlas, DAYNIGHT_WORDS) or says(file, DAYNIGHT_WORDS) then
return true
end
end
end
return false
end
local dayNight = {}
local function findDayNight()
local found = {}
local function walk(frame, depth)
-- A bare texture on a frame (not a frame of its own) counts too.
if not says(nameOf(frame), SKIP_WORDS) then
for i = 1, select("#", frame:GetRegions()) do
local region = select(i, frame:GetRegions())
if region and region.IsObjectType and region:IsObjectType("Texture") and region.GetSize then
local width, height = region:GetSize()
local atlas = region.GetAtlas and region:GetAtlas()
if width and width >= 12 and width <= 64 and height and height >= 12 and height <= 64
and (says(atlas, DAYNIGHT_WORDS) or says(region:GetTexture(), DAYNIGHT_WORDS)) then
found[#found + 1] = region
end
end
end
end
for i = 1, select("#", frame:GetChildren()) do
local child = select(i, frame:GetChildren())
if child and not collected[child] and child ~= zoneHolder and not (child.IsProtected and child:IsProtected()) then
local width, height = child:GetSize()
if width and width >= 12 and width <= 64 and height >= 12 and height <= 64 and looksDayNight(child) then
found[#found + 1] = child
elseif depth < 3 then
walk(child, depth + 1)
end
end
end
end
for _, root in ipairs({ global("MinimapCluster"), Minimap }) do
if type(root) == "table" and root.GetChildren then
walk(root, 1)
end
end
return found
end
module.findDayNight = findDayNight
local function applyDayNight(on)
if on then
for _, frame in ipairs(findDayNight()) do
if not dayNight[frame] then
dayNight[frame] = true
hideRegion(frame)
module.db.dayNightFound = nameOf(frame) or "?"
end
end
else
for frame in pairs(dayNight) do
showRegion(frame)
dayNight[frame] = nil
end
end
end
-- The pale ring around quest (and task/dig site) areas: drawn by the client, switched off with the
-- Minimap's own ring alpha. Put back to the game's 128 only if this module turned it off.
local RING_METHODS = { "SetQuestBlobRingAlpha", "SetTaskBlobRingAlpha", "SetArchBlobRingAlpha" }
local RING_DEFAULT = 128
local ringsHidden = false
local function applyRings(on)
-- Hiding is applied again each time (the game may reset it on a zone change); showing only once.
if not on and not ringsHidden then
return
end
ringsHidden = on
for _, method in ipairs(RING_METHODS) do
local fn = Minimap[method]
if type(fn) == "function" then
pcall(fn, Minimap, on and 0 or RING_DEFAULT)
end
end
end
module.applyRings = applyRings
-- A square minimap: the client still sizes quest, task and dig-site rings (and the shading inside
-- an area you stand in) to the round map, which leaves a pale circle on the square. A ring scale
-- of 0 takes it away, as Leatrix Plus does for its square minimap; 1 is the game's own scale.
local SCALE_METHODS = { "SetQuestBlobRingScalar", "SetTaskBlobRingScalar", "SetArchBlobRingScalar" }
local scaledDown = false
local function applyRingScale(on)
if not on and not scaledDown then
return
end
scaledDown = on
for _, method in ipairs(SCALE_METHODS) do
local fn = Minimap[method]
if type(fn) == "function" then
pcall(fn, Minimap, on and 0 or 1)
end
end
end
module.applyRingScale = applyRingScale
-- Besides being hidden, the AddOns button goes under the map: should anything bring it back,
-- the map covers it. Put back as it was when the option goes off.
local compartmentWas
local function applyCompartmentLayer(on)
local frame = global("AddonCompartmentFrame")
if type(frame) ~= "table" or not frame.SetFrameLevel then
return
end
if on then
compartmentWas = compartmentWas or { frame:GetFrameStrata(), frame:GetFrameLevel() }
frame:SetFrameStrata(Minimap:GetFrameStrata())
frame:SetFrameLevel(max(0, Minimap:GetFrameLevel() - 1))
elseif compartmentWas then
frame:SetFrameStrata(compartmentWas[1])
frame:SetFrameLevel(compartmentWas[2])
compartmentWas = nil
end
end
-- Own frame: the map itself (there is only one, the game draws it) moves out of Blizzard's
-- MinimapCluster into a frame of ours, and the whole cluster with every default part on it is
-- hidden. Only what's worth keeping is moved over onto the map: tracking, mail, the queue icons
-- and the clock. Only C-side calls (SetParent, SetScale, points) on the Blizzard frames.
local KEEP = { "MiniMapTrackingFrame", "MiniMapTracking", "MinimapCluster.Tracking", "MiniMapMailFrame",
"MinimapCluster.IndicatorFrame", "MiniMapBattlefieldFrame", "LFGMinimapFrame", "MiniMapLFGFrame",
"TimeManagerClockButton" }
local holder, clusterParent, minimapParent
local kept = {}
local function applyOwnFrame(on)
local cluster = global("MinimapCluster")
if type(cluster) ~= "table" or not cluster.SetParent then
return
end
if on then
if not holder then
holder = CreateFrame("Frame", "MyForeverSuiteMinimapHolder", UIParent)
holder:SetAllPoints(UIParent)
holder:SetFrameStrata("LOW")
end
holder:SetScale(cluster:GetScale() or 1)
holder:Show()
if not minimapParent then
minimapParent = Minimap:GetParent() or false
Minimap:SetParent(holder)
end
for _, name in ipairs(KEEP) do
local frame = global(name)
-- Not one this module hides (the clock with No Clock): that stays in the hider.
if type(frame) == "table" and frame.SetParent and parents[frame] == nil and not kept[frame]
and frame ~= Minimap then
kept[frame] = frame:GetParent() or false
frame:SetParent(Minimap)
end
end
if not clusterParent then
clusterParent = cluster:GetParent() or false
cluster:SetParent(hider)
end
else
for frame, parent in pairs(kept) do
frame:SetParent(parent or nil)
kept[frame] = nil
end
if clusterParent ~= nil then
cluster:SetParent(clusterParent or nil)
clusterParent = nil
end
if minimapParent ~= nil then
Minimap:SetParent(minimapParent or nil)
minimapParent = nil
end
if holder then
holder:Hide()
end
end
end
module.applyOwnFrame = applyOwnFrame
-- The minimap in the suite's Layout Mode (/mfs layout): a frame of ours the size of the map is
-- what moves there; once placed, the map is anchored to it (the map's own parent can be scaled).
local mover
local function mapBox()
local ratio = Minimap:GetEffectiveScale() / UIParent:GetEffectiveScale()
local cx, cy = Minimap:GetCenter()
return cx and cx * ratio, cy and cy * ratio, Minimap:GetWidth() * ratio, Minimap:GetHeight() * ratio
end
function module.placeMover()
if not mover then
mover = CreateFrame("Frame", "MyForeverSuiteMinimapMover", UIParent)
module.mover = mover
end
local _, _, width, height = mapBox()
mover:SetSize(width, height)
local db = module.db
if db.mapX and db.mapY then
ns.EditMode.Place(mover, db.mapX, db.mapY)
else
-- Not placed yet: sit where the map is now, so Layout Mode shows it there.
local cx, cy = mapBox()
if cx then
mover:ClearAllPoints()
mover:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
end
end
mover:Show()
end
local applyLook
local function registerMover()
module.placeMover()
ns.EditMode.Register(mover, L.COMPACTMINIMAP_MOVER, function(x, y)
module.db.mapX, module.db.mapY = x, y
applyLook()
end, {
onChange = function(active)
if active and not (module.db.mapX and module.db.mapY) then
module.placeMover()
end
end,
reset = function()
module.db.mapX, module.db.mapY = nil, nil
applyLook()
module.placeMover()
end,
})
end
module.registerMover = registerMover
local savedSize, minimapMoved
function applyLook()
local db, on = module.db, module.enabled
for key, names in pairs(GROUPS) do
for _, name in ipairs(names) do
local region = global(name)
if type(region) == "table" and region.SetParent then
if on and db[key] then
hideRegion(region)
else
showRegion(region)
end
end
end
end
applyOwnFrame(on and db.ownFrame and true or false)
setSquare(on and db.square)
if on then
savedSize = savedSize or { Minimap:GetSize() }
Minimap:SetSize(db.size, db.size)
elseif savedSize then
Minimap:SetSize(savedSize[1], savedSize[2])
savedSize = nil
end
local compact = on and (db.hideBorder or db.ownFrame)
-- Placed in the suite's Layout Mode: the map follows its mover there.
local placed = on and db.mapX ~= nil and db.mapY ~= nil
if (compact or placed) and global("MinimapCluster") then
remember(Minimap)
Minimap:ClearAllPoints()
if placed then
module.placeMover()
Minimap:SetPoint("CENTER", module.mover, "CENTER")
else
Minimap:SetPoint("TOPRIGHT", global("MinimapCluster"), "TOPRIGHT", -4, -4)
end
minimapMoved = true
elseif minimapMoved then
restore(Minimap)
minimapMoved = false
end
placeCorners(compact)
applyDayNight(on and db.hideDayNight)
applyRings(on and db.hideRings and true or false)
applyRingScale(on and (db.square or db.hideRings) and true or false)
applyCompartmentLayer(on and db.hideCompartment and true or false)
applyZoomButtons(on and db.zoomButtons and true or false)
Minimap:EnableMouseWheel(true)
if not (on and db.hideZone) then
onMinimapLeave()
end
end
-- Button collector: addon buttons on the minimap move into a drawer behind one small button.
-- "^LFGMinimap" (Blizzard's LFG eye), not "^LFG": that also caught LFG Forever's LFGForeverMinimapButton.
local BLIZZARD = { "^Minimap", "^MiniMap", "^GameTimeFrame", "^TimeManager", "^QueueStatus", "^LFGMinimap",
"^GarrisonLandingPage", "^ExpansionLandingPage", "^AddonCompartment", "^HybridMinimap", "^MinimapCluster" }
local NOT_BUTTONS = { "Pin", "Node", "Note", "Arrow", "Questie", "GatherMate", "HandyNotes", "TomTom", "Vignette",
"MyForeverSuiteCollector" }
local collector, drawer
local CELL, PAD = 30, 6
local function isCandidate(frame)
if collected[frame] or frame == collector or frame == drawer or frame == zoneHolder then
return false
end
if frame.mfsCollect then
return true
end
local name = frame.GetName and frame:GetName()
if type(name) ~= "string" then
return false
end
if name:find("^LibDBIcon10_") then
return true
end
if not (frame.IsObjectType and frame:IsObjectType("Button")) or frame:IsProtected() then
return false
end
for _, pattern in ipairs(BLIZZARD) do
if name:find(pattern) then
return false
end
end
for _, word in ipairs(NOT_BUTTONS) do
if name:find(word, 1, true) then
return false
end
end
local width, height = frame:GetSize()
return width >= 16 and width <= 42 and height >= 16 and height <= 42
end
local function noop()
end
local hookedButtons = setmetatable({}, { __mode = "k" })
local layout
-- LibDBIcon locks its buttons' layer (SetFixedFrameStrata/Level), so a plain SetFrameStrata did
-- nothing and they stayed under the drawer's dark box, gray. Unlock, set, and lock again as it was.
local function setLayer(button, strata, level)
local fixedStrata = button.IsFixedFrameStrata and button:IsFixedFrameStrata()
local fixedLevel = button.IsFixedFrameLevel and button:IsFixedFrameLevel()
if fixedStrata then
button:SetFixedFrameStrata(false)
end
if fixedLevel then
button:SetFixedFrameLevel(false)
end
if strata and button:GetFrameStrata() ~= strata then
button:SetFrameStrata(strata)
end
if level and button:GetFrameLevel() ~= level then
button:SetFrameLevel(level)
end
if fixedStrata then
button:SetFixedFrameStrata(true)
end
if fixedLevel then
button:SetFixedFrameLevel(true)
end
end
-- Whether a menu is open: Blizzard's context menus, the old dropdowns (and LibUIDropDownMenu's).
local function menuOpen()
local Menu = _G.Menu
local manager = Menu and Menu.GetManager and Menu.GetManager()
if manager and manager.GetOpenMenu and manager:GetOpenMenu() then
return true
end
for _, name in ipairs({ "DropDownList1", "L_DropDownList1", "LibDropDownMenu_List1" }) do
local list = _G[name]
if list and list.IsShown and list:IsShown() then
return true
end
end
return false
end
local function collect(button)
local was = {
parent = button:GetParent(), strata = button:GetFrameStrata(), level = button:GetFrameLevel(),
setPoint = rawget(button, "SetPoint"), clearPoints = rawget(button, "ClearAllPoints"),
setParent = rawget(button, "SetParent"),
}
remember(button)
collected[button] = was
order[#order + 1] = button
button:SetParent(drawer)
button:ClearAllPoints()
button.SetPoint, button.ClearAllPoints, button.SetParent = noop, noop, noop
if not hookedButtons[button] then
hookedButtons[button] = true
-- A left click on a button in the drawer closes it (after the button has done its click).
-- Right clicks often open the addon's menu next to its button: the drawer stays for those.
button:HookScript("OnMouseUp", function(_, mouse)
if collected[button] and mouse == "LeftButton" and module.db.closeOnClick and drawer and drawer:IsShown() then
-- Not when the click opened a menu: it belongs to the button, and hiding the drawer
-- (and so the button) would close it at once.
C_Timer.After(0, function()
if not menuOpen() then
drawer:Hide()
end
end)
end
end)
-- LibDBIcon fades its buttons out a second after the mouse leaves when they're set to show
-- only on mouseover (Leatrix Plus's Hide Addon Buttons does that). In the drawer that left
-- them dim or gone: keep them fully shown while they're in it.
-- Whatever turns a collected button's alpha down (a fade, the addon itself), it's put back.
local forcing = false
hooksecurefunc(button, "SetAlpha", function(self, alpha)
if collected[button] and not forcing and type(alpha) == "number" and alpha < 1 then
forcing = true
self:SetAlpha(1)
forcing = false
end
end)
-- LibDBIcon puts its buttons back on MEDIUM strata, level 8; the drawer sits just under that, so
-- its dark box stays behind them. Keep any other button at least as high while in the drawer.
local raising = false
local function raise(self)
if collected[button] and not raising and drawer then
raising = true
setLayer(self, BUTTON_STRATA, self:GetFrameLevel() < BUTTON_LEVEL and BUTTON_LEVEL or nil)
raising = false
end
end
hooksecurefunc(button, "SetFrameStrata", raise)
hooksecurefunc(button, "SetFrameLevel", raise)
local fade = rawget(button, "fadeOut")
if type(fade) == "table" and type(fade.Play) == "function" then
hooksecurefunc(fade, "Play", function(self)
if collected[button] then
self:Stop()
button:SetAlpha(1)
end
end)
end
button:HookScript("OnShow", function()
if collected[button] then
layout()
end
end)
button:HookScript("OnHide", function()
if collected[button] then
layout()
end
end)
end
end
local function release(button)
local was = collected[button]
if not was then
return
end
collected[button] = nil
button.SetPoint, button.ClearAllPoints, button.SetParent = was.setPoint, was.clearPoints, was.setParent
button:SetParent(was.parent)
setLayer(button, was.strata, was.level)
restore(button)
end
-- A note of how each button in the drawer looks (alpha, layer, whether its pictures are grayed),
-- saved as drawerCheck, so a button that still looks dim can be told apart.
local function describe(button)
local name = button.GetName and button:GetName() or "?"
local parts = { name, format("a=%.2f ea=%.2f", button:GetAlpha(), button:GetEffectiveAlpha()),
button:GetFrameStrata() .. ":" .. button:GetFrameLevel() }
for i = 1, select("#", button:GetRegions()) do
local region = select(i, button:GetRegions())
if region and region.IsObjectType and region:IsObjectType("Texture") and region:IsShown() then
local r, g, b, a = region:GetVertexColor()
local gray = region.IsDesaturated and region:IsDesaturated()
if gray or (r and (r < 0.9 or g < 0.9 or b < 0.9)) or (region:GetAlpha() < 0.95) or (a and a < 0.95) then
parts[#parts + 1] = format("%s[%s v=%.2f,%.2f,%.2f,%.2f a=%.2f]", region:GetDrawLayer() or "?",
gray and "gray" or "", r or -1, g or -1, b or -1, a or -1, region:GetAlpha())
end
end
end
return table.concat(parts, " ")
end
local function noteDrawer()
local lines = {}
for _, button in ipairs(order) do
if collected[button] and button:IsShown() then
local ok, line = pcall(describe, button)
lines[#lines + 1] = ok and line or ("error " .. tostring(line))
end
end
module.db.drawerCheck = lines
end
module.noteDrawer = noteDrawer
local function shownButtons()
local list = {}
for _, button in ipairs(order) do
if collected[button] and button:IsShown() then
list[#list + 1] = button
end
end
return list
end
local function placeDrawer()
drawer:ClearAllPoints()
local x = Minimap:GetCenter()
local width = UIParent:GetWidth()
local right = type(x) == "number" and type(width) == "number" and x > width / 2
local top = (module.db.corner or ""):find("^TOP")
local vertical = top and "TOP" or "BOTTOM"
if right then
drawer:SetPoint(vertical .. "RIGHT", Minimap, vertical .. "LEFT", -4, 0)
else
drawer:SetPoint(vertical .. "LEFT", Minimap, vertical .. "RIGHT", 4, 0)
end
end
function layout()
if not drawer then
return
end
local list = shownButtons()
local columns = max(1, min(module.db.columns or 6, #list))
local rows = ceil(#list / columns)
for i, button in ipairs(list) do
local col, row = (i - 1) % columns, ceil(i / columns) - 1
local was = collected[button]
local clear = was.clearPoints or getmetatable(button).__index.ClearAllPoints
local place = was.setPoint or getmetatable(button).__index.SetPoint
clear(button)
place(button, "CENTER", drawer, "TOPLEFT", PAD + CELL * col + CELL / 2, -(PAD + CELL * row + CELL / 2))
setLayer(button, BUTTON_STRATA, button:GetFrameLevel() < BUTTON_LEVEL and BUTTON_LEVEL or nil)
button:SetAlpha(1)
end
drawer:SetSize(max(1, columns) * CELL + PAD * 2, max(1, rows) * CELL + PAD * 2)
if collector then
collector.count:SetText(#list > 0 and #list or "")
collector:SetShown(module.enabled and module.db.collect and #list > 0)
end
if #list == 0 then
drawer:Hide()
end
end
local function scan()
if not (module.enabled and module.db.collect and drawer) then
return
end
local found = false
for _, holder in ipairs({ Minimap, global("MinimapBackdrop") }) do
if type(holder) == "table" and holder.GetChildren then
for i = 1, select("#", holder:GetChildren()) do
local child = select(i, holder:GetChildren())
if isCandidate(child) then
collect(child)
found = true
end
end
end
end
if found or collector then
layout()
end
end
local closeWait = 0
local function drawerUpdate(self, elapsed)
if not module.db.autoClose or self:IsMouseOver() or (collector and collector:IsMouseOver()) then
closeWait = 0
return
end
closeWait = closeWait + elapsed
if closeWait > 1 then
self:Hide()
end
end
local function makeDrawer()
drawer = CreateFrame("Frame", "MyForeverSuiteMinimapDrawer", UIParent, "BackdropTemplate")
-- On the layer LibDBIcon keeps its buttons on (MEDIUM, level 8), just under them: whatever
-- layer an addon puts its button back on, the drawer's dark box stays behind it.
drawer:SetFrameStrata(BUTTON_STRATA)
drawer:SetFrameLevel(DRAWER_LEVEL)
drawer:SetClampedToScreen(true)
drawer:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
drawer:SetBackdropColor(0.05, 0.05, 0.05, 0.85)
drawer:SetBackdropBorderColor(0, 0, 0, 1)
-- Anchored from the start: a button in the closed drawer must still have a position, or an
-- addon that reads it (WIM's minimap icon does GetLeft() * scale) errors on nil.
placeDrawer()
drawer:Hide()
drawer:SetScript("OnShow", function()
closeWait = 0
layout()
C_Timer.After(0.5, noteDrawer)
end)
drawer:SetScript("OnUpdate", drawerUpdate)
end
local function collectorTooltip(self)
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
GameTooltip:SetText(L.COMPACTMINIMAP_COLLECTOR)
GameTooltip:AddLine(L.COMPACTMINIMAP_COLLECTOR_HINT, 0.2, 1, 0.2)
GameTooltip:Show()
end
local function makeCollector()
collector = CreateFrame("Button", "MyForeverSuiteCollectorButton", Minimap)
collector:SetSize(18, 18)
collector:SetFrameLevel(Minimap:GetFrameLevel() + 8)
local back = collector:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints()
back:SetColorTexture(0, 0, 0, 0.6)
local icon = collector:CreateTexture(nil, "ARTWORK")
icon:SetPoint("TOPLEFT", 1, -1)
icon:SetPoint("BOTTOMRIGHT", -1, 1)
icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_10")
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
collector:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
collector.count = collector:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
collector.count:SetPoint("BOTTOMRIGHT", 1, -1)
collector:SetScript("OnClick", function()
if drawer:IsShown() then
drawer:Hide()
else
placeDrawer()
layout()
drawer:Show()
end
end)
collector:SetScript("OnEnter", collectorTooltip)
collector:SetScript("OnLeave", GameTooltip_Hide)
collector:Hide()
end
local function placeCollector()
local corner = module.db.corner
local inset = INSET[corner] or INSET.BOTTOMRIGHT
collector:ClearAllPoints()
collector:SetPoint(corner, Minimap, corner, inset[1], inset[2])
end
local function releaseAll()
for i = #order, 1, -1 do
release(order[i])
order[i] = nil
end
if drawer then
drawer:Hide()
end
if collector then
collector:Hide()
end
local LibStub = global("LibStub")
local icons = type(LibStub) == "table" and LibStub("LibDBIcon-1.0", true)
if icons and icons.objects and icons.Refresh then
for name in pairs(icons.objects) do
pcall(icons.Refresh, icons, name)
end
end
end
local rescans = 0
local function rescanLater()
rescans = rescans + 1
local mine = rescans
for _, delay in ipairs({ 1, 4, 10, 25 }) do
C_Timer.After(delay, function()
if mine == rescans then
scan()
end
end)
end
end
local function applyCollector()
if module.enabled and module.db.collect then
if not drawer then
makeDrawer()
makeCollector()
end
placeCollector()
scan()
rescanLater()
else
releaseAll()
end
end
local iconCallbacks = {}
local function watchLibDBIcon()
local LibStub = global("LibStub")
local icons = type(LibStub) == "table" and LibStub("LibDBIcon-1.0", true)
if icons and icons.RegisterCallback and not iconCallbacks.done then
iconCallbacks.done = true
icons.RegisterCallback(iconCallbacks, "LibDBIcon_IconCreated", function()
C_Timer.After(0, scan)
end)
end
end
-- A note of the small icons that show on top of the minimap (name, size, pictures), saved as
-- iconCheck, so one that should be hidden (the sun and moon) can be named here.
local function overMinimap(frame)
local left, bottom, width, height = frame:GetRect()
local mLeft, mBottom, mWidth, mHeight = Minimap:GetRect()
if type(left) ~= "number" or type(mLeft) ~= "number" then
return false
end
return left < mLeft + mWidth and left + width > mLeft and bottom < mBottom + mHeight and bottom + height > mBottom
end
local function iconLine(frame)
local width, height = frame:GetSize()
local parts = { format("%s %dx%d %s", nameOf(frame) or "?", width, height, frame:GetFrameStrata()) }
for i = 1, select("#", frame:GetRegions()) do
local region = select(i, frame:GetRegions())
if region and region.IsObjectType and region:IsObjectType("Texture") and region:IsShown() then
local atlas = region.GetAtlas and region:GetAtlas()
parts[#parts + 1] = tostring(atlas or region:GetTexture())
end
end
return table.concat(parts, " ")
end
local function noteIcons()
local lines, seen = {}, {}
local function walk(frame, depth)
for i = 1, select("#", frame:GetChildren()) do
local child = select(i, frame:GetChildren())
if child and not seen[child] and child:IsVisible() and not collected[child] then
seen[child] = true
local width, height = child:GetSize()
if type(width) == "number" and width >= 10 and width <= 70 and height >= 10 and height <= 70
and overMinimap(child) then
local ok, line = pcall(iconLine, child)
lines[#lines + 1] = ok and line or tostring(line)
elseif depth < 3 then
walk(child, depth + 1)
end
end
end
end
for _, root in ipairs({ global("MinimapCluster"), Minimap, global("MinimapBackdrop"), UIParent }) do
if type(root) == "table" and root.GetChildren then
pcall(walk, root, root == UIParent and 3 or 1)
end
end
local gameTime = global("GameTimeFrame")
if type(gameTime) == "table" and gameTime.GetParent then
local parent = gameTime:GetParent()
lines[#lines + 1] = format("GameTimeFrame parent=%s visible=%s", parent and nameOf(parent) or "nil",
tostring(gameTime:IsVisible()))
end
module.db.iconCheck = lines
end
module.noteIcons = noteIcons
local function onEnteringWorld()
applyLook()
scan()
-- The client may add its indicator a moment after login.
-- Other addons (Leatrix Plus) rearrange the minimap after login too: hide again after them.
C_Timer.After(3, function()
if module.enabled then
applyLook()
C_Timer.After(1, noteIcons)
end
end)
end
-- Unread mail: the game's own icon sits in its indicator frame, which can follow the hidden cluster
-- out of sight. Ours shows in the top-right corner instead, only while there is unread mail and the
-- game's own icon isn't visible.
local MAIL_FRAMES = { "MiniMapMailFrame", "MinimapCluster.IndicatorFrame.MailFrame" }
local mailIcon
local function blizzardMailShown()
for _, name in ipairs(MAIL_FRAMES) do
local frame = global(name)
if type(frame) == "table" and frame.IsVisible and frame:IsVisible() then
return true
end
end
return false
end
local function updateMail()
local has = module.enabled and _G.HasNewMail and _G.HasNewMail()
if has and not blizzardMailShown() then
if not mailIcon then
mailIcon = CreateFrame("Frame", nil, Minimap)
mailIcon:SetSize(18, 18)
mailIcon:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", -2, -2)
local texture = mailIcon:CreateTexture(nil, "OVERLAY")
texture:SetAllPoints()
texture:SetTexture("Interface\\Minimap\\Tracking\\Mailbox")
end
mailIcon:SetFrameLevel(Minimap:GetFrameLevel() + BUTTON_LEVEL)
mailIcon:Show()
elseif mailIcon then
mailIcon:Hide()
end
end
module.internal = module.internal or {}
module.internal.UpdateMail = updateMail
module.internal.MailIcon = function() return mailIcon end
local function updateMailSoon()
C_Timer.After(0.5, updateMail)
end
local function placeClock()
if module.enabled then
applyLook()
end
end
function module:OnEnable()
if blizzardWheel == nil then
blizzardWheel = Minimap:GetScript("OnMouseWheel") ~= nil
end
self:HookScript(Minimap, "OnMouseWheel", onWheel)
self:HookScript(Minimap, "OnEnter", onMinimapEnter)
self:HookScript(Minimap, "OnLeave", onMinimapLeave)
self:On("PLAYER_ENTERING_WORLD", onEnteringWorld)
self:On("ZONE_CHANGED", updateZone)
self:On("ZONE_CHANGED_INDOORS", updateZone)
self:On("ZONE_CHANGED_NEW_AREA", updateZone)
self:On("ZONE_CHANGED_NEW_AREA", function()
local db = self.db
applyRings(db.hideRings and true or false)
applyRingScale((db.square or db.hideRings) and true or false)
end)
applyLook()
watchLibDBIcon()
applyCollector()
for _, event in ipairs({ "UPDATE_PENDING_MAIL", "MAIL_INBOX_UPDATE", "MAIL_CLOSED", "PLAYER_ENTERING_WORLD" }) do
self:On(event, updateMailSoon)
end
updateMailSoon()
-- The clock can load after this: place it when it does.
ns.AddOns.WhenLoaded("Blizzard_TimeManager", placeClock)
registerMover()
end
function module:OnDisable()
if mover then
ns.EditMode.Unregister(mover)
mover:Hide()
end
ns.AddOns.Cancel("Blizzard_TimeManager", placeClock)
applyLook()
releaseAll()
updateMail()
end
function module:OnOptionChanged(key)
applyLook()
updateMailSoon()
if key == "collect" or key == "corner" or key == "columns" or key == "autoClose" then
applyCollector()
end
end
