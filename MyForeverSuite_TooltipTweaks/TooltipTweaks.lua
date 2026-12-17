local _, ns = ...
local format, pcall, type = string.format, pcall, type
local InCombatLockdown, UnitClass, UnitExists, UnitIsPlayer, UnitName =
InCombatLockdown, UnitClass, UnitExists, UnitIsPlayer, UnitName
local L = ns.L
local Keys = ns.Keys
local module = ns.NewModule("TooltipTweaks", L.TOOLTIPTWEAKS_DESC, {
enabled = false,
anchor = "default",
hideInCombat = false,
showKey = "shift",
classNames = true,
targetLine = true,
hideHealthBar = false,
scale = 100,
})
module.title = L.TOOLTIPTWEAKS_TITLE
module.category = "interface"
module.added = "1.12.0"
local PLACE, UNITS = L.TOOLTIPTWEAKS_SECTION_PLACE, L.TOOLTIPTWEAKS_SECTION_UNITS
module.options = {
{ key = "anchor", name = L.TOOLTIPTWEAKS_ANCHOR, description = L.TOOLTIPTWEAKS_ANCHOR_DESC, section = PLACE,
choices = {
{ "default", L.TOOLTIPTWEAKS_ANCHOR_DEFAULT },
{ "world", L.TOOLTIPTWEAKS_ANCHOR_WORLD },
{ "cursor", L.TOOLTIPTWEAKS_ANCHOR_CURSOR },
} },
{ key = "scale", name = L.TOOLTIPTWEAKS_SCALE, description = L.TOOLTIPTWEAKS_SCALE_DESC, section = PLACE,
min = 60, max = 160, step = 5, format = "%d%%" },
{ key = "hideInCombat", name = L.TOOLTIPTWEAKS_HIDE_COMBAT, description = L.TOOLTIPTWEAKS_HIDE_COMBAT_DESC,
section = PLACE },
Keys.Option("showKey", L.TOOLTIPTWEAKS_SHOW_KEY, L.TOOLTIPTWEAKS_SHOW_KEY_DESC, PLACE),
{ key = "classNames", name = L.TOOLTIPTWEAKS_CLASS_NAMES, description = L.TOOLTIPTWEAKS_CLASS_NAMES_DESC,
section = UNITS },
{ key = "targetLine", name = L.TOOLTIPTWEAKS_TARGET, description = L.TOOLTIPTWEAKS_TARGET_DESC,
section = UNITS },
{ key = "hideHealthBar", name = L.TOOLTIPTWEAKS_HIDE_HEALTH, description = L.TOOLTIPTWEAKS_HIDE_HEALTH_DESC,
section = UNITS },
}
local UNIT = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
local function tooltipUnit(tooltip)
if not (tooltip and tooltip.GetUnit) then
return nil
end
local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
if ok and ns.IsText(unit) and ns.IsTrue(UnitExists(unit)) then
return unit
end
end
local function classColor(unit)
if not ns.IsTrue(UnitIsPlayer(unit)) then
return nil
end
local _, class = UnitClass(unit)
if not ns.IsText(class) then
return nil
end
local function from(colors)
local color = type(colors) == "table" and colors[class]
return type(color) == "table" and type(color.r) == "number" and color or nil
end
return from(CUSTOM_CLASS_COLORS) or from(RAID_CLASS_COLORS)
end
module.classColor = classColor
local function targetText(unit)
local target = unit .. "target"
if not ns.IsTrue(UnitExists(target)) then
return nil
end
if ns.IsTrue(UnitIsUnit and UnitIsUnit(target, "player")) then
return format(L.TOOLTIPTWEAKS_TARGET_LINE, L.TOOLTIPTWEAKS_YOU), 1, 0.3, 0.3
end
local name = UnitName(target)
if not ns.IsText(name) then
return nil
end
local color = classColor(target)
if color then
return format(L.TOOLTIPTWEAKS_TARGET_LINE, name), color.r, color.g, color.b
end
return format(L.TOOLTIPTWEAKS_TARGET_LINE, name), 1, 1, 1
end
module.targetText = targetText
local function onUnit(tooltip)
if tooltip ~= GameTooltip then
return
end
local db = module.db
if db.hideInCombat and InCombatLockdown() and not Keys.IsDown(db.showKey) then
tooltip:Hide()
return
end
local unit = tooltipUnit(tooltip)
if not unit then
return
end
if db.classNames then
local color = classColor(unit)
local line = _G.GameTooltipTextLeft1
if color and line then
line:SetTextColor(color.r, color.g, color.b)
end
end
if db.targetLine then
local text, r, g, b = targetText(unit)
if text then
tooltip:AddLine(text, r, g, b)
end
end
end
local function onDefaultAnchor(tooltip, parent)
local anchor = module.db.anchor
if anchor == "default" or tooltip ~= GameTooltip then
return
end
if anchor == "world" and parent ~= UIParent then
return
end
tooltip:SetOwner(parent, "ANCHOR_CURSOR")
end
local function apply()
local on = module.enabled
if GameTooltip then
GameTooltip:SetScale(on and module.db.scale / 100 or 1)
end
local bar = _G.GameTooltipStatusBar
if bar then
bar:SetAlpha(on and module.db.hideHealthBar and 0 or 1)
end
end
module.apply = apply
function module:OnEnable()
if UNIT then
self:TooltipPostCall(UNIT, onUnit)
end
self:Hook("GameTooltip_SetDefaultAnchor", onDefaultAnchor)
apply()
end
module.OnDisable = apply
module.OnOptionChanged = apply
