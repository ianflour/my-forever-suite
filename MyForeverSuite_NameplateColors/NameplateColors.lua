local _, ns = ...
local type, tostring, setmetatable = type, tostring, setmetatable
local UnitIsPlayer, UnitCanAttack, UnitIsTapDenied, UnitExists = UnitIsPlayer, UnitCanAttack, UnitIsTapDenied, UnitExists
local UnitInParty, UnitThreatSituation, UnitThreatLeadSituation = UnitInParty, UnitThreatSituation, UnitThreatLeadSituation
local C_NamePlate = C_NamePlate
local UnitClassification, UnitIsBossMob, UnitHasPowerType = UnitClassification, UnitIsBossMob, UnitHasPowerType
local L = ns.L
local readable = ns.IsReadable
local module = ns.NewModule("NameplateColors", L.NAMEPLATECOLORS_DESC, {
enabled = false,
boss = "purple",
rare = "lightblue",
elite = "orange",
caster = "blue",
preview = "off",
})
module.title = L.NAMEPLATECOLORS_TITLE
module.category = "units"
module.added = "1.10.0"
module.quickToggle = "nameplates"
local COLORS = {
purple = { 0.70, 0.30, 0.95 },
lightblue = { 0.45, 0.80, 1.00 },
blue = { 0.30, 0.50, 1.00 },
orange = { 1.00, 0.55, 0.10 },
yellow = { 1.00, 0.90, 0.20 },
green = { 0.30, 0.90, 0.35 },
pink = { 1.00, 0.50, 0.80 },
white = { 1.00, 1.00, 1.00 },
}
local CHOICES = {
{ "off", L.NAMEPLATECOLORS_OFF },
{ "purple", L.PLATES_COLOR_PURPLE },
{ "lightblue", L.NAMEPLATECOLORS_LIGHT_BLUE },
{ "blue", L.PLATES_COLOR_BLUE },
{ "orange", L.PLATES_COLOR_ORANGE },
{ "yellow", L.PLATES_COLOR_YELLOW },
{ "green", L.PLATES_COLOR_GREEN },
{ "pink", L.PLATES_COLOR_PINK },
{ "white", L.PLATES_COLOR_WHITE },
}
module.options = {
{ key = "boss", name = L.NAMEPLATECOLORS_BOSS, description = L.NAMEPLATECOLORS_BOSS_DESC, choices = CHOICES },
{ key = "rare", name = L.NAMEPLATECOLORS_RARE, description = L.NAMEPLATECOLORS_RARE_DESC, choices = CHOICES },
{ key = "elite", name = L.NAMEPLATECOLORS_ELITE, description = L.NAMEPLATECOLORS_ELITE_DESC, choices = CHOICES },
{ key = "caster", name = L.NAMEPLATECOLORS_CASTER, description = L.NAMEPLATECOLORS_CASTER_DESC,
choices = CHOICES },
{ key = "preview", name = L.NAMEPLATECOLORS_PREVIEW, description = L.NAMEPLATECOLORS_PREVIEW_DESC,
choices = {
{ "off", L.NAMEPLATECOLORS_OFF },
{ "boss", L.NAMEPLATECOLORS_BOSS },
{ "rare", L.NAMEPLATECOLORS_RARE },
{ "elite", L.NAMEPLATECOLORS_ELITE },
{ "caster", L.NAMEPLATECOLORS_CASTER },
},
section = L.SAMPLE_SECTION },
}
module.notice = { text = L.NAMEPLATECOLORS_THREAT, description = L.NAMEPLATECOLORS_THREAT_DESC }
local weak = { __mode = "k" }
local unitOf = setmetatable({}, weak)
local frameOf = setmetatable({}, weak)
local blizzardColor = setmetatable({}, weak)
local painted = setmetatable({}, weak)
local painting = false
local function read(value)
if readable(value) then
return value
end
return nil
end
local function isEnemyNpc(unit)
return read(UnitIsPlayer(unit)) == false and read(UnitCanAttack("player", unit)) == true
end
local function kindOf(unit)
local db = module.db
if not isEnemyNpc(unit) then
return nil
end
local classification = read(UnitClassification(unit))
if type(classification) ~= "string" then
return nil
end
local boss, rare, elite, caster = COLORS[db.boss], COLORS[db.rare], COLORS[db.elite], COLORS[db.caster]
if boss and (classification == "worldboss" or UnitIsBossMob and read(UnitIsBossMob(unit)) == true) then
return "boss"
elseif rare and (classification == "rare" or classification == "rareelite") then
return "rare"
elseif elite and (classification == "elite" or classification == "rareelite") then
return "elite"
end
local mana = Enum and Enum.PowerType and Enum.PowerType.Mana
if caster and UnitHasPowerType and mana and read(UnitHasPowerType(unit, mana)) == true then
return "caster"
end
return nil
end
local function isThreat(situation)
if not readable(situation) then
return true
end
return type(situation) == "number" and situation > 0
end
local function showsThreat(bar, unit)
local frame = frameOf[bar]
if not (frame and frame.displayThreatHealthBarColor) then
return false
end
if read(UnitInParty("player")) == false then
return false
end
return isThreat(UnitThreatSituation("player", unit))
or (UnitThreatLeadSituation ~= nil and isThreat(UnitThreatLeadSituation("player", unit)))
end
local function restore(bar)
local old = blizzardColor[bar]
painted[bar] = nil
if old then
painting = true
bar:SetStatusBarColor(old[1], old[2], old[3])
painting = false
end
end
local function paint(bar)
local unit = unitOf[bar]
if not unit then
return
end
if not blizzardColor[bar] then
local r, g, b = bar:GetStatusBarColor()
blizzardColor[bar] = { r, g, b }
end
local kind
local forced = module.db.preview
if forced ~= "off" then
kind = isEnemyNpc(unit) and forced or nil
else
kind = kindOf(unit)
end
local tapped = read(UnitIsTapDenied(unit))
if not kind or tapped ~= false or showsThreat(bar, unit) then
if painted[bar] then
restore(bar)
end
return
end
local color = COLORS[module.db[kind]] or COLORS[module.defaults[kind]]
painting = true
bar:SetStatusBarColor(color[1], color[2], color[3])
painting = false
painted[bar] = true
end
local function onColored(bar, r, g, b)
if painting or not unitOf[bar] then
return
end
local old = blizzardColor[bar]
if old then
old[1], old[2], old[3] = r, g, b
else
blizzardColor[bar] = { r, g, b }
end
paint(bar)
end
local function barOf(frame)
local container = ns.Nameplates.Parts(frame).container
local bar = frame.healthBar or container and container.healthBar
return bar and bar.SetStatusBarColor and bar.GetStatusBarColor and bar or nil
end
local handlers = {
OnAdded = function(unit, frame)
local bar = barOf(frame)
if bar then
unitOf[bar], frameOf[bar] = unit, frame
module:Hook(bar, "SetStatusBarColor", onColored)
paint(bar)
end
end,
OnRemoved = function(_, frame)
local bar = barOf(frame)
if bar then
if painted[bar] then
restore(bar)
end
unitOf[bar], frameOf[bar], blizzardColor[bar] = nil, nil, nil
end
end,
}
local function shown(value)
if not readable(value) then
return "secret"
end
return tostring(value)
end
local function printTarget()
local unit = "target"
if not UnitExists(unit) then
ns.Print(L.NAMEPLATECOLORS_PRINT_NONE)
return
end
local mana = Enum and Enum.PowerType and Enum.PowerType.Mana
local frame = ns.Nameplates.FrameFor(unit)
local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
local bar = (frame and barOf(frame)) or (plate and plate.UnitFrame and barOf(plate.UnitFrame))
ns.Print(L.NAMEPLATECOLORS_PRINT_LINE:format(
shown(UnitClassification(unit)),
UnitIsBossMob and shown(UnitIsBossMob(unit)) or "-",
UnitHasPowerType and mana and shown(UnitHasPowerType(unit, mana)) or "-",
shown(UnitIsTapDenied(unit)),
shown(UnitCanAttack("player", unit)),
shown(UnitIsPlayer(unit)),
bar and frameOf[bar] and tostring(showsThreat(bar, unit)) or "-",
tostring(kindOf(unit))))
end
module.debugActions = {
{
name = L.NAMEPLATECOLORS_PRINT, button = L.NAMEPLATECOLORS_PRINT_BUTTON,
description = L.NAMEPLATECOLORS_PRINT_DESC, section = L.DEBUG_SECTION_DIAGNOSTICS, fn = printTarget,
},
}
local function repaint()
ns.Nameplates.ForEach(function(_, frame)
local bar = barOf(frame)
if bar then
paint(bar)
end
end)
end
local function onUnitChanged(_, unit)
local frame = unit and ns.Nameplates.FrameFor(unit)
local bar = frame and barOf(frame)
if bar then
paint(bar)
end
end
function module:OnEnable()
ns.Nameplates.Register(self, handlers)
self:On("UNIT_FACTION", onUnitChanged)
self:On("GROUP_ROSTER_UPDATE", repaint)
if ns.HasEvent("UNIT_CLASSIFICATION_CHANGED") then
self:On("UNIT_CLASSIFICATION_CHANGED", onUnitChanged)
end
end
function module:OnDisable()
ns.Nameplates.Unregister(self)
end
function module:OnOptionChanged()
if self.enabled then
repaint()
end
end
