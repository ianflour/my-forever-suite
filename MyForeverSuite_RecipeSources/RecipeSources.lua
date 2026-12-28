local _, ns = ...
local format, ipairs, pairs, select, sort, type, tostring, pcall, next =
string.format, ipairs, pairs, select, table.sort, type, tostring, pcall, next
local GetTime = GetTime
local floor, sqrt, huge = math.floor, math.sqrt, math.huge
local UnitGUID, UnitName, UnitClass, UnitFactionGroup, GetRealmName =
UnitGUID, UnitName, UnitClass, UnitFactionGroup, GetRealmName
local C_TradeSkillUI, C_Map, C_Item, C_Spell = C_TradeSkillUI, C_Map, C_Item, C_Spell
local L = ns.L
local Professions = ns.Professions

-- Recipe Sources: where every profession recipe comes from (trainers, vendors, drops,
-- containers, quests, reputation, world events), which of your characters know it or can
-- learn it, and who can craft an item. Source data is generated from ForeverDB.
local module = ns.NewModule("RecipeSources", L.RECIPESOURCES_DESC, {
enabled = false,
panel = true,
panelOpen = true,
otherFaction = false,
recipeTooltip = true,
sourceTooltip = true,
craftedTooltip = true,
vendorTooltip = true,
merchantBadges = true,
pins = true,
pinsSize = 100,
pinsSoon = true,
characters = {},
layout = {},
})
module.title = L.RECIPESOURCES_TITLE
module.category = "character"
module.added = "1.12.0"
local internal = {}
module.internal = internal

local WINDOW, TOOLTIPS, MAP = L.RECIPESOURCES_SECTION_WINDOW, L.RECIPESOURCES_SECTION_TOOLTIPS,
L.RECIPESOURCES_SECTION_MAP
module.options = {
{ key = "panel", name = L.RECIPESOURCES_PANEL, description = L.RECIPESOURCES_PANEL_DESC, section = WINDOW },
{ key = "otherFaction", name = L.RECIPESOURCES_OTHER_FACTION, description = L.RECIPESOURCES_OTHER_FACTION_DESC,
section = WINDOW },
{ key = "recipeTooltip", name = L.RECIPESOURCES_RECIPE_TOOLTIP,
description = L.RECIPESOURCES_RECIPE_TOOLTIP_DESC, section = TOOLTIPS },
{ key = "sourceTooltip", name = L.RECIPESOURCES_SOURCE_TOOLTIP,
description = L.RECIPESOURCES_SOURCE_TOOLTIP_DESC, section = TOOLTIPS },
{ key = "craftedTooltip", name = L.RECIPESOURCES_CRAFTED_TOOLTIP,
description = L.RECIPESOURCES_CRAFTED_TOOLTIP_DESC, section = TOOLTIPS },
{ key = "vendorTooltip", name = L.RECIPESOURCES_VENDOR_TOOLTIP,
description = L.RECIPESOURCES_VENDOR_TOOLTIP_DESC, section = TOOLTIPS },
{ key = "merchantBadges", name = L.RECIPESOURCES_MERCHANT, description = L.RECIPESOURCES_MERCHANT_DESC,
section = TOOLTIPS },
{ key = "pins", name = L.RECIPESOURCES_PINS, description = L.RECIPESOURCES_PINS_DESC, section = MAP },
{ key = "pinsSoon", name = L.RECIPESOURCES_PINS_SOON, description = L.RECIPESOURCES_PINS_SOON_DESC,
section = MAP, requires = "pins" },
ns.MapPins.SizeOption("pinsSize", MAP, { requires = "pins" }),
}

-- How far below a recipe's skill still counts as "soon".
local SOON = 25
internal.SOON = SOON

-- ------------------------------------------------------------------ characters

local function me()
local guid = UnitGUID("player")
return ns.IsText(guid) and guid or nil
end
internal.me = me

local function side()
local faction = UnitFactionGroup("player")
return faction == "Alliance" and "A" or faction == "Horde" and "H" or nil
end

-- Reads this character's professions; returns true if anything changed.
local function readSkills(entry)
local skills = {}
for line in pairs(internal.lines or {}) do
local level, most = Professions.Progress(line)
if ns.IsNumber(level) then
skills[line] = { level, ns.IsNumber(most) and most or level }
end
end
local old = entry.skills or {}
entry.skills = skills
for line, rank in pairs(skills) do
local was = old[line]
if not was or was[1] ~= rank[1] or was[2] ~= rank[2] then
return true
end
end
for line in pairs(old) do
if not skills[line] then
return true
end
end
return false
end

