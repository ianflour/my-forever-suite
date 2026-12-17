local _, ns = ...
local ipairs, format, C_CVar, InCombatLockdown = ipairs, string.format, C_CVar, InCombatLockdown
local L = ns.L
local Units = ns.Units
local module = ns.NewModule("NpcNameplates", L.NPCNAMEPLATES_DESC, ns.FriendlyPlates.Defaults({
nameColor = "reaction",
titles = "always",
titleColor = "name",
skipPets = false,
skipTotems = false,
skipCompanions = false,
}))
module.title = L.NPCNAMEPLATES_TITLE
module.category = "units"
module.quickToggle = "nameplates"
ns.Migrate(5, function(db)
ns.FriendlyPlates.MigrateHealthBar(db.settings and db.settings.NpcNameplates)
end)
module.options = ns.FriendlyPlates.Options(L.NPCNAMEPLATES_HEALTH_BAR_DESC, {
{
key = "nameColor", name = L.PLATES_NAME_COLOR, description = L.NPCNAMEPLATES_NAME_COLOR_DESC,
choices = {
{ "green", L.PLATES_COLOR_GREEN },
{ "white", L.PLATES_COLOR_WHITE },
{ "reaction", L.PLATES_COLOR_REACTION },
},
section = L.PLATES_SECTION_NAME, changed = "1.10.0",
},
ns.PlateLabel.NameSizeOption(L.PLATES_SECTION_NAME),
{
key = "titles", name = L.NPCNAMEPLATES_TITLES, description = L.NPCNAMEPLATES_TITLES_DESC,
choices = ns.PlateLabel.SUBTITLE_CHOICES, section = L.NPCNAMEPLATES_SECTION_TITLE,
},
{
key = "titleColor", name = L.NPCNAMEPLATES_TITLE_COLOR, description = L.NPCNAMEPLATES_TITLE_COLOR_DESC,
choices = {
{ "name", L.NPCNAMEPLATES_TITLE_COLOR_NAME },
{ "gray", L.PLATES_COLOR_GRAY },
{ "green", L.PLATES_COLOR_GREEN },
},
requires = "titles", section = L.NPCNAMEPLATES_SECTION_TITLE,
},
{
key = "skipPets", name = L.NPCNAMEPLATES_SKIP_PETS, description = L.NPCNAMEPLATES_SKIP_PETS_DESC,
section = L.NPCNAMEPLATES_SECTION_SUMMONS, added = "0.9.0",
},
{
key = "skipTotems", name = L.NPCNAMEPLATES_SKIP_TOTEMS,
description = L.NPCNAMEPLATES_SKIP_TOTEMS_DESC, section = L.NPCNAMEPLATES_SECTION_SUMMONS,
added = "0.9.0",
},
{
key = "skipCompanions", name = L.NPCNAMEPLATES_SKIP_COMPANIONS,
description = L.NPCNAMEPLATES_SKIP_COMPANIONS_DESC, section = L.NPCNAMEPLATES_SECTION_SUMMONS,
added = "0.9.0",
},
{
key = "centerLine", name = L.PLATES_CENTER_LINE_NPC, description = L.PLATES_CENTER_LINE_DESC,
debug = true, section = L.DEBUG_SECTION_LAYOUT,
},
})
local NAME_COLORS = {
green = { 0.1, 1, 0.1 },
white = { 1, 1, 1 },
}
local TITLE_COLORS = ns.FriendlyPlates.SUBTITLE_COLORS
local UnitSelectionColor = UnitSelectionColor
local function nameColor(unit)
local choice = module.db.nameColor
if choice == "reaction" and unit then
local color = ns.Colors.Reaction(unit)
if color then
return color.r, color.g, color.b
elseif UnitSelectionColor then
local r, g, b = UnitSelectionColor(unit)
return r, g, b
end
end
local color = NAME_COLORS[choice] or NAME_COLORS.green
return color[1], color[2], color[3]
end
local style = { icons = false }
style.NameColor = nameColor
function style.Subtitle(unit)
local mode = module.db.titles
if mode == "off" then
return nil, mode
end
return Units.Title(unit), mode
end
function style.SubtitleColor(unit)
return TITLE_COLORS[module.db.titleColor] or { nameColor(unit) }
end
local SHOW_NPCS = { "nameplateShowFriendlyNpcs", "nameplateShowFriendlyNPCs" }
local SHOW_MINIONS = "nameplateShowFriendlyPlayerMinions"
module.notice = {
ns.CVars.OffNotice(module, SHOW_NPCS, L.PLATES_BLIZZARD_OFF, L.NPCNAMEPLATES_BLIZZARD_OFF_DESC),
ns.CVars.OffNotice(module, SHOW_MINIONS, L.NPCNAMEPLATES_MINIONS_OFF, L.NPCNAMEPLATES_MINIONS_OFF_DESC),
}
local plates = ns.FriendlyPlates.New(module, {
players = false,
cvars = {
{ names = SHOW_NPCS, value = "1" },
},
style = style,
Skip = function(unit)
local db = module.db
if not (db.skipPets or db.skipTotems or db.skipCompanions) then
return false
end
local kind = Units.SummonKind(unit)
return kind == "pet" and db.skipPets or kind == "totem" and db.skipTotems
or kind == "companion" and db.skipCompanions or false
end,
})
module:OnWhile(function(db) return db.nameColor == "reaction" end, {
UPDATE_FACTION = function() plates:Refresh() end,
})
local function showNpcsName()
for _, name in ipairs(SHOW_NPCS) do
if C_CVar.GetCVar(name) ~= nil then
return name
end
end
end
local showNpcs = ns.GameToggles.New({
key = "friendlyNpcPlates",
text = L.NPCNAMEPLATES_SHOW,
IsOn = function()
return ns.CVars.IsOn(SHOW_NPCS)
end,
Switch = function()
local name = showNpcsName()
if name then
local on = not ns.CVars.IsOn(SHOW_NPCS)
ns.CVars.Choose(name, on and "1" or "0")
ns.Frames.InfoMessage(on and L.NPCNAMEPLATES_SHOW_MESSAGE_ON or L.NPCNAMEPLATES_SHOW_MESSAGE_OFF)
end
end,
Available = function()
return showNpcsName() ~= nil
end,
button = "MyForeverSuiteNPCPlatesButton",
binding = L.NPCNAMEPLATES_SHOW_BINDING,
})
function showNpcs.Tooltip(tooltip)
local title, key = L.NPCNAMEPLATES_SHOW, showNpcs:Key()
if key then
title = format(L.NPCNAMEPLATES_SHOW_TITLE_KEY, title, NORMAL_FONT_COLOR_CODE .. key .. FONT_COLOR_CODE_CLOSE)
end
GameTooltip_SetTitle(tooltip, title)
local on = showNpcs.IsOn()
tooltip:AddLine(on and L.NPCNAMEPLATES_SHOW_ON or L.NPCNAMEPLATES_SHOW_OFF, HIGHLIGHT_FONT_COLOR:GetRGB())
tooltip:AddLine(on and L.NPCNAMEPLATES_SHOW_TO_OFF or L.NPCNAMEPLATES_SHOW_TO_ON, GREEN_FONT_COLOR:GetRGB())
if InCombatLockdown() or showNpcs:Waiting() then
tooltip:AddLine(L.NPCNAMEPLATES_SHOW_COMBAT, GRAY_FONT_COLOR:GetRGB())
end
end
