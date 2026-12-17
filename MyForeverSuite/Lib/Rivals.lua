local _, ns = ...
local concat, format, ipairs, pairs, pcall, sort, type = table.concat, string.format, ipairs, pairs, pcall,
table.sort, type
local L = ns.L
-- Other addons that do what a module does. While one of them is running, the module stays
-- off and locked (its own setting is kept), so the two never act on the same thing twice.
-- An entry with `on` only counts while that addon's own matching feature is turned on.
local Rivals = {}
ns.Rivals = Rivals
local function questie()
local db = type(Questie) == "table" and type(Questie.db) == "table" and Questie.db.profile
if type(db) ~= "table" then
return false
end
local accept = type(db.autoAccept) == "table" and db.autoAccept.enabled
return (accept or db.autocomplete) and true or false
end
-- RXP Guides keeps its settings in an AceDB profile per character; its quest automation is
-- on unless turned off there.
local function rxp()
local data = _G.RXPSettings
if type(data) ~= "table" then
return true
end
local name, realm = UnitName("player"), GetRealmName and GetRealmName()
local keys = type(data.profileKeys) == "table" and data.profileKeys or {}
local profile
if ns.IsText(name) and ns.IsText(realm) then
profile = keys[name .. " - " .. realm] or keys[name .. " " .. realm]
end
local profiles = type(data.profiles) == "table" and data.profiles or {}
local settings = profile and profiles[profile]
if type(settings) ~= "table" or settings.enableQuestAutomation == nil then
local legacy = type(_G.RXPData) == "table" and _G.RXPData.disableQuestAutomation
return not legacy
end
return settings.enableQuestAutomation and true or false
end
local LEATRIX_PLUS = { "AutoAccept", "AutoGossip", "QuestAutomation", "AutoVendor", "ChatTweaks", "HideClutter",
"GameTweaks", "FlightTimes", "TooltipTweaks", "WindowExtras", "CompactMinimap" }
local LEATRIX_MAPS = { "MapPoints", "MapReveal", "MapWindow" }
local ELVUI = { "MovableMenuBars", "HideMenuBars", "CompactMinimap", "ChatTweaks", "TooltipTweaks" }
local NAMEPLATES = { "NameplateColors", "NpcNameplates", "PlayerNameplates", "DungeonNameplates",
"NameplateComboPoints" }
-- addon folder, the name to show, the modules it stands in for, and optionally when.
local LIST = {
{ addon = "Leatrix_Plus", title = "Leatrix Plus", modules = LEATRIX_PLUS },
{ addon = "Leatrix_Maps", title = "Leatrix Maps", modules = LEATRIX_MAPS },
{ addon = "Questie", title = "Questie", modules = { "QuestAutomation" }, on = questie },
{ addon = "RXPGuides", title = "RXP Guides", modules = { "QuestAutomation" }, on = rxp },
{ addon = "Chattynator", title = "Chattynator", modules = { "ChatTweaks" } },
{ addon = "Prat-3.0", title = "Prat", modules = { "ChatTweaks" } },
{ addon = "Chatter", title = "Chatter", modules = { "ChatTweaks" } },
{ addon = "TipTac", title = "TipTac", modules = { "TooltipTweaks" } },
{ addon = "TinyTooltip", title = "TinyTooltip", modules = { "TooltipTweaks" } },
{ addon = "SexyMap", title = "SexyMap", modules = { "CompactMinimap" } },
{ addon = "BasicMinimap", title = "BasicMinimap", modules = { "CompactMinimap" } },
{ addon = "Mapster", title = "Mapster", modules = { "MapReveal", "MapWindow" } },
{ addon = "InFlight", title = "InFlight", modules = { "FlightTimes" } },
{ addon = "Dejunk", title = "Dejunk", modules = { "AutoVendor" } },
{ addon = "Scrap", title = "Scrap", modules = { "AutoVendor" } },
{ addon = "AutoTurnIn", title = "AutoTurnIn", modules = { "QuestAutomation" } },
{ addon = "QuickQuest", title = "QuickQuest", modules = { "QuestAutomation", "AutoGossip" } },
{ addon = "ForeverRecipes", title = "ForeverRecipes", modules = { "RecipeSources" } },
{ addon = "Loggerhead", title = "Loggerhead", modules = { "CombatLogging" } },
{ addon = "AutoCombatLogger", title = "AutoCombatLogger", modules = { "CombatLogging" } },
{ addon = "AutoLogger", title = "AutoLogger", modules = { "CombatLogging" } },
-- Popular addons that replace a whole feature. Each locks only the modules it fully covers.
{ addon = "ElvUI", title = "ElvUI", modules = ELVUI },
{ addon = "Bartender4", title = "Bartender4", modules = { "MovableMenuBars", "HideMenuBars" } },
{ addon = "Dominos", title = "Dominos", modules = { "MovableMenuBars", "HideMenuBars" } },
{ addon = "Plater", title = "Plater", modules = NAMEPLATES },
{ addon = "TidyPlates_ThreatPlates", title = "Threat Plates", modules = NAMEPLATES },
{ addon = "Kui_Nameplates", title = "KuiNameplates", modules = NAMEPLATES },
{ addon = "Platynator", title = "Platynator", modules = NAMEPLATES },
{ addon = "MinimapButtonButton", title = "MinimapButtonButton", modules = { "CompactMinimap" } },
{ addon = "HidingBar", title = "HidingBar", modules = { "CompactMinimap" } },
{ addon = "MBB", title = "MinimapButtonBag", modules = { "CompactMinimap" } },
{ addon = "BlizzMove", title = "BlizzMove", modules = { "MovableWindows" } },
{ addon = "MoveAny", title = "MoveAny", modules = { "MovableWindows", "MovableMenuBars" } },
{ addon = "FiveSecondRule", title = "FiveSecondRule", modules = { "FiveSecondRule" } },
{ addon = "CharacterStatsClassic", title = "Character Stats Classic", modules = { "BetterStats" } },
{ addon = "TotemTimers", title = "TotemTimers", modules = { "TotemTimers" } },
{ addon = "GatherMate2", title = "GatherMate2", modules = { "GatheringMap" } },
{ addon = "TomTom", title = "TomTom", modules = { "Waypoints" } },
{ addon = "GPSTracker", title = "GPS Tracker", modules = { "GroupFinderZone" } },
{ addon = "ForeverTrinketMenu", title = "Forever Trinket Menu", modules = { "TrinketMenu" } },
{ addon = "TrinketMenu", title = "TrinketMenu", modules = { "TrinketMenu" } },
{ addon = "ThreatMeter", title = "Threat Meter", modules = { "ThreatMeter" } },
{ addon = "Omen", title = "Omen", modules = { "ThreatMeter" } },
{ addon = "ThreatClassic2", title = "ThreatClassic2", modules = { "ThreatMeter" } },
{ addon = "GTFO", title = "GTFO", modules = { "DangerAlerts" } },
{ addon = "WhatsThatFor", title = "What's That For", modules = { "ItemUses" } },
{ addon = "GlowingBars", title = "Glowing Bars", modules = { "ActionBarGlow" } },
{ addon = "LFGForever", title = "LFG Forever", modules = { "GroupFinderFilters" } },
{ addon = "TheFishingLog", title = "The Fishing Log", modules = { "FishingLog" } },
{ addon = "Attune", title = "Attune", modules = { "Attunements" } },
{ addon = "BankDistro", title = "BankDistro", modules = { "AltItems" } },
{ addon = "ForeverTwink", title = "ForeverTwink", modules = { "TwinkHelper" } },
{ addon = "KeybindsWarrior", title = "Warrior Keybinds", modules = { "StanceKeybinds" } },
{ addon = "BGRep", title = "BGRep", modules = { "BattlegroundRep" } },
{ addon = "Pawn", title = "Pawn", modules = { "UpgradeArrows" } },
{ addon = "CanIMogIt", title = "Can I Mog It?", modules = { "AppearanceIcons" } },
{ addon = "Molinari", title = "Molinari", modules = { "DisenchantButton" } },
{ addon = "SimpleItemLevel", title = "Simple Item Levels", modules = { "ItemLevels" } },
{ addon = "LargerMacroIconSelection", title = "Larger Macro Icon Selection", modules = { "MacroIconSearch" } },
{ addon = "ConsolePort", title = "ConsolePort", modules = { "ControllerMode" } },
{ addon = "BadBoy", title = "BadBoy", modules = { "ChatFilters" } },
{ addon = "ExtraQuestButton", title = "ExtraQuestButton", modules = { "QuestItemButton" } },
{ addon = "FishingBuddy", title = "Fishing Buddy", modules = { "FishingCast", "FishingKey" } },
{ addon = "SimpleAddonManager", title = "Simple Addon Manager", modules = { "AddOnsList" } },
{ addon = "ACP", title = "Addon Control Panel", modules = { "AddOnsList" } },
{ addon = "WhatsTraining", title = "What's Training", modules = { "WhatsTraining" } },
{ addon = "XPBarNone", title = "XPBarNone", modules = { "XPBarText", "RepBarText" } },
}
Rivals.LIST = LIST
local byModule = {}
for _, rival in ipairs(LIST) do
for _, name in ipairs(rival.modules) do
byModule[name] = byModule[name] or {}
local list = byModule[name]
list[#list + 1] = rival
end
end
local function running(addon)
local C = C_AddOns
if not (C and C.IsAddOnLoaded) then
return false
end
local ok, loaded = pcall(C.IsAddOnLoaded, addon)
return ok and loaded == true
end
Rivals.Running = running
local function counts(rival, final)
if not running(rival.addon) then
return false
end
if not rival.on then
return true
end
if not final then
return nil -- its settings may not be loaded yet: not sure
end
local ok, on = pcall(rival.on)
return ok and on and true or false
end
-- The rival that keeps a module off, if any. With final false (before every addon has
-- loaded) only sure answers count.
function Rivals.Of(name, final)
for _, rival in ipairs(byModule[name] or {}) do
if counts(rival, final ~= false) then
return rival
end
end
end
-- At login: whether a module's pack needn't load at all.
function Rivals.Sure(name)
return Rivals.Of(name, false) ~= nil
end
local blocked = {}
function Rivals.Apply(module)
local rival = Rivals.Of(module.name)
if not rival or module.locked then
return
end
module.locked = true
module.lockedText = format(L.RIVALS_LOCKED, rival.title, rival.title)
blocked[module.name] = rival
end
-- The rival keeping a module off right now: once loaded, the one that locked it; as a stub,
-- the one that kept its pack from loading.
function Rivals.Blocked(name)
local module = ns.modules and ns.modules[name]
return blocked[name] or (module and ns.Packs.IsStub(module) and Rivals.Of(name)) or nil
end
-- Every addon that would keep a module off, running or not.
function Rivals.For(name)
return byModule[name] or {}
end
-- The rivals running now and the modules each keeps off: { { rival, { module names } }, ... }
-- sorted by the rival's name. With wanted, only modules that would otherwise be on.
function Rivals.ByRival(wanted)
local byTitle, titles = {}, {}
for _, name in ipairs(ns.order) do
local rival = Rivals.Blocked(name)
if rival and (not wanted or ns.Packs.Wanted(name)) then
if not byTitle[rival.title] then
byTitle[rival.title] = { rival, {} }
titles[#titles + 1] = rival.title
end
local names = byTitle[rival.title][2]
names[#names + 1] = name
end
end
sort(titles)
local list = {}
for i, title in ipairs(titles) do
list[i] = byTitle[title]
end
return list
end
local function titles(names)
local list = {}
for i, name in ipairs(names) do
list[i] = ns.modules[name].title or name
end
return concat(list, ", ")
end
-- One chat line per rival, naming the modules that would have been on.
function Rivals.Report()
local lines = {}
for i, entry in ipairs(Rivals.ByRival(true)) do
lines[i] = format(L.RIVALS_REPORT, entry[1].title, titles(entry[2]))
end
-- Said once: again only when what is kept off changes.
local said = concat(lines, "\n")
local db = ns.db
if type(db) == "table" then
if db.rivalsSaid == said then
return
end
db.rivalsSaid = said ~= "" and said or nil
end
for _, line in ipairs(lines) do
ns.Print(line)
end
end
-- /mfs blocked: every module kept off, and by which addon.
ns.AddCommand("blocked", "", L.SLASH_BLOCKED, function()
local list = Rivals.ByRival(false)
if not list[1] then
ns.Print(L.RIVALS_NONE)
return
end
ns.Print(L.RIVALS_HEADER)
for _, entry in ipairs(list) do
ns.PrintLine(format(L.RIVALS_LINE, entry[1].title, titles(entry[2])))
end
end)
