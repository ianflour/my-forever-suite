local _, ns = ...
local select, ipairs, type, tostring, floor = select, ipairs, type, tostring, math.floor
local CreateFrame, UnitClass, UnitPowerMax, GetComboPoints = CreateFrame, UnitClass, UnitPowerMax, GetComboPoints
local GetTime, GetShapeshiftFormID = GetTime, GetShapeshiftFormID
local C_NamePlate, C_Texture = C_NamePlate, C_Texture
local L = ns.L
local HasAtlas = ns.Frames.HasAtlas
local PLAIN = {
red = "Interface\\COMMON\\Indicator-Red",
yellow = "Interface\\COMMON\\Indicator-Yellow",
green = "Interface\\COMMON\\Indicator-Green",
}
local SOCKETED = {}
if HasAtlas("ComboPoints-ComboPoint") and HasAtlas("ComboPoints-PointBg") then
SOCKETED.classic = {
gap = 2,
empty = { { "ComboPoints-PointBg" } },
full = { { "ComboPoints-ComboPoint" } },
}
elseif HasAtlas("ClassOverlay-ComboPoint") and HasAtlas("ClassOverlay-ComboPoint-Off") then
SOCKETED.classic = {
gap = 2,
empty = { { "ClassOverlay-ComboPoint-Off" } },
full = { { "ClassOverlay-ComboPoint" } },
}
end
if HasAtlas("uf-roguecp-bg") and HasAtlas("uf-roguecp-bg-dis") then
local function rogue(icon)
return {
gap = 4,
empty = { { "uf-roguecp-bg-shadow", 0, -4 }, { "uf-roguecp-bg-dis" } },
full = { { "uf-roguecp-bg" }, { icon } },
}
end
if HasAtlas("uf-roguecp-icon-red") then
SOCKETED.rogue = rogue("uf-roguecp-icon-red")
end
if HasAtlas("uf-roguecp-icon-blue") then
SOCKETED.rogueBlue = rogue("uf-roguecp-icon-blue")
end
end
local ICON_CHOICES = {}
for _, choice in ipairs({
{ "classic", L.NAMEPLATECOMBO_ICON_CLASSIC },
{ "rogue", L.NAMEPLATECOMBO_ICON_ROGUE },
{ "rogueBlue", L.NAMEPLATECOMBO_ICON_ROGUE_BLUE },
{ "red", L.PLATES_COLOR_RED },
{ "yellow", L.PLATES_COLOR_YELLOW },
{ "green", L.PLATES_COLOR_GREEN },
}) do
if SOCKETED[choice[1]] or PLAIN[choice[1]] then
ICON_CHOICES[#ICON_CHOICES + 1] = choice
end
end
local module = ns.NewModule("NameplateComboPoints", L.NAMEPLATECOMBO_DESC, {
enabled = false,
icon = ICON_CHOICES[1][1],
position = "below",
size = 100,
preview = false,
})
module.title = L.NAMEPLATECOMBO_TITLE
module.category = "units"
module.added = "1.10.0"
module.quickToggle = "nameplates"
module.options = {
{ key = "icon", name = L.NAMEPLATECOMBO_ICON, description = L.NAMEPLATECOMBO_ICON_DESC, choices = ICON_CHOICES },
{
key = "position", name = L.NAMEPLATECOMBO_POSITION, description = L.NAMEPLATECOMBO_POSITION_DESC,
choices = {
{ "above", L.NAMEPLATECOMBO_POSITION_ABOVE },
{ "below", L.NAMEPLATECOMBO_POSITION_BELOW },
},
},
{
key = "size", name = L.NAMEPLATECOMBO_SIZE, description = L.NAMEPLATECOMBO_SIZE_DESC,
min = 50, max = 200, step = 10, format = "%d%%",
},
{ key = "preview", name = L.NAMEPLATECOMBO_PREVIEW, description = L.NAMEPLATECOMBO_PREVIEW_DESC,
section = L.SAMPLE_SECTION },
}
function module:IsAvailable()
if not (GetComboPoints and C_NamePlate) then
return false
end
local class = select(2, UnitClass("player"))
local debug = ns.modules.Debug
return class == "ROGUE" or class == "DRUID" or (debug and debug.db and debug.db.enabled) or false
end
local BAR_SCALE = 0.5
local POINT = 20
local PLAIN_POINT, PLAIN_GAP = 14, 2
local ROOM = 8
local DEFAULT_MAX = 5
local OFFSET = 2
local OFFSET_BELOW = 6
local BLANK = "Interface\\Buttons\\WHITE8x8"
local holder
local points = {}
local gate
local bars = {}
local function maxPoints()
local power = Enum and Enum.PowerType and Enum.PowerType.ComboPoints
local most = power and UnitPowerMax("player", power)
if ns.IsReadable(most) and type(most) == "number" and most > 0 and most <= 10 then
return most
end
return DEFAULT_MAX
end
local function unseenBar(from, to)
local bar = CreateFrame("StatusBar", nil, holder)
bar:SetStatusBarTexture(BLANK)
bar:GetStatusBarTexture():SetAlpha(0)
bar:SetMinMaxValues(from, to)
bar:SetValue(from)
bars[#bars + 1] = bar
return bar
end
local function clipOver(bar)
local fill = bar:GetStatusBarTexture()
local clip = CreateFrame("Frame", nil, holder)
clip:SetClipsChildren(true)
clip:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, ROOM)
clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, -ROOM)
return clip
end
local function build()
if holder then
return
end
holder = CreateFrame("Frame")
holder:Hide()
holder:SetIgnoreParentScale(true)
gate = unseenBar(0, 1)
gate:SetPoint("TOPLEFT", -ROOM, 0)
gate:SetPoint("BOTTOMRIGHT", ROOM, 0)
local sockets = clipOver(gate)
for i = 1, maxPoints() do
local slot = CreateFrame("Frame", nil, holder)
local dot = CreateFrame("StatusBar", nil, slot)
dot:SetAllPoints(slot)
dot:SetMinMaxValues(i - 1, i)
dot:SetValue(0)
bars[#bars + 1] = dot
local bar = unseenBar(i - 1, i)
bar:SetAllPoints(slot)
local full = clipOver(bar)
full:SetFrameLevel(sockets:GetFrameLevel() + 1)
points[i] = { slot = slot, dot = dot, bar = bar, empty = sockets, full = full, art = {} }
end
end
local function dress(point, key, layers)
local parent = point[key]
for i, layer in ipairs(layers) do
local name = key .. i
local texture = point.art[name]
if not texture then
texture = parent:CreateTexture(nil, "ARTWORK", nil, i)
if texture.SetSnapToPixelGrid then
texture:SetSnapToPixelGrid(false)
texture:SetTexelSnappingBias(0)
end
point.art[name] = texture
end
local atlas = layer[1]
local info = C_Texture.GetAtlasInfo(atlas)
texture:SetAtlas(HasAtlas(atlas .. "-2x") and atlas .. "-2x" or atlas)
texture:SetSize(info and info.width or POINT, info and info.height or POINT)
texture:ClearAllPoints()
texture:SetPoint("CENTER", point.slot, "CENTER", layer[2] or 0, layer[3] or 0)
texture:Show()
end
end
local function applyLook()
local look = module.db.icon
local socketed = SOCKETED[look]
local size = socketed and POINT or PLAIN_POINT
local gap = socketed and socketed.gap or PLAIN_GAP
holder:SetSize(#points * size + (#points - 1) * gap, size)
for i, point in ipairs(points) do
point.slot:SetSize(size, size)
point.slot:ClearAllPoints()
point.slot:SetPoint("LEFT", (i - 1) * (size + gap), 0)
for _, texture in pairs(point.art) do
texture:Hide()
end
if socketed then
dress(point, "empty", socketed.empty)
dress(point, "full", socketed.full)
else
point.dot:SetStatusBarTexture(PLAIN[look] or PLAIN.red)
end
point.dot:SetShown(not socketed)
point.bar:SetShown(socketed ~= nil)
point.full:SetShown(socketed ~= nil)
end
gate:SetShown(socketed ~= nil)
points[1].empty:SetShown(socketed ~= nil)
holder:SetScale(BAR_SCALE * module.db.size / 100)
end
-- Druids: the sockets only in Cat Form, or while points are still on the target after shifting out.
-- A secret count outside Cat Form counts as none (combo points outside it are rare).
local CAT_FORM = 1
local isDruid = select(2, UnitClass("player")) == "DRUID"
local function druidHides(count)
if not isDruid or module.db.preview then
return false
end
local form = GetShapeshiftFormID and GetShapeshiftFormID()
if ns.IsNumber(form) and form == CAT_FORM then
return false
end
return not (ns.IsNumber(count) and count > 0)
end
local function update()
if not holder or not holder:IsShown() then
return
end
local count
if module.db.preview then
count = floor(GetTime()) % (#points + 1)
else
count = GetComboPoints("player", "target")
end
holder:SetAlpha(druidHides(count) and 0 or 1)
for _, bar in ipairs(bars) do
bar:SetValue(count)
end
end
local sinceTick = 0
local function onUpdate(_, elapsed)
sinceTick = sinceTick + elapsed
if sinceTick >= 0.25 then
sinceTick = 0
update()
end
end
local function attach()
local plate = C_NamePlate.GetNamePlateForUnit("target")
local frame = plate and plate.UnitFrame
local parts = frame and ns.Nameplates.Parts(frame)
local container = parts and parts.container
if not container then
if holder then
holder:Hide()
end
return
end
build()
holder:SetParent(frame)
holder:ClearAllPoints()
if module.db.position == "below" then
holder:SetPoint("TOP", container, "BOTTOM", 0, -OFFSET_BELOW)
else
holder:SetPoint("BOTTOM", parts.name or container, "TOP", 0, OFFSET)
end
applyLook()
holder:SetFrameLevel(frame:GetFrameLevel() + 5)
holder:SetScript("OnUpdate", module.db.preview and onUpdate or nil)
holder:Show()
update()
end
local function printPoints()
local count = GetComboPoints("player", "target")
local plate = C_NamePlate.GetNamePlateForUnit("target")
ns.Print(L.NAMEPLATECOMBO_PRINT_LINE:format(
ns.IsReadable(count) and tostring(count) or "secret", maxPoints(),
tostring(plate ~= nil and plate.UnitFrame ~= nil)))
end
module.internal = { DruidHides = druidHides, SetDruid = function(on) isDruid = on end }
module.debugActions = {
{
name = L.NAMEPLATECOMBO_PRINT, button = L.NAMEPLATECOMBO_PRINT_BUTTON,
description = L.NAMEPLATECOMBO_PRINT_DESC, section = L.DEBUG_SECTION_DIAGNOSTICS, fn = printPoints,
},
}
-- Every plate that comes into view: only the target's needs the points (re-attaching and dressing
-- them for each one cost atlas lookups per plate in crowded places). A secret answer: attach anyway.
local function onAdded(unit)
local same = unit == nil or UnitIsUnit(unit, "target")
if not ns.IsReadable(same) or same then
attach()
end
end
local handlers = {
OnAdded = onAdded,
OnRemoved = function(_, frame)
if holder and holder:GetParent() == frame then
holder:Hide()
end
end,
}
function module:OnEnable()
ns.Nameplates.Register(self, handlers)
self:On("PLAYER_TARGET_CHANGED", attach)
self:OnUnit("UNIT_POWER_UPDATE", { "player" }, update)
self:OnUnit("UNIT_POWER_FREQUENT", { "player" }, update)
if isDruid then
self:On("UPDATE_SHAPESHIFT_FORM", update)
end
attach()
end
function module:OnDisable()
ns.Nameplates.Unregister(self)
if holder then
holder:Hide()
end
end
function module:OnOptionChanged()
if self.enabled then
attach()
end
end
