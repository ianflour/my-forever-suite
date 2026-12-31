local _, ns = ...
-- Sub-groups inside each settings category, and extra words the search box finds a module
-- by. A module missing here is listed under its category's last group, "More".
local L = ns.L
local Groups = {}
ns.SettingsGroups = Groups

-- category = { { group key, { module names } }, ... }; groups list in this order
local LAYOUT = {
automation = {
{ "dialogs", { "AutoAccept", "AutoConfirm", "AutoDecline", "AutoGossip", "SkipCinematics" } },
{ "combat", { "AutoRelease", "AutoWeaponBuff", "AutoStow", "CombatLogging", "AutoScreenshot" } },
{ "mounts", { "AutoDismount", "MountGear", "SituationGear" } },
{ "gathering", { "FishingCast", "FishingKey", "GatheringTracking" } },
{ "bagitems", { "AutoOpen", "ComprehendScrolls" } },
},
character = {
{ "buffs", { "BuffReminders", "BuffTimers", "ProcWindows", "FiveSecondRule", "GroupBuffs", "AutoShotTimer", "FeedPetButton", "PetTooltip", "PetEncyclopedia", "Rotation", "DurabilityWarning" } },
{ "charwindow", { "CharacterWindow", "BetterStats", "TrinketMenu", "AIExport", "WoWSimsExport" } },
{ "spells", { "SpellRanks", "WhatsTraining", "TalentPlanner", "Macros", "MacroIconSearch" } },
{ "professions", { "Professions", "ProfessionLeveling", "ProfessionCooldowns", "RecipeSources", "FishingLog" } },
{ "xpbars", { "XPBarText", "RepBarText", "QuestXPBar", "BattlegroundRep", "TwinkHelper" } },
},
chat = {
{ "chatwindow", { "ChatTweaks", "HideChat", "ChatArrowKeys", "UndimmedEditBox" } },
{ "messages", { "ChatFilters", "ChatSounds", "ChatLinkTooltips", "QuestLinks" } },
},
interface = {
{ "minimap", { "CompactMinimap", "PetAndMinimapTweaks", "LocalTime" } },
{ "bars", { "HideMenuBars", "MovableMenuBars", "CurrencyBar", "ShortKeybinds", "ActionBarGlow", "StanceKeybinds", "ActionBarSaver", "SettingsBackup", "SuiteBar" } },
{ "windows", { "MovableWindows", "WindowExtras", "WideVendor", "ExpandLFGWindow", "GroupFinderZone", "GroupFinderFilters", "TallLootWindow",
"LootRolls", "TooltipTweaks" } },
{ "hiding", { "HideClutter", "HideZoneText", "HideDamageMeter", "CombatAlert", "MovableFramerate",
"EditModeGlow", "Performance" } },
},
items = {
{ "bags", { "BagOptions", "BagSlotCounter", "SetBags", "ItemLock", "JunkDelete", "ItemLevels",
"UpgradeArrows", "UnusableItemsTint", "RequiredLevels" } },
{ "tooltips", { "ItemTooltips", "ProfessionTooltips", "AlreadyKnown", "AppearanceIcons", "ItemUses" } },
{ "vendors", { "AutoVendor", "BulkBuy", "AuctionTotals", "UndercutScan", "NetWorth", "WaylaidCrates", "DarkmoonDecks", "AuctionQuestItems", "Enchants", "SellOrKeep", "AltItems", "MailCharacters" } },
{ "loot", { "LootLog", "Farm", "InstanceLimit", "GoldFarms", "Wishlist", "DisenchantButton", "DisenchantIcons" } },
},
map = {
{ "worldmap", { "MapWindow", "MapReveal", "MapPoints", "Townsfolk", "GatheringMap" } },
{ "travel", { "Waypoints", "CompassBar", "FlightTimes", "TransportTimers" } },
},
quests = {
{ "questlog", { "QuestTracker", "QuestLevels", "QuestReputation", "QuestLogGuide", "ForeverQuestIcons", "Attunements", "QuestLines", "RepPlanner" } },
{ "questing", { "QuestPins", "QuestPlates", "Library", "Secrets", "QuestAutomation", "BestQuestReward", "QuestItemButton" } },
},
system = {
{ "suite", { "AddOnsList", "BugTracker", "MinimapButton", "Commands", "StickyNote" } },
{ "game", { "GameTweaks", "ConsoleVariables", "ControllerMode", "KeepAudioSynced", "QuickFix", "MuteSounds" } },
},
units = {
{ "nameplates", { "NameplateThreat", "NameplateColors", "NpcNameplates", "PlayerNameplates", "DungeonNameplates",
"NameplateComboPoints", "TargetMarkers" } },
{ "unitframes", { "HideUnitFrames", "PartyFrames", "ClassColors", "HideEliteBorder", "MinimalStatusText",
"DruidManaBar", "TotemTimers", "RangeFinder" } },
{ "combat", { "ThreatMeter", "DangerAlerts", "GearScore", "RangeText" } },
{ "pvp", { "QueueHelper", "BattlegroundTimers", "FlagCarriers" } },
},
}