local function remember()
local guid = me()
if not guid then
return nil
end
local db = module.db
local entry = type(db.characters[guid]) == "table" and db.characters[guid] or {}
db.characters[guid] = entry
entry.name = UnitName("player") or entry.name
entry.realm = GetRealmName and GetRealmName() or entry.realm
entry.class = select(2, UnitClass("player")) or entry.class
entry.side = side() or entry.side
entry.known = type(entry.known) == "table" and entry.known or {}
entry.skills = type(entry.skills) == "table" and entry.skills or {}
return entry
end
internal.remember = remember

-- Characters: this one first, then by name. Only ones with a profession we know of.
function internal.Characters()
local list, mine = {}, me()
for guid, entry in pairs(module.db.characters) do
if type(entry) == "table" and entry.name and (guid == mine or next(entry.skills or {})) then
list[#list + 1] = { guid = guid, entry = entry, mine = guid == mine }
end
end
sort(list, function(a, b)
if a.mine ~= b.mine then
return a.mine
end
return (a.entry.name or "") < (b.entry.name or "")
end)
return list
end

function internal.ColoredName(entry)
local color = entry.class and ns.Colors.ClassToken(entry.class)
if type(color) == "table" and color.WrapTextInColorCode then
return color:WrapTextInColorCode(entry.name or "?")
end
return entry.name or "?"
end

local IsPlayerSpell = IsPlayerSpell
local function playerKnows(spell)
if not IsPlayerSpell then
return false
end
local ok, known = pcall(IsPlayerSpell, spell)
return ok and ns.IsTrue(known)
end

-- Does this character know the recipe?
function internal.Knows(guid, entry, spell)
if entry.known and entry.known[spell] then
return true
end
return guid == me() and playerKnows(spell)
end

-- "known", "now", "soon", "later", "cap" (needs more training) or "none" (lacks the profession).
function internal.State(guid, entry, spell)
local recipe = internal.spells[spell]
if not recipe then
return nil
end
if internal.Knows(guid, entry, spell) then
return "known"
end
local skill = entry.skills and entry.skills[recipe[1]]
if not skill then
return "none"
end
local need = recipe[2]
if skill[1] >= need then
return "now"
end
if need > skill[2] then
return "cap", skill[1]
end
if need - skill[1] <= SOON then
return "soon", skill[1]
end
return "later", skill[1]
end

internal.STATE_COLORS = {
known = GRAY_FONT_COLOR, now = GREEN_FONT_COLOR, soon = YELLOW_FONT_COLOR,
later = RED_FONT_COLOR, cap = ORANGE_FONT_COLOR or RED_FONT_COLOR, none = GRAY_FONT_COLOR,
}

-- Learn the recipes known in the open profession window (only this character's own window).
local function ownWindow()
local T = C_TradeSkillUI
if not (T and T.GetAllRecipeIDs) then
return false
end
for _, check in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting", "IsRuneforging" }) do
local fn = T[check]
if fn and ns.IsTrue(fn()) then
return false
end
end
return true
end

local function scanWindow()
if not ownWindow() then
return
end
local entry = remember()
if not entry then
return
end
local T = C_TradeSkillUI
local spells = internal.spells
local changed = false
for _, id in ipairs(T.GetAllRecipeIDs() or {}) do
if spells[id] then
local info = T.GetRecipeInfo(id)
local learned = info and ns.IsTrue(info.learned)
if learned and not entry.known[id] then
entry.known[id] = true
changed = true
end
end
end
local info = T.GetBaseProfessionInfo and T.GetBaseProfessionInfo()
local line = info and info.professionID
if ns.IsNumber(line) and ns.IsNumber(info.skillLevel) and info.skillLevel > 0 and internal.lines[line] then
local most = ns.IsNumber(info.maxSkillLevel) and info.maxSkillLevel or info.skillLevel
entry.skills[line] = { info.skillLevel, most }
end
if changed then
internal.Changed()
end
end

-- Forget the recipes of professions this character no longer has.
local function refreshSkills()
local entry = remember()
if not entry then
return
end
local changed = readSkills(entry)
for spell in pairs(entry.known) do
local recipe = internal.spells[spell]
if recipe and not entry.skills[recipe[1]] then
entry.known[spell] = nil
changed = true
end
end
if changed then
internal.Changed()
end
end

local function onLearned(_, recipeID)
local entry = remember()
if entry and ns.IsNumber(recipeID) and internal.spells[recipeID] then
entry.known[recipeID] = true
internal.Changed()
end
end

-- ------------------------------------------------------------------ lookups

local made
-- crafted item -> list of recipe spells
function internal.MadeBy(item)
if not made then
made = {}
for spell, recipe in internal.spellsEach() do
local product = recipe[3]
if product > 0 then
local list = made[product] or {}
made[product] = list
list[#list + 1] = spell
end
end
end
return made[item]
end

function internal.SpellOfItem(item)
local row = internal.items[item]
return row and row[1]
end

local function itemName(item)
local name = C_Item.GetItemNameByID(item)
if ns.IsText(name, true) then
return name
end
if C_Item.RequestLoadItemDataByID then
C_Item.RequestLoadItemDataByID(item)
end
end
internal.ItemName = itemName

function internal.SpellName(spell)
local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spell)
if ns.IsText(name, true) then
return name
end
local recipe = internal.spells[spell]
local product = recipe and recipe[3] > 0 and itemName(recipe[3])
return product or ("#" .. spell)
end

function internal.LineName(line)
return Professions.LineName(line) or ("#" .. line)
end

function internal.MapName(map)
local info = map and map > 0 and C_Map.GetMapInfo(map)
return info and info.name or nil
end

-- Where the player is, in world coordinates.
local here
local function playerSpot()
if here and here.at == GetTime() then
return here
end
here = { at = GetTime() }
local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
local pos = ns.IsNumber(map) and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
if pos and C_Map.GetWorldPosFromMapPos then
local ok, continent, world = pcall(C_Map.GetWorldPosFromMapPos, map, pos)
if ok and continent and world then
here.continent, here.x, here.y = continent, world:GetXY()
end
end
return here
end

local worldSpots = {}
local function distance(map, x, y)
if not (map and map > 0 and C_Map.GetWorldPosFromMapPos and CreateVector2D) then
return huge
end
local spot = playerSpot()
if not spot.continent then
return huge
end
local key = map * 1000000 + x * 1000 + y
local world = worldSpots[key]
if world == nil then
world = false
local ok, continent, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 1000, y / 1000))
if ok and continent and pos then
local wx, wy = pos:GetXY()
world = { continent, wx, wy }
end
worldSpots[key] = world
end
if not world or world[1] ~= spot.continent then
return huge
end
local dx, dy = world[2] - spot.x, world[3] - spot.y
return sqrt(dx * dx + dy * dy)
end
internal.Distance = distance

