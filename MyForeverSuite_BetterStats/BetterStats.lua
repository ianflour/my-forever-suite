local _, suite = ...
local L = suite.L
local ns = {}
suite.BetterStats = ns
ns.SECTIONS = {
{ key = "general", blizzardName = "STAT_CATEGORY_GENERAL", fallback = "General" },
{ key = "equipment", after = "general", label = L.BETTERSTATS_EQUIPMENT },
{ key = "attributes", blizzardName = "STAT_CATEGORY_PRIMARY_ATTRIBUTES", fallback = "Attributes" },
{ key = "weapons", blizzardName = "STAT_CATEGORY_WEAPONS", fallback = "Weapons" },
{ key = "melee", after = "weapons", label = STAT_CATEGORY_MELEE or MELEE or "Melee" },
{ key = "ranged", after = "weapons", label = STAT_CATEGORY_RANGED or RANGED or "Ranged" },
{ key = "modifiers", blizzardName = "STAT_CATEGORY_MODIFIERS", fallback = "Modifiers" },
{ key = "spell", after = "modifiers", label = STAT_CATEGORY_SPELL or SPELLS or "Spell" },
{ key = "regen", after = "modifiers", label = L.BETTERSTATS_REGEN },
{ key = "defense", blizzardName = "STAT_CATEGORY_DEFENSE", fallback = "Defense" },
{ key = "mitigation", after = "defense", label = L.BETTERSTATS_MITIGATION },
{ key = "bonus", after = "defense", label = L.BETTERSTATS_BONUS },
{ key = "resistances", blizzardName = "STAT_CATEGORY_RESISTANCE", fallback = "Resistances" },
}
function ns.SectionLabel(section)
if section.blizzardName then
local text = _G[section.blizzardName]
return type(text) == "string" and text or section.fallback
end
return section.label
end
local defaults = {
enabled = false,
rowSize = "normal",
textSize = "normal",
decimals = 2,
capColor = true,
markAdded = true,
stripes = "alternate",
marker = "plus",
foldedCount = true,
combatNote = true,
markerSide = "left", labelColor = "gold", valueColor = "white", headerArt = "blizzard",
headerColor = "white",
collapsed = {},
}
for _, section in ipairs(ns.SECTIONS) do
defaults["show_" .. section.key] = true
end
local module = suite.NewModule("BetterStats", L.BETTERSTATS_DESC, defaults)
module.title = L.BETTERSTATS_TITLE
module.category = "character"
module.added = "1.11.0"
module.options = {
{
key = "rowSize", name = L.BETTERSTATS_ROWSIZE, description = L.BETTERSTATS_ROWSIZE_DESC,
section = L.BETTERSTATS_SECTION_LOOK,
choices = {
{ "normal", L.BETTERSTATS_NORMAL }, { "medium", L.BETTERSTATS_MEDIUM },
{ "compact", L.BETTERSTATS_COMPACT },
},
},
{
key = "textSize", name = L.BETTERSTATS_TEXTSIZE, description = L.BETTERSTATS_TEXTSIZE_DESC,
section = L.BETTERSTATS_SECTION_LOOK,
choices = { { "normal", L.BETTERSTATS_NORMAL }, { "small", L.BETTERSTATS_SMALL } },
},
{
key = "stripes", name = L.BETTERSTATS_STRIPES, description = L.BETTERSTATS_STRIPES_DESC,
section = L.BETTERSTATS_SECTION_LOOK,
choices = {
{ "alternate", L.BETTERSTATS_STRIPES_ALTERNATE }, { "all", L.BETTERSTATS_STRIPES_ALL },
{ "none", NONE or "None" },
},
},
{
key = "marker", name = L.BETTERSTATS_MARKER, description = L.BETTERSTATS_MARKER_DESC,
section = L.BETTERSTATS_SECTION_LOOK,
choices = {
{ "plus", L.BETTERSTATS_MARKER_PLUS }, { "arrow", L.BETTERSTATS_MARKER_ARROW },
{ "none", NONE or "None" },
},
},
{
key = "decimals", name = L.BETTERSTATS_DECIMALS, description = L.BETTERSTATS_DECIMALS_DESC,
section = L.BETTERSTATS_SECTION_LOOK, min = 0, max = 2, step = 1, format = "%d",
},
{ key = "capColor", name = L.BETTERSTATS_CAPCOLOR, description = L.BETTERSTATS_CAPCOLOR_DESC,
section = L.BETTERSTATS_SECTION_LOOK },
{ key = "markAdded", name = L.BETTERSTATS_MARKADDED, description = L.BETTERSTATS_MARKADDED_DESC,
section = L.BETTERSTATS_SECTION_LOOK },
{ key = "foldedCount", name = L.BETTERSTATS_FOLDEDCOUNT, description = L.BETTERSTATS_FOLDEDCOUNT_DESC,
section = L.BETTERSTATS_SECTION_LOOK },
{ key = "combatNote", name = L.BETTERSTATS_COMBATNOTE, description = L.BETTERSTATS_COMBATNOTE_DESC,
section = L.BETTERSTATS_SECTION_LOOK },
}
for _, section in ipairs(ns.SECTIONS) do
module.options[#module.options + 1] = {
key = "show_" .. section.key, name = ns.SectionLabel(section),
description = L.BETTERSTATS_SHOW_DESC, section = L.BETTERSTATS_SECTION_SECTIONS,
}
end
module.actions = {
{
name = L.BETTERSTATS_UNFOLD_NAME, button = L.BETTERSTATS_UNFOLD, description = L.BETTERSTATS_UNFOLD_DESC,
section = L.BETTERSTATS_SECTION_SECTIONS,
fn = function() ns.ExpandAll() end,
},
}
ns.db = setmetatable({}, {
__index = function(_, key)
if key == "enabled" then
return module.enabled and true or false
end
return module.db and module.db[key]
end,
__newindex = function(_, key, value)
module.db[key] = value
end,
})
function ns.IsSectionShown(key)
return ns.db["show_" .. key] ~= false
end
local G = {}
ns.FoofiGuard = G
function G.Wrap(fn)
return fn
end
function G.SetScript(frame, script, fn)
frame:SetScript(script, fn)
end
function G.Hook(a, b, c)
if c ~= nil and type(b) == "string" and type(c) == "function" then
hooksecurefunc(a, b, c)
else
hooksecurefunc(a, b)
end
end
function G.After(seconds, fn)
C_Timer.After(seconds, fn)
end
local events = CreateFrame("Frame")
local handlers = {}
events:SetScript("OnEvent", function(_, event, ...)
for _, fn in ipairs(handlers[event]) do
fn(...)
end
end)
function ns.On(event, fn)
if not handlers[event] then
if not pcall(events.RegisterEvent, events, event) then
return
end
handlers[event] = {}
end
handlers[event][#handlers[event] + 1] = fn
end
ns.NONE = (GRAY_FONT_COLOR_CODE or "|cff808080") .. "--" .. (FONT_COLOR_CODE_CLOSE or "|r")
local function isSecret(value)
return issecretvalue ~= nil and issecretvalue(value) == true
end
local function pack(...)
return { n = select("#", ...), ... }
end
function ns.Call(func, ...)
if type(func) ~= "function" then
return nil
end
local results = pack(pcall(func, ...))
if not results[1] then
return nil
end
for i = 2, results.n do
if isSecret(results[i]) then
return nil
end
end
return unpack(results, 2, results.n)
end
function ns.StatsSecret()
if not (C_Secrets and C_Secrets.ShouldUnitStatsBeSecret) then
return false
end
local ok, secret = pcall(C_Secrets.ShouldUnitStatsBeSecret)
return ok and secret == true
end
function ns.Percent(value, decimals)
if type(value) ~= "number" then
return ns.NONE
end
decimals = decimals or tonumber(ns.db.decimals) or 1
return string.format("%." .. decimals .. "f%%", value)
end
function ns.ColorOf(choice)
if choice == "class" then
local _, class = UnitClass("player")
local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
if color then
return color.r, color.g, color.b
end
elseif choice == "gold" then
return 1, 0.82, 0
elseif choice == "blue" then
local color = LIGHTBLUE_FONT_COLOR
if color and color.r then
return color.r, color.g, color.b
end
return 0.53, 0.67, 1
end
return 1, 1, 1
end
function module:IsAvailable()
local pane = _G.CharacterStatsPaneScrollBox
return pane ~= nil and pane.UpdateStats ~= nil
end
function module:OnEnable()
local pane = _G.CharacterStatsPaneScrollBox
if ns.Setup and pane and pane.IsVisible and not pane:IsVisible() then
-- The expanded list is built the first time the stats pane shows, not at login.
self:HookScript(pane, "OnShow", ns.Setup)
elseif ns.Setup then
ns.Setup()
end
if ns.UpdateMode then
ns.UpdateMode()
end
end
function module:OnDisable()
if ns.UpdateMode then
ns.UpdateMode()
end
end
function module:OnOptionChanged()
if ns.RequestRefresh then
ns.RequestRefresh()
end
end