-- Words people search for that a module's own text may not use.
local KEYWORDS = {
AutoAccept = "invite group party summon resurrect",
AutoConfirm = "popup dialog bind confirm",
AutoDecline = "duel guild invite trade",
AutoGossip = "npc talk dialog hearthstone inn",
AutoRelease = "death die spirit ghost",
AutoStow = "weapon sheath",
AutoWeaponBuff = "poison oil sharpening stone enchant",
CombatLogging = "warcraftlogs wcl log logs raid",
AutoScreenshot = "picture capture",
FishingCast = "fish fishing double click",
FishingKey = "fish fishing keybind",
GatheringTracking = "herbs ore mining herbalism",
BuffReminders = "missing buff flask food",
FiveSecondRule = "mana regen spirit",
Rotation = "rotation priority spells spec talents level next spell what to press dps helper",
GroupBuffs = "group buffs priest fortitude divine spirit shadow protection mage arcane intellect druid mark of the wild raid party missing",
AutoShotTimer = "hunter auto shot swing timer bow gun ranged aim move clip",
FeedPetButton = "hunter feed pet food happiness happy loyalty diet",
PetEncyclopedia = "hunter pet pets tame taming beast encyclopedia list family ability rank training points teach petopia browse",
PetTooltip = "hunter pet tame taming beast tooltip attack speed rare family ability rank teach petopia",
DurabilityWarning = "repair armor broken",
CharacterWindow = "paperdoll gear equipment",
BetterStats = "character stats crit hit",
TalentPlanner = "talents build spec",
BattlegroundRep = "bgrep pvp battleground reputation rep warsong arathi alterac marks honor",
GroupFinderZone = "gps tracker lfg group finder zone location leader where",
TrinketMenu = "trinket swap equip queue rotation",
ThreatMeter = "threat aggro tank pull omen",
RangeText = "range distance yards melee ranged dbm text",
BattlegroundTimers = "pvp battleground timer capture base tower graveyard spirit healer resurrection arathi alterac warsong flag",
FlagCarriers = "pvp battleground warsong flag carrier fc efc target",
QueueHelper = "pvp battleground queue wait ready invite enter sound alert",
QuickFix = "fix stuck camera graphics textures windows cursor combat log chat reset",
MuteSounds = "mute sound pet mount crafting quiet audio",
SettingsBackup = "backup restore keybinds bindings macros chat windows save",
ProfessionLeveling = "leveling skill up skillup guide 1-300 cheapest tailoring bags profit profession train",
AIExport = "ai chatgpt claude assistant export copy character gear talents professions stats llm",
WoWSimsExport = "wowsims sim simulator simulation export import gear talents dps",
GearScore = "gearscore gs item level ilvl inspect raid check lfg group finder",
ItemUses = "whatsthatfor uses reagent recipe crafting what for writ crate reputation turn in",
ActionBarGlow = "glowingbars glow action bar buff reagent rank cooldown ready highlight",
GroupFinderFilters = "lfgforever lfg group finder filter role class tank healer whisper invite",
FishingLog = "fishing log catch pool fish skill thefishinglog spot",
QuestLines = "quest lines chain chains storyline zone btwquest prerequisite prerequisites progress todo",
SituationGear = "gear swap equip argent dawn commission trinket scholomance stratholme plaguelands mining herbalism skinning fishing gloves hat profession",
Attunements = "attune attunement onyxia molten core blackwing naxxramas key ubrs scholomance brooch",
AltItems = "bankdistro alts alt characters bank inventory banker mail syndicator",
MailCharacters = "mail mailbox send letter alts alt characters recipient address",
TwinkHelper = "forevertwink twink bracket xp experience cap gear bis pvp",
ActionBarSaver = "action bar saver dual spec talent group layout swap profile",
StanceKeybinds = "keybindswarrior keybinds keys bindings stance form macro spec",
DangerAlerts = "gtfo fire ground void zone aoe stand move alert sound",
WhatsTraining = "trainer train spells ranks cost gold level",
MacroIconSearch = "macro icons",
ProfessionCooldowns = "crafting transmute",
RecipeSources = "recipe trainer vendor drop",
XPBarText = "experience level",
RepBarText = "reputation faction",
ChatTweaks = "chat window timestamps tabs",
ChatFilters = "spam gold sellers block",
ChatSounds = "whisper sound",
HideChat = "chat combat",
CompactMinimap = "minimap buttons drawer libdbicon",
PetAndMinimapTweaks = "minimap pet zoom",
LocalTime = "clock time calendar",
HideMenuBars = "micro menu bags bar",
MovableMenuBars = "micro menu bag bar move",
CurrencyBar = "gold money currency",
ShortKeybinds = "keybind hotkey action bar",
MovableWindows = "drag move frames",
WideVendor = "merchant vendor",
ExpandLFGWindow = "dungeon finder lfg group",
LootRolls = "need greed roll loot",
TooltipTweaks = "tooltip mouse anchor",
HideClutter = "errors banners toasts talking head",
HideDamageMeter = "meter dps damage",
MovableFramerate = "fps framerate",
Performance = "fps framerate latency ping lag ms network median",
BagOptions = "bags inventory sort",
BagSlotCounter = "free slots bags",
ItemLevels = "ilvl item level",
UpgradeArrows = "upgrade better gear",
UnusableItemsTint = "red unusable",
AutoVendor = "sell junk gray repair merchant",
BulkBuy = "merchant stack buy",
AuctionTotals = "auction house ah price",
Enchants = "enchant enchanting enchants armor kit scope spike arcanum oil stone slot materials reagents cost price vendor",
DarkmoonDecks = "darkmoon faire card deck trinket blue dragon heroism maelstrom twisting nether beasts warlords elementals portals ace auction house ah price cost",
AuctionQuestItems = "auction house ah quest items buy search objective loot drop missing category",
QuestLogGuide = "questie quest log giver objectives turn in where waypoint",
SellOrKeep = "auction house ah sell keep vendor bags junk what to sell profit",
UndercutScan = "auction house ah undercut listings cancel price",
NetWorth = "gold money value",
LootLog = "loot history drops",
Wishlist = "loot drops want",
DisenchantButton = "enchanting shards",
DisenchantIcons = "enchanting shards",
AlreadyKnown = "learned recipes mounts pets",
AppearanceIcons = "transmog appearance collected",
MapWindow = "world map size",
MapReveal = "fog unexplored",
MapPoints = "dungeon entrance flight master",
Townsfolk = "innkeeper mailbox banker",
GatheringMap = "herbs ore nodes",
Waypoints = "arrow tomtom coordinates way",
CompassBar = "compass heading",
FlightTimes = "taxi flight",
TransportTimers = "boat zeppelin tram",
QuestTracker = "objectives watch scroll fold collapse zones list",
QuestLevels = "quest level",
QuestAutomation = "accept turn in quests",
BestQuestReward = "reward vendor price",
QuestItemButton = "quest item use",
RepPlanner = "reputation rep factions farm grind exalted revered honored standing watchers hyjal writs runecloth planner",
Secrets = "secrets hidden quests chains dawn waker eluviana torch sleeping bag pets toys easter eggs mysteries events holidays darkmoon faire winter veil christmas halloween hallows end lunar festival noblegarden childrens week fishing extravaganza",
InstanceLimit = "instance instances dungeon raid lockout lockouts limit per hour reset 5 nova tracker",
Farm = "farm farming gold per hour gph session loot value instance reset limit lockout kiwi",
GoldFarms = "gold farm farming money make gold per hour gph grind route solo dungeon mage aoe rogue pickpocket lockpicking hunter tribute warlock summon gathering mining herbalism skinning fishing transmute writs list guide",
Library = "library books librarian friend of the library owen thadd garion wendell tomes reading lore",
QuestPlates = "questie nameplates plates icon mobs npc kill loot progress givers turn in exclamation",
QuestPins = "questie map minimap pins icons givers objectives turn in available exclamation",
AddOnsList = "addons manager",
BugTracker = "errors lua bugs",
SuiteBar = "hotbar bar buttons macros windows launcher shortcuts slots",
MinimapButton = "minimap icon menu windows macros",
Commands = "slash reload rl",
StickyNote = "notes notepad",
GameTweaks = "camera zoom weather loot",
ConsoleVariables = "cvars cvar",
ControllerMode = "gamepad controller",
KeepAudioSynced = "sound audio device",
NameplateColors = "nameplates threat",
NpcNameplates = "nameplates npc",
PlayerNameplates = "nameplates players",
DungeonNameplates = "nameplates dungeon",
NameplateComboPoints = "combo points rogue druid",
TargetMarkers = "raid icons skull",
HideUnitFrames = "player target frame",
PartyFrames = "party group raid frames",
ClassColors = "class colors health",
HideEliteBorder = "elite dragon portrait",
NameplateThreat = "threat percent aggro nameplate tank pull",
MinimalStatusText = "health mana numbers",
DruidManaBar = "druid mana form",
TotemTimers = "shaman totems",
RangeFinder = "range distance",
}

local groupOf, rankOf, named = {}, {}, {}
local MORE = "more"
for category, list in pairs(LAYOUT) do
for rank, group in ipairs(list) do
for _, name in ipairs(group[2]) do
groupOf[name] = group[1]
rankOf[name] = rank
end
end
named[category] = true
end

-- The group key a module lists under, and its place among its category's groups.
function Groups.Of(name)
return groupOf[name] or MORE, rankOf[name] or 99
end

function Groups.Name(key)
local id = "SETTINGS_GROUP_" .. key:upper()
local text = L[id]
return text ~= id and text or key
end

function Groups.Keywords(name)
return KEYWORDS[name]
end

Groups.LAYOUT, Groups.KEYWORDS = LAYOUT, KEYWORDS
