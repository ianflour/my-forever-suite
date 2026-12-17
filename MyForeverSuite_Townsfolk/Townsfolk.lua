local _, ns = ...
local ipairs, select = ipairs, select
local UnitClass, C_Map, Enum = UnitClass, C_Map, Enum
local L = ns.L
local QuestieDB, MapPins, MapTooltip = ns.QuestieDB, ns.MapPins, ns.MapTooltip
local module = ns.NewModule("Townsfolk", L.TOWNSFOLK_DESC, {
enabled = false,
pins = true,
size = 80,
continents = false,
innkeeper = true,
mailbox = true,
banker = true,
auctioneer = true,
stable = false,
battlemaster = false,
class = true,
profession = true,
allProfessions = false,
repair = true,
food = false,
reagent = false,
poison = false,
ammo = false,
})
module.title = L.TOWNSFOLK_TITLE
module.presets = { developer = { enabled = true, options = { mailbox = false, repair = false } } }
module.category = "map"
module.added = "1.10.0"
module.internal = {}
local internal = module.internal
QuestieDB.Require(module)
module.notice[#module.notice + 1] = { text = L.TOWNSFOLK_NOTICE, description = L.TOWNSFOLK_NOTICE_DESC }
local PIXELS = 16
local FALLBACK = "Vehicle-TempleofKotmogu-CyanBall"
local KINDS = {
{ key = "innkeeper", name = L.TOWNSFOLK_INNKEEPER, desc = L.TOWNSFOLK_INNKEEPER_DESC, atlas = "innkeeper" },
{ key = "mailbox", name = L.TOWNSFOLK_MAILBOX, desc = L.TOWNSFOLK_MAILBOX_DESC, atlas = "mailbox" },
{ key = "banker", name = L.TOWNSFOLK_BANKER, desc = L.TOWNSFOLK_BANKER_DESC, atlas = "banker" },
{ key = "auctioneer", name = L.TOWNSFOLK_AUCTIONEER, desc = L.TOWNSFOLK_AUCTIONEER_DESC, atlas = "auctioneer" },
{ key = "stable", name = L.TOWNSFOLK_STABLE, desc = L.TOWNSFOLK_STABLE_DESC, atlas = "stablemaster" },
{ key = "battlemaster", name = L.TOWNSFOLK_BATTLEMASTER, desc = L.TOWNSFOLK_BATTLEMASTER_DESC,
atlas = "battlemaster" },
{ key = "class", name = L.TOWNSFOLK_CLASS, desc = L.TOWNSFOLK_CLASS_DESC, atlas = "class", trainer = true },
{ key = "profession", name = L.TOWNSFOLK_PROFESSION, desc = L.TOWNSFOLK_PROFESSION_DESC,
atlas = "profession", trainer = true },
{ key = "repair", name = L.TOWNSFOLK_REPAIR, desc = L.TOWNSFOLK_REPAIR_DESC, atlas = "repair" },
{ key = "food", name = L.TOWNSFOLK_FOOD, desc = L.TOWNSFOLK_FOOD_DESC, atlas = "food" },
{ key = "reagent", name = L.TOWNSFOLK_REAGENT, desc = L.TOWNSFOLK_REAGENT_DESC, atlas = "reagents" },
{ key = "poison", name = L.TOWNSFOLK_POISON, desc = L.TOWNSFOLK_POISON_DESC, atlas = "poisons" },
{ key = "ammo", name = L.TOWNSFOLK_AMMO, desc = L.TOWNSFOLK_AMMO_DESC, atlas = "ammunition" },
}
local SERVICES, TRAINERS, VENDORS = L.TOWNSFOLK_SECTION_SERVICES, L.TOWNSFOLK_SECTION_TRAINERS,
L.TOWNSFOLK_SECTION_VENDORS
local SECTION = {
innkeeper = SERVICES, mailbox = SERVICES, banker = SERVICES, auctioneer = SERVICES,
stable = SERVICES, battlemaster = SERVICES, class = TRAINERS, profession = TRAINERS,
repair = VENDORS, food = VENDORS, reagent = VENDORS, poison = VENDORS, ammo = VENDORS,
}
local options = {
{ key = "pins", name = L.TOWNSFOLK_PINS, description = L.TOWNSFOLK_PINS_DESC },
MapPins.SizeOption("size", nil, { requires = "pins" }),
MapPins.ContinentOption("continents", nil, { requires = "pins", description = L.TOWNSFOLK_CONTINENTS_DESC }),
}
for _, kind in ipairs(KINDS) do
options[#options + 1] = { key = kind.key, name = kind.name, description = kind.desc,
requires = "pins", section = SECTION[kind.key] }
if kind.key == "profession" then
options[#options + 1] = { key = "allProfessions", name = L.TOWNSFOLK_ALL_PROFESSIONS,
description = L.TOWNSFOLK_ALL_PROFESSIONS_DESC, requires = "profession", section = TRAINERS }
end
end
module.options = options
local function atlasOf(kind)
if not kind.found then
kind.found = MapPins.Atlas(kind.atlas, FALLBACK)
end
return kind.found
end
local function forPlayer(entry, key, db)
if key == "class" then
return entry.class == select(2, UnitClass("player"))
end
if key == "profession" then
return db.allProfessions or ns.Professions.Rank(entry.line) ~= nil
end
return true
end
local function kindOf(entry, db)
for _, kind in ipairs(KINDS) do
if entry.kinds[kind.key] and db[kind.key] and forPlayer(entry, kind.key, db) then
return kind
end
end
end
local function friendly(entry, side)
local to = entry.friendly
if entry.object then
return true
end
return to ~= nil and (to == "AH" or to == side)
end
local function mapsFor(mapID, db)
local maps = { mapID }
local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
local types = Enum.UIMapType
if info and types and info.mapType == types.Continent
and (db.continents or ns.WorldMap.Stitched()) and C_Map.GetMapChildrenInfo then
for _, child in ipairs(C_Map.GetMapChildrenInfo(mapID, nil, true) or {}) do
maps[#maps + 1] = child.mapID
end
end
return maps
end
local function fill(mapID, add)
local db = module.db
local side = ns.WorldMap.PlayerSide()
local size = PIXELS * db.size / 100
for _, zone in ipairs(mapsFor(mapID, db)) do
for _, spot in ipairs(internal.byMap[zone] or {}) do
local entry = spot.entry
local kind = friendly(entry, side) and kindOf(entry, db)
local x, y = spot.x, spot.y
if kind and zone ~= mapID then
x, y = MapPins.Translate(zone, mapID, x, y)
end
if kind and x then
local name, title = entry.name or kind.name, entry.title
add(x, y, {
atlas = atlasOf(kind), size = size, title = name,
kind = name ~= kind.name and kind.name or nil,
lines = title and title ~= kind.name and { MapTooltip.Detail(title) } or nil,
waypoint = true,
})
end
end
end
end
local layer
local function apply()
if not layer then
return
end
if module.enabled and module.db.pins and internal.ready then
layer:Enable()
layer:Refresh()
else
layer:Disable()
end
end
internal.Changed = apply
module:OnWhile(function(db)
return db.pins and db.profession and not db.allProfessions
end, { SKILL_LINES_CHANGED = ns.Frames.Coalesce(apply, 1, module) })
local MENU_KINDS = {}
for i, kind in ipairs(KINDS) do
MENU_KINDS[i] = {
name = kind.name,
get = function()
return module.db[kind.key]
end,
set = function(on)
ns.SetOption(module.name, kind.key, on)
end,
}
end
ns.WorldMap.AddFilter(4, function()
return module.enabled and true or false
end, function(root)
ns.WorldMap.FilterLayer(root, L.TOWNSFOLK_TITLE, function()
return module.db.pins
end, function(on)
ns.SetOption(module.name, "pins", on)
end, MENU_KINDS)
end)
local function start()
if module.enabled then
internal.Build()
end
end
function module:OnEnable()
layer = layer or MapPins.New(fill)
QuestieDB.OnReady(start)
end
function module:OnDisable()
QuestieDB.Cancel(start)
internal.Reset()
if layer then
layer:Disable()
end
end
function module:OnOptionChanged()
apply()
end
