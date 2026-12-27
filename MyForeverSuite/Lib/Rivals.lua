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
-- ElvUI: each part (bags, action bars, unit frames...) has its own switch in its per-character
-- "private" settings; a part that's off leaves the game's own frames to the suite.
local function elvuiSet(private, path)
local node = private
for key in path:gmatch("[^.]+") do
if type(node) ~= "table" then
return false
end
node = node[key]
end
return node == true
end
-- Every path given must be on.
local function elvui(...)
local paths = { ... }
return function()
local elv = _G.ElvUI
local private = type(elv) == "table" and type(elv[1]) == "table" and elv[1].private
if type(private) ~= "table" then
return false
end
for _, path in ipairs(paths) do
if not elvuiSet(private, path) then
return false
end
end
return true
end
end-- EllesmereUI: every part is its own addon. Forever Essentials keeps each feature's switch in
-- EllesmereUIDB[key].enabled; the other packs keep theirs in the active profile.
local function euiFeature(key, default)
return function()
local db = _G.EllesmereUIDB
local feature = type(db) == "table" and db[key]
local on = nil
if type(feature) == "table" then
on = feature.enabled
end
if on == nil then
return default and true or false
end
return on == true
end
end
local function euiProfile(pack)
local db = _G.EllesmereUIDB
local profiles = type(db) == "table" and type(db.profiles) == "table" and db.profiles
local profile = profiles and profiles[db.activeProfile or "Default"]
local addons = type(profile) == "table" and profile.addons
return type(addons) == "table" and type(addons[pack]) == "table" and addons[pack] or nil
end
local function euiQoL(key)
return function()
local profile = euiProfile("EllesmereUIQoL")
local feature = profile and profile[key]
return type(feature) == "table" and feature.enabled == true or false
end
end
local function euiFlag(key)
return function()
local db = _G.EllesmereUIDB
return type(db) == "table" and type(db[key]) == "table" and db[key].enabled == true or false
end
end
local function euiQuestRewards()
local db = _G.EllesmereUIDB
local feature = type(db) == "table" and db.questRewards
if type(feature) ~= "table" then
return false
end
if feature.mode ~= nil then
return feature.mode ~= "none"
end
return feature.enabled == true
end
-- EllesmereUI's action bars hide the game's XP and reputation bars unless told to keep them.
local function euiDataBarsHidden()
local profile = euiProfile("EllesmereUIActionBars")
return not (profile and profile.useBlizzardDataBars == true)
end
-- Its Totem Bar takes the game's totem frame for the classes picked in it.
local function euiTotemBar()
local profile = euiProfile("EllesmereUIResourceBars")
local bar = profile and profile.totemBar
local classes = type(bar) == "table" and bar.enabledClasses
local _, class = UnitClass("player")
return type(classes) == "table" and ns.IsText(class) and classes[class] == true or false
end
-- Its Shift-drag window mover.
local function euiShifter()
return type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.shifterEnabled == true
end
-- Its bags leave the game's bags alone with the Gamepad interface style.
local function notGamepad()
return not (ns.Gamepad and ns.Gamepad.On())
end
local MENU_BARS = { "MovableMenuBars", "HideMenuBars", "ShortKeybinds" }
local PLAYER_FRAMES = { "HideEliteBorder", "DruidManaBar", "MinimalStatusText", "HideUnitFrames" }
local STATUS_BARS = { "XPBarText", "RepBarText", "QuestXPBar" }
local NAMEPLATES = { "NameplateColors", "NpcNameplates", "PlayerNameplates", "DungeonNameplates",
"NameplateComboPoints" }
-- Leatrix Plus keeps each feature's switch in LeaPlusDB as "On"/"Off".
local function leatrix(key)
return function()
local db = LeaPlusDB
return type(db) == "table" and db[key] == "On"
end
end
-- addon folder, the name to show, the modules it stands in for, and optionally when.
local LIST = {
{ addon = "Leatrix_Plus", title = "Leatrix Plus", modules = LEATRIX_PLUS },
{ addon = "Leatrix_Maps", title = "Leatrix Maps", modules = LEATRIX_MAPS },
{ addon = "Leatrix_Plus", title = "Leatrix Plus", modules = { "AutoDecline" }, on = leatrix("NoDuelRequests") },
{ addon = "Leatrix_Plus", title = "Leatrix Plus", modules = { "AutoRelease" }, on = leatrix("AutoReleasePvP") },
{ addon = "ForeverLibrary", title = "Forever Library Scout", modules = { "Library" } },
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
-- ElvUI and EllesmereUI replace whole parts of the interface. Each locks only the modules that
-- act on the game frames that part takes over, and only while that part is on.
{ addon = "ElvUI", title = "ElvUI", modules = MENU_BARS, on = elvui("actionbar.enable") },
{ addon = "ElvUI", title = "ElvUI", modules = PLAYER_FRAMES,
on = elvui("unitframe.enable", "unitframe.disabledBlizzardFrames.player") },
{ addon = "ElvUI", title = "ElvUI", modules = { "PartyFrames" }, on = elvui("unitframe.enable", "unitframe.disabledBlizzardFrames.party") },
{ addon = "ElvUI", title = "ElvUI", modules = NAMEPLATES, on = elvui("nameplates.enable") },
{ addon = "ElvUI", title = "ElvUI", modules = { "ChatTweaks", "HideChat" }, on = elvui("chat.enable") },
{ addon = "ElvUI", title = "ElvUI", modules = { "CompactMinimap" }, on = elvui("general.minimap.enable") },
{ addon = "ElvUI", title = "ElvUI", modules = { "TooltipTweaks" }, on = elvui("tooltip.enable") },
{ addon = "ElvUI", title = "ElvUI", modules = { "BuffTimers" }, on = elvui("auras.enable", "auras.disableBlizzard") },
-- ElvUI's action bars always hide the game's XP and reputation bars (its own data bars show both).
{ addon = "ElvUI", title = "ElvUI", modules = STATUS_BARS, on = elvui("actionbar.enable") },
{ addon = "ElvUI", title = "ElvUI", modules = { "LootRolls" }, on = elvui("general.lootRoll") },
{ addon = "ElvUI", title = "ElvUI", modules = { "TotemTimers" }, on = elvui("general.totemTracker") },
{ addon = "ElvUI", title = "ElvUI", modules = { "BagOptions" }, on = elvui("bags.enable") },
{ addon = "EllesmereUIActionBars", title = "EllesmereUI Action Bars", modules = MENU_BARS },
{ addon = "EllesmereUIUnitFrames", title = "EllesmereUI Unit Frames", modules = { "HideEliteBorder", "DruidManaBar",
"MinimalStatusText", "BuffTimers", "HideUnitFrames" } },
{ addon = "EllesmereUIActionBars", title = "EllesmereUI Action Bars", modules = STATUS_BARS, on = euiDataBarsHidden },
{ addon = "EllesmereUIResourceBars", title = "EllesmereUI Resource Bars", modules = { "TotemTimers" }, on = euiTotemBar },
{ addon = "EllesmereUIBags", title = "EllesmereUI Bags", modules = { "BagOptions" }, on = notGamepad },
{ addon = "EllesmereUIQoL", title = "EllesmereUI Quality of Life", modules = { "MovableWindows" }, on = euiShifter },
{ addon = "EllesmereUIRaidFrames", title = "EllesmereUI Raid & Party Frames", modules = { "PartyFrames" } },
{ addon = "EllesmereUINameplates", title = "EllesmereUI Nameplates", modules = NAMEPLATES },
{ addon = "EllesmereUIMinimap", title = "EllesmereUI Minimap", modules = { "CompactMinimap" } },
{ addon = "EllesmereUIChat", title = "EllesmereUI Chat", modules = { "ChatTweaks", "HideChat" } },
{ addon = "EllesmereUIDataBars", title = "EllesmereUI DataBars", modules = STATUS_BARS },
{ addon = "EllesmereUIQuestTracker", title = "EllesmereUI Quest Tracker", modules = { "QuestTracker" } },
{ addon = "EllesmereUIAuraBuffReminders", title = "EllesmereUI AuraBuff Reminders", modules = { "BuffReminders" } },
{ addon = "EllesmereUIForeverEssentials", title = "EllesmereUI Forever Essentials", modules = { "FlightTimes" },
on = euiFeature("flightTimer", true) },
{ addon = "EllesmereUIForeverEssentials", title = "EllesmereUI Forever Essentials", modules = { "MapReveal" },
on = euiFeature("worldMapReveal") },
{ addon = "EllesmereUIForeverEssentials", title = "EllesmereUI Forever Essentials", modules = { "ThreatMeter" },
on = euiFeature("threatMeter") },
{ addon = "EllesmereUIForeverEssentials", title = "EllesmereUI Forever Essentials", modules = { "ActionBarSaver" },
on = euiFeature("syncActionBars") },
{ addon = "EllesmereUIForeverEssentials", title = "EllesmereUI Forever Essentials", modules = { "GroupFinderZone" },
on = euiFeature("lfgZones") },
{ addon = "EllesmereUIForeverEssentials", title = "EllesmereUI Forever Essentials", modules = { "BestQuestReward" },
on = euiQuestRewards },
{ addon = "EllesmereUIQoL", title = "EllesmereUI Quality of Life", modules = { "LootRolls" }, on = euiQoL("lootRolls") },
{ addon = "EllesmereUIQoL", title = "EllesmereUI Quality of Life", modules = { "CombatLogging" },
on = euiFlag("autoLogging") },
{ addon = "EllesmereUIQoL", title = "EllesmereUI Quality of Life", modules = { "Waypoints" }, on = euiFlag("waypointCmd") },
{ addon = "EllesmereUIQoL", title = "EllesmereUI Quality of Life", modules = { "AlreadyKnown" },
on = function() return type(_G.EllesmereUIDB) == "table" and _G.EllesmereUIDB.tintKnownItems == true end },{ addon = "Bartender4", title = "Bartender4", modules = { "MovableMenuBars", "HideMenuBars" } },
{ addon = "Dominos", title = "Dominos", modules = { "MovableMenuBars", "HideMenuBars" } },
{ addon = "Plater", title = "Plater", modules = NAMEPLATES },
{ addon = "TidyPlates_ThreatPlates", title = "Threat Plates", modules = NAMEPLATES },
{ addon = "Kui_Nameplates", title = "KuiNameplates", modules = NAMEPLATES },
{ addon = "Platynator", title = "Platynator", modules = NAMEPLATES },
{ addon = "ShadowedUnitFrames", title = "Shadowed Unit Frames", modules = { "HideEliteBorder", "DruidManaBar",
"MinimalStatusText", "PartyFrames" } },
{ addon = "PitBull4", title = "PitBull Unit Frames 4.0", modules = { "HideEliteBorder", "DruidManaBar", "MinimalStatusText",
"PartyFrames" } },
{ addon = "!KalielsTracker", title = "Kaliel's Tracker", modules = { "QuestTracker" } },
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
-- ForeverTwink keeps Twink Helper off while it runs, and its saved data only exists then: keep a
-- copy (its roster, and each character's own data by Name-Realm) for Twink Helper to take in later.
ns.On("PLAYER_LOGIN", function()
local account, char = _G.ForeverTwinkDB, _G.ForeverTwinkCharDB
if type(account) ~= "table" or type(ns.db) ~= "table" then
return
end
local stash = type(ns.db.foreverTwink) == "table" and ns.db.foreverTwink or { chars = {} }
ns.db.foreverTwink = stash
stash.roster = account.roster
if type(char) == "table" then
local name, realm = UnitFullName("player")
realm = realm or (GetRealmName and GetRealmName()) or ""
stash.chars[(name or "?") .. "-" .. realm:gsub("%s", "")] = char
end
end)