-- Is an NPC on the player's side? 1 Alliance, 2 Horde, 3 both, 0 unknown or hostile.
local SIDE_BITS = { A = 1, H = 2 }
function internal.Friendly(npcSide)
local mine = SIDE_BITS[side() or ""] or 3
return npcSide == 0 or npcSide == 3 or npcSide == mine
end

local function npcSource(kind, npc, extra)
local n = internal.npcs[npc]
if not n then
return nil
end
local source = {
kind = kind, id = npc, name = n[1], title = n[2] ~= "" and n[2] or nil, side = n[3],
low = n[4], high = n[5], map = n[6], x = n[7], y = n[8], event = n[9] > 0 and internal.events[n[9]] or nil,
instance = n[10] and n[10] > 0 and n[10] or nil,
}
for key, value in pairs(extra or {}) do
source[key] = value
end
return source
end

local ORDER = { trainer = 1, vendor = 2, quest = 3, drop = 4, object = 5 }

-- Every source of a recipe spell, nearest friendly first within each kind.
-- Returns sources, and a summary: { more drops, more objects, recipe items }.
function internal.Sources(spell, everyone)
local recipe = internal.spells[spell]
if not recipe then
return {}, {}
end
local list, extra = {}, { items = recipe[7], dropsMore = 0, objectsMore = 0 }
local trainers = recipe[8]
for i = 1, #trainers, 2 do
local source = npcSource("trainer", trainers[i], { cost = trainers[i + 1], need = recipe[2] })
if source then
list[#list + 1] = source
end
end
for _, item in ipairs(recipe[7]) do
local row = internal.items[item]
if row then
local limited = {}
for i = 1, #row[5], 2 do
limited[row[5][i]] = row[5][i + 1]
end
local rep = row[11] > 0 and { faction = row[11], standing = row[12] } or nil
for _, npc in ipairs(row[4]) do
local source = npcSource("vendor", npc, { item = item, cost = row[3], limited = limited[npc], rep = rep })
if source then
list[#list + 1] = source
end
end
for i = 1, #row[6], 2 do
local source = npcSource("drop", row[6][i], { item = item, chance = row[6][i + 1] })
if source then
list[#list + 1] = source
end
end
extra.dropsMore = extra.dropsMore + row[7] - floor(#row[6] / 2)
for i = 1, #row[8], 2 do
local o = internal.objects[row[8][i]]
if o then
list[#list + 1] = { kind = "object", id = row[8][i], name = o[1], map = o[2], x = o[3], y = o[4],
item = item, chance = row[8][i + 1], side = 0, instance = o[5] and o[5] > 0 and o[5] or nil }
end
end
extra.objectsMore = extra.objectsMore + row[9] - floor(#row[8] / 2)
for _, quest in ipairs(row[10]) do
local q = internal.quests[quest]
if q then
local giver = q[3] > 0 and internal.npcs[q[3]]
list[#list + 1] = {
kind = "quest", id = quest, name = q[1], level = q[2], item = item, side = giver and giver[3] or 0,
giver = giver and giver[1], map = giver and giver[6] or 0, x = giver and giver[7] or 0,
y = giver and giver[8] or 0,
}
end
end
end
end
local db = module.db
local kept = {}
for _, source in ipairs(list) do
source.friendly = internal.Friendly(source.side)
if everyone or db.otherFaction or source.friendly or source.kind == "drop" then
source.far = distance(source.map, source.x, source.y)
kept[#kept + 1] = source
end
end
sort(kept, function(a, b)
if a.kind ~= b.kind then
return ORDER[a.kind] < ORDER[b.kind]
end
if a.friendly ~= b.friendly then
return a.friendly
end
if a.kind == "drop" or a.kind == "object" then
if a.chance ~= b.chance then
return a.chance > b.chance
end
end
if a.far ~= b.far then
return a.far < b.far
end
return (a.name or "") < (b.name or "")
end)
return kept, extra
end

-- The kinds of source a recipe has, for short summaries.
function internal.Kinds(spell)
local recipe = internal.spells[spell]
local kinds = {}
if not recipe then
return kinds
end
if #recipe[8] > 0 then
kinds.trainer = true
end
for _, item in ipairs(recipe[7]) do
local row = internal.items[item]
if row then
kinds.vendor = kinds.vendor or #row[4] > 0
kinds.drop = kinds.drop or row[7] > 0
kinds.object = kinds.object or row[9] > 0
kinds.quest = kinds.quest or #row[10] > 0
kinds.rep = kinds.rep or row[11] > 0
end
end
return kinds
end

-- "1.25%" from hundredths of a percent.
function internal.Chance(chance)
local percent = chance / 100
if percent >= 10 then
return format("%d%%", floor(percent + 0.5))
elseif percent >= 1 then
return format("%.1f%%", percent)
end
return format("%.2f%%", percent)
end

local GetRealZoneText = GetRealZoneText
local function instanceName(instance)
if not (instance and GetRealZoneText) then
return nil
end
local ok, name = pcall(GetRealZoneText, instance)
return ok and ns.IsText(name, true) and name or nil
end

function internal.Where(source)
local zone = internal.MapName(source.map)
if not zone then
return instanceName(source.instance)
end
if source.x and source.x > 0 then
return format(L.RECIPESOURCES_WHERE, zone, source.x / 10, source.y / 10)
end
return zone
end

function internal.Standing(standing)
return _G["FACTION_STANDING_LABEL" .. standing] or tostring(standing)
end

-- Is the player's standing with a faction high enough? nil when unknown.
function internal.HasStanding(faction, standing)
local R = C_Reputation
if R and R.GetFactionDataByID then
local ok, data = pcall(R.GetFactionDataByID, faction)
if ok and type(data) == "table" and ns.IsNumber(data.reaction) then
return data.reaction >= standing
end
end
if GetFactionInfoByID then
local ok, _, _, reaction = pcall(GetFactionInfoByID, faction)
if ok and ns.IsNumber(reaction) then
return reaction >= standing
end
end
end

function internal.FactionName(faction)
local R = C_Reputation
if R and R.GetFactionDataByID then
local ok, data = pcall(R.GetFactionDataByID, faction)
if ok and type(data) == "table" and ns.IsText(data.name, true) then
return data.name
end
end
return internal.factions[faction] or ("#" .. faction)
end

function internal.Waypoint(source)
if not (source.map and source.map > 0 and source.x and source.x > 0) then
ns.Print(L.RECIPESOURCES_NO_SPOT)
return
end
local name = source.giver or source.name
local ok = ns.WorldMap.SetWaypoint(source.map, source.x / 1000, source.y / 1000, name)
if ok then
module:Print(format(L.RECIPESOURCES_WAYPOINT, name, internal.Where(source) or ""))
else
ns.Print(L.RECIPESOURCES_NO_WAYPOINT)
end
end

function internal.Link(item)
local _, link = C_Item.GetItemInfo(item)
local util = _G.ChatFrameUtil
local insert = util and util.InsertLink or _G.ChatEdit_InsertLink
if link and insert then
insert(link)
end
end

-- ------------------------------------------------------------------ change fan-out

local listeners = {}
function internal.OnChanged(fn)
listeners[#listeners + 1] = fn
end
internal.Changed = ns.Frames.Coalesce(function()
for _, fn in ipairs(listeners) do
ns.Call(fn)
end
end, 0.2, module)

function internal.Ready()
if internal.lines then
return true
end
if not internal.spells then
return false
end
internal.lines = {}
-- the first number of a row is its skill line: no need to read every row at login
for _, text in internal.spellsEach(true) do
internal.lines[tonumber(text:match("^%d+"))] = true
end
return true
end

-- ------------------------------------------------------------------ slash

function internal.Search(text)
text = ns.IsText(text, true) and text:lower():match("^%s*(.-)%s*$") or ""
local found = {}
if text == "" then
return found
end
for spell, recipe in internal.spellsEach() do
local name = internal.SpellName(spell)
local product = recipe[3] > 0 and itemName(recipe[3])
if (name and name:lower():find(text, 1, true)) or (product and product:lower():find(text, 1, true)) then
found[#found + 1] = spell
end
end
sort(found, function(a, b)
return internal.SpellName(a) < internal.SpellName(b)
end)
return found
end

local function slash(text)
if internal.OpenFinder then
internal.OpenFinder(text)
end
end

function module:OnEnable()
internal.Ready()
remember()
refreshSkills()
self:On("PLAYER_ENTERING_WORLD", refreshSkills)
self:On("SKILL_LINES_CHANGED", ns.Frames.Coalesce(refreshSkills, 1, module))
self:On("CHAT_MSG_SKILL", ns.Frames.Coalesce(refreshSkills, 1, module))
self:On("TRADE_SKILL_SHOW", scanWindow)
self:On("TRADE_SKILL_LIST_UPDATE", ns.Frames.Coalesce(scanWindow, 0.5, module))
self:On("NEW_RECIPE_LEARNED", onLearned)
ns.Slash.Add("MFSRECIPES", "/recipes", slash, L.RECIPESOURCES_SLASH_HELP)
for _, fn in ipairs(internal.enablers or {}) do
fn()
end
end

function module:OnDisable()
ns.Slash.Remove("MFSRECIPES", "/recipes")
for _, fn in ipairs(internal.disablers or {}) do
fn()
end
end

function module:OnOptionChanged()
internal.Changed()
end

function internal.WhenEnabled(on, off)
internal.enablers = internal.enablers or {}
internal.disablers = internal.disablers or {}
internal.enablers[#internal.enablers + 1] = on
internal.disablers[#internal.disablers + 1] = off
end

module.actions = {
{ name = L.RECIPESOURCES_FINDER, button = L.RECIPESOURCES_FINDER_BUTTON, description = L.RECIPESOURCES_FINDER_DESC,
fn = function() slash("") end },
ns.Slash.MacroAction(L.RECIPESOURCES_MACRO_WHAT, "Recipes - MFS", "INV_Scroll_04", "/recipes"),
{ name = L.RECIPESOURCES_FORGET, button = L.RECIPESOURCES_FORGET_BUTTON, description = L.RECIPESOURCES_FORGET_DESC,
fn = function()
ns.Confirm("RECIPESOURCES_FORGET", L.RECIPESOURCES_FORGET_CONFIRM, function()
local mine = me()
for guid in pairs(module.db.characters) do
if guid ~= mine then
module.db.characters[guid] = nil
end
end
internal.Changed()
end)
end },
}
