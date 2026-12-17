local _, ns = ...
local _G, pairs, ipairs, type, sort, tonumber, pcall = _G, pairs, ipairs, type, table.sort, tonumber, pcall
local format, gmatch, match, lower, concat = string.format, string.gmatch, string.match, string.lower, table.concat
local floor, abs = math.floor, math.abs
local C_Item, UnitStat, UnitLevel = C_Item, UnitStat, UnitLevel
local L = ns.L
local ItemStats = {}
ns.ItemStats = ItemStats
ItemStats.KEYS = {
ITEM_MOD_STRENGTH_SHORT = "STR",
ITEM_MOD_AGILITY_SHORT = "AGI",
ITEM_MOD_STAMINA_SHORT = "STA",
ITEM_MOD_INTELLECT_SHORT = "INT",
ITEM_MOD_SPIRIT_SHORT = "SPI",
ITEM_MOD_HEALTH_SHORT = "HEALTH",
ITEM_MOD_MANA_SHORT = "MANA",
ITEM_MOD_ATTACK_POWER_SHORT = "AP",
ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "RAP",
ITEM_MOD_SPELL_POWER_SHORT = { "SP", "HEAL" },
ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "SP",
ITEM_MOD_SPELL_HEALING_DONE_SHORT = "HEAL",
ITEM_MOD_MANA_REGENERATION_SHORT = "MP5",
ITEM_MOD_POWER_REGEN0_SHORT = "MP5",
ITEM_MOD_HEALTH_REGEN_SHORT = "HP5",
ITEM_MOD_HEALTH_REGENERATION_SHORT = "HP5",
ITEM_MOD_HIT_RATING_SHORT = { "HIT", "SPELLHIT" },
ITEM_MOD_HIT_MELEE_RATING_SHORT = "HIT",
ITEM_MOD_HIT_RANGED_RATING_SHORT = "HIT",
ITEM_MOD_HIT_SPELL_RATING_SHORT = "SPELLHIT",
ITEM_MOD_CRIT_RATING_SHORT = { "CRIT", "SPELLCRIT" },
ITEM_MOD_CRIT_MELEE_RATING_SHORT = "CRIT",
ITEM_MOD_CRIT_RANGED_RATING_SHORT = "CRIT",
ITEM_MOD_CRIT_SPELL_RATING_SHORT = "SPELLCRIT",
ITEM_MOD_HASTE_RATING_SHORT = "HASTE",
ITEM_MOD_HASTE_MELEE_RATING_SHORT = "HASTE",
ITEM_MOD_HASTE_RANGED_RATING_SHORT = "HASTE",
ITEM_MOD_HASTE_SPELL_RATING_SHORT = "HASTE",
ITEM_MOD_EXPERTISE_RATING_SHORT = "EXPERTISE",
ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = "ARMORPEN",
ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "DEF",
ITEM_MOD_DODGE_RATING_SHORT = "DODGE",
ITEM_MOD_PARRY_RATING_SHORT = "PARRY",
ITEM_MOD_BLOCK_RATING_SHORT = "BLOCK",
ITEM_MOD_BLOCK_VALUE_SHORT = "BLOCKVALUE",
ITEM_MOD_EXTRA_ARMOR_SHORT = "ARMOR",
RESISTANCE0_NAME = "ARMOR",
RESISTANCE2_NAME = "RES_FIRE",
RESISTANCE3_NAME = "RES_NATURE",
RESISTANCE4_NAME = "RES_FROST",
RESISTANCE5_NAME = "RES_SHADOW",
RESISTANCE6_NAME = "RES_ARCANE",
ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "DPS",
}
ItemStats.LINE_KEYS = {
ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "AP",
}
for _, school in ipairs({ "FIRE", "FROST", "SHADOW", "ARCANE", "NATURE", "HOLY" }) do
ItemStats.LINE_KEYS["ITEM_MOD_" .. school .. "_DAMAGE_DONE_SHORT"] = "SP"
end
for _, school in ipairs({ "SPELL", "FIRE", "FROST", "SHADOW", "ARCANE", "NATURE" }) do
ItemStats.LINE_KEYS["ITEM_MOD_" .. school .. "_PENETRATION_SHORT"] = "SP"
end
for _, kind in ipairs({ "BEAST", "DEMON", "DRAGONKIN", "ELEMENTAL", "GIANT", "HUMANOID", "MECHANICAL",
"UNDEAD" }) do
ItemStats.LINE_KEYS["ITEM_MOD_ATTACK_POWER_VS_" .. kind .. "_SHORT"] = "AP"
ItemStats.LINE_KEYS["ITEM_MOD_SPELL_DAMAGE_VS_" .. kind .. "_SHORT"] = "SP"
end
for _, skill in ipairs({ "ALCHEMY", "BLACKSMITHING", "COOKING", "ENCHANTING", "ENGINEERING", "FIRST_AID",
"FISHING", "HERBALISM", "JEWELCRAFTING", "LEATHERWORKING", "MINING", "SKINNING", "TAILORING",
"AXES", "BOWS", "CROSSBOWS", "DAGGERS", "DUAL_WIELD", "FIST_WEAPONS", "GUNS", "MACES", "POLEARMS",
"STAVES", "SWORDS", "THROWN", "TWOHANDED_AXES", "TWOHANDED_MACES", "TWOHANDED_SWORDS", "WANDS" }) do
ItemStats.LINE_KEYS["ITEM_MOD_" .. skill .. "_SHORT"] = "SKILL"
end
ItemStats.ORDER = {
"STR", "AGI", "STA", "INT", "SPI", "HEALTH", "MANA",
"AP", "RAP", "HIT", "CRIT", "HASTE", "EXPERTISE", "ARMORPEN",
"SP", "HEAL", "SPELLHIT", "SPELLCRIT", "MP5", "HP5",
"ARMOR", "DEF", "DODGE", "PARRY", "BLOCK", "BLOCKVALUE",
"DPS", "DPS_OFF", "DPS_RANGED",
"RES_FIRE", "RES_NATURE", "RES_FROST", "RES_SHADOW", "RES_ARCANE",
}
ItemStats.PERCENT = {
HIT = true, CRIT = true, HASTE = true, EXPERTISE = true, SPELLHIT = true, SPELLCRIT = true,
DODGE = true, PARRY = true, BLOCK = true,
}
local RATINGS = {
HIT = { "CR_HIT_MELEE", 10 },
SPELLHIT = { "CR_HIT_SPELL", 10 },
CRIT = { "CR_CRIT_MELEE", 14 },
SPELLCRIT = { "CR_CRIT_SPELL", 14 },
HASTE = { "CR_HASTE_MELEE", 10 },
EXPERTISE = { "CR_EXPERTISE", 10 },
DODGE = { "CR_DODGE", 12 },
PARRY = { "CR_PARRY", 15 },
BLOCK = { "CR_BLOCK", 5 },
}
local function clientRate(index)
local fn = _G.GetCombatRatingBonusForCombatRatingValue
if type(fn) == "function" then
local ok, value = pcall(fn, index, 100)
if ok and ns.IsNumber(value) and value > 0 then
return value / 100
end
end
local rating, bonus = _G.GetCombatRating, _G.GetCombatRatingBonus
if type(rating) == "function" and type(bonus) == "function" then
local okR, points = pcall(rating, index)
local okB, given = pcall(bonus, index)
if okR and okB and ns.IsNumber(points) and ns.IsNumber(given) and points > 0 and given > 0 then
return given / points
end
end
return nil
end
local ratingLevel, ratingRates
function ItemStats.RatingRates()
local level = UnitLevel and UnitLevel("player")
if ratingRates and level == ratingLevel then
return ratingRates, ratingRates.sources
end
ratingLevel, ratingRates = level, { sources = {} }
for key, rating in pairs(RATINGS) do
local index = _G[rating[1]]
local rate = ns.IsNumber(index) and clientRate(index)
ratingRates[key] = rate or 1 / rating[2]
ratingRates.sources[key] = rate and "client" or "seed"
end
return ratingRates, ratingRates.sources
end
local unknown = {}
function ItemStats.Normalize(raw)
local stats = {}
if type(raw) ~= "table" then
return stats
end
local rates = ItemStats.RatingRates()
local function add(ours, value)
stats[ours] = (stats[ours] or 0) + value * (rates[ours] or 1)
end
for key, value in pairs(raw) do
if ns.IsReadable(key) and ns.IsNumber(value) then
local ours = ItemStats.KEYS[key]
if type(ours) == "table" then
for _, each in ipairs(ours) do
add(each, value)
end
elseif ours then
add(ours, value)
elseif type(key) == "string" and not ItemStats.LINE_KEYS[key] then
unknown[key] = true
end
end
end
return stats
end
function ItemStats.Unknown()
local list = {}
for key in pairs(unknown) do
list[#list + 1] = key
end
sort(list)
return list
end
local cache, cacheLevel = {}, nil
local MAX_CACHED = 1000
local cached = 0
ItemStats.MAX_CACHED = MAX_CACHED
function ItemStats.Get(link)
if not ns.IsText(link, true) then
return nil
end
local level = UnitLevel and UnitLevel("player")
if level ~= cacheLevel then
cache, cacheLevel, cached = {}, level, 0
end
local info = cache[link]
if info then
return info
end
if not (C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemInfo) then
return nil
end
local itemID, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
if not (ns.IsNumber(itemID)) then
return nil
end
local name, _, _, itemLevel, minLevel = C_Item.GetItemInfo(link)
if not ns.IsText(name, true) then
if C_Item.RequestLoadItemDataByID then
C_Item.RequestLoadItemDataByID(itemID)
end
return nil, itemID
end
local raw = C_Item.GetItemStats and C_Item.GetItemStats(link)
info = {
id = itemID,
slot = ns.IsText(equipLoc) and equipLoc or "",
classID = ns.IsReadable(classID) and classID or nil,
subclassID = ns.IsReadable(subclassID) and subclassID or nil,
level = ns.IsNumber(itemLevel) and itemLevel or 0,
minLevel = ns.IsNumber(minLevel) and minLevel or 0,
stats = ItemStats.Normalize(ns.IsReadable(raw) and raw or nil),
}
if cached >= MAX_CACHED then
cache, cached = {}, 0
end
cache[link] = info
cached = cached + 1
return info
end
local DPS_KEYS = {
INVTYPE_WEAPONOFFHAND = "DPS_OFF",
INVTYPE_RANGED = "DPS_RANGED",
INVTYPE_RANGEDRIGHT = "DPS_RANGED",
INVTYPE_THROWN = "DPS_RANGED",
}
function ItemStats.Slotted(stats, slot)
local key = DPS_KEYS[slot]
if not (key and stats.DPS) then
return stats
end
local copy = {}
for k, v in pairs(stats) do
copy[k] = v
end
copy[key] = copy.DPS
copy.DPS = nil
return copy
end
function ItemStats.Score(stats, weights)
local total = 0
for key, value in pairs(stats) do
local weight = weights[key]
if weight and weight ~= 0 then
total = total + value * weight
end
end
return total
end
function ItemStats.Compare(score, rival, threshold)
if rival <= 0 then
return score > 0, nil
end
local percent = (score - rival) / rival * 100
return percent > (threshold or 0), percent
end
local STRING_NAMES = {
STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit",
HEALTH = "Health", MANA = "Mana", AP = "Ap", RAP = "Rap", HIT = "HitRating", CRIT = "CritRating",
HASTE = "HasteRating", EXPERTISE = "ExpertiseRating", ARMORPEN = "ArmorPenetration",
SP = "SpellPower", HEAL = "Healing", SPELLHIT = "SpellHitRating", SPELLCRIT = "SpellCritRating",
MP5 = "Mp5", HP5 = "Hp5", ARMOR = "Armor", DEF = "Defense", DODGE = "DodgeRating",
PARRY = "ParryRating", BLOCK = "BlockRating", BLOCKVALUE = "BlockValue", DPS = "Dps",
DPS_OFF = "OffHandDps", DPS_RANGED = "RangedDps", RES_FIRE = "FireResist",
RES_NATURE = "NatureResist", RES_FROST = "FrostResist", RES_SHADOW = "ShadowResist",
RES_ARCANE = "ArcaneResist",
}
local STRING_KEYS = {}
for key, name in pairs(STRING_NAMES) do
STRING_KEYS[lower(name)] = key
end
for name, key in pairs({ spelldamage = "SP", meleedps = "DPS", mainhanddps = "DPS", crit = "CRIT",
hit = "HIT", spellcrit = "SPELLCRIT", spellhit = "SPELLHIT", haste = "HASTE", expertise = "EXPERTISE",
dodge = "DODGE", parry = "PARRY", block = "BLOCK", attackpower = "AP", rangedattackpower = "RAP",
healingpower = "HEAL", manaregen = "MP5", healthregen = "HP5", defenserating = "DEF",
armorpenetrationrating = "ARMORPEN", bonusarmor = "ARMOR" }) do
STRING_KEYS[name] = key
end
local function weightText(value)
return ns.Text.Decimal(value, 2)
end
function ItemStats.WeightString(name, class, spec, weights)
local parts = {}
local className = lower(class or "")
className = className:sub(1, 1):upper() .. className:sub(2)
parts[#parts + 1] = "Class=" .. className
parts[#parts + 1] = "Spec=" .. (spec or "")
for _, key in ipairs(ItemStats.ORDER) do
local weight = weights[key]
if type(weight) == "number" and weight ~= 0 then
parts[#parts + 1] = STRING_NAMES[key] .. "=" .. weightText(weight)
end
end
local title = (name or ""):gsub('"', "")
return format('( Pawn: v1: "%s": %s )', title, concat(parts, ", "))
end
function ItemStats.ParseWeightString(text)
if type(text) ~= "string" then
return nil, "format"
end
local name, body = match(text, '^%s*%(%s*[Pp][Aa][Ww][Nn]%s*:%s*[Vv]1%s*:%s*"([^"]*)"%s*:%s*(.-)%s*%)%s*$')
if not body then
return nil, "format"
end
local weights, unknown, any = {}, {}, false
for pair in gmatch(body, "[^,]+") do
local key, value = match(pair, "^%s*([%w_]+)%s*=%s*(.-)%s*$")
if key then
local lowered = lower(key)
if lowered == "class" or lowered == "spec" then
any = true
else
local ours = STRING_KEYS[lowered]
local number = tonumber(value)
if ours and number then
weights[ours] = number
any = true
else
unknown[#unknown + 1] = key
end
end
end
end
if not any then
return nil, "format"
end
sort(unknown)
return weights, name, unknown
end
local function callNumber(name, ...)
local fn = _G[name]
if type(fn) ~= "function" then
return nil
end
local ok, value = pcall(fn, ...)
if ok and ns.IsNumber(value) then
return value
end
return nil
end
local function total(stat)
if not UnitStat then
return nil
end
local ok, _, value = pcall(UnitStat, "player", stat)
if ok and ns.IsNumber(value) and value > 0 then
return value
end
return nil
end
local function perPoint(name, stat, amount)
local value = callNumber(name, stat, amount)
return value and value / amount or nil
end
local function percentPerOwnPoint(name, stat, noArgs)
local points = total(stat)
if not points then
return nil
end
local value
if noArgs then
value = callNumber(name)
else
value = callNumber(name, stat, points)
end
return value and value * 100 / points or nil
end
function ItemStats.PlayerRates()
local rates = {}
rates.AP_STR = perPoint("GetAttackPowerForStat", 1, 100)
rates.AP_AGI = perPoint("GetAttackPowerForStat", 2, 100)
rates.RAP_AGI = perPoint("GetRangedAttackPowerForStat", 2, 100)
rates.CRIT_AGI = percentPerOwnPoint("GetCritChanceFromStat", 2)
rates.DODGE_AGI = percentPerOwnPoint("GetDodgeChanceFromAttribute", 2, true)
rates.SPELLCRIT_INT = percentPerOwnPoint("GetSpellCritChanceFromStat", 4)
rates.HEALTH_STA = callNumber("UnitHPPerStamina", "player")
local manaPerInt = _G.MANA_PER_INTELLECT
rates.MANA_INT = type(manaPerInt) == "number" and manaPerInt or nil
rates.ARMOR_AGI = 2
local perBlock = _G.BLOCK_VALUE_PER_STRENGTH
rates.BLOCKVALUE_STR = type(perBlock) == "number" and perBlock > 0 and 1 / perBlock or nil
return rates
end
local function round(value)
return floor(value * 100 + 0.5) / 100
end
function ItemStats.DeriveAttributes(weights, rates)
local function w(key)
return weights[key] or 0
end
local derived = {}
if rates.AP_STR then
derived.STR = round(rates.AP_STR * w("AP") + (rates.BLOCKVALUE_STR or 0) * w("BLOCKVALUE"))
end
if rates.AP_AGI and rates.CRIT_AGI and rates.DODGE_AGI then
derived.AGI = round(rates.AP_AGI * w("AP") + (rates.RAP_AGI or 0) * w("RAP")
+ rates.CRIT_AGI * w("CRIT") + rates.DODGE_AGI * w("DODGE") + (rates.ARMOR_AGI or 0) * w("ARMOR"))
end
if rates.HEALTH_STA then
derived.STA = round(rates.HEALTH_STA * w("HEALTH"))
end
if rates.SPELLCRIT_INT and rates.MANA_INT then
derived.INT = round(rates.SPELLCRIT_INT * w("SPELLCRIT") + rates.MANA_INT * w("MANA"))
end
return derived
end
local function ourKey(gameKey)
local ours = ItemStats.KEYS[gameKey] or ItemStats.LINE_KEYS[gameKey]
if type(ours) == "table" then
return ours[1]
end
return ours
end
local EQUIP_KEYS = {
AP = true, RAP = true, SP = true, HEAL = true, HIT = true, CRIT = true, HASTE = true,
SPELLHIT = true, SPELLCRIT = true, MP5 = true, HP5 = true, EXPERTISE = true, ARMORPEN = true,
DEF = true, DODGE = true, PARRY = true, BLOCK = true, BLOCKVALUE = true, SKILL = true,
}
local HEALING, DAMAGE = "ITEM_MOD_SPELL_HEALING_DONE_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT"
local function healingAndDamage(effect, raw)
if type(raw) ~= "table" then
return nil
end
local healing, damage = raw[HEALING], raw[DAMAGE]
if not (ns.IsNumber(healing) and ns.IsNumber(damage) and healing > 0 and damage > 0) then
return nil
end
local first, second, third = match(effect, "(%d+)%D+(%d*)%D*(%d*)")
first, second = tonumber(first), tonumber(second)
if third ~= "" then
return nil
end
if not second then
if healing == damage and first == healing then
return "power", healing
end
elseif healing ~= damage then
if first == healing and second == damage then
return "pair", true
elseif first == damage and second == healing then
return "pair", false
end
end
return nil
end
local STAT_LINES = {
{ "ATTACK_POWER", "AP", "ITEM_MOD_ATTACK_POWER_SHORT" },
{ "RANGED_ATTACK_POWER", "RAP", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT" },
{ "ARMOR_PENETRATION", "ARMORPEN", "ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT" },
{ "HIT_PERCENT", "HIT", "ITEM_MOD_HIT_RATING_SHORT" },
{ "CRIT_PERCENT", "CRIT", "ITEM_MOD_CRIT_RATING_SHORT" },
{ "HASTE_PCT", "HASTE", "ITEM_MOD_HASTE_RATING_SHORT" },
{ "EXPERTISE_PCT", "EXPERTISE", "ITEM_MOD_EXPERTISE_RATING_SHORT" },
{ "DEFENSE", "DEF", "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT" },
{ "DODGE_PCT", "DODGE", "ITEM_MOD_DODGE_RATING_SHORT" },
{ "PARRY_PCT", "PARRY", "ITEM_MOD_PARRY_RATING_SHORT" },
{ "BLOCK_CHANCE", "BLOCK", "ITEM_MOD_BLOCK_RATING_SHORT" },
{ "BLOCK_VALUE", "BLOCKVALUE", "ITEM_MOD_BLOCK_VALUE_SHORT" },
{ "HEALTH_REGEN", "HP5", "ITEM_MOD_HEALTH_REGEN_SHORT" },
{ "MANA_REGEN", "MP5", "ITEM_MOD_POWER_REGEN0_SHORT" },
{ "SPELL_POWER", "SP", "ITEM_MOD_SPELL_POWER_SHORT" },
{ "SPELL_DAMAGE", "SP", DAMAGE },
{ "SPELL_HEALING", "HEAL", HEALING },
{ "SPELL_HEALING_INCREASE_DAMAGE", "HEAL", HEALING, DAMAGE },
{ "SPELL_PENETRATION", "SP", "ITEM_MOD_SPELL_PENETRATION_SHORT" },
}
for _, school in ipairs({ "FIRE", "FROST", "SHADOW", "ARCANE", "NATURE", "HOLY" }) do
STAT_LINES[#STAT_LINES + 1] = { school .. "_DAMAGE", "SP", "ITEM_MOD_" .. school .. "_DAMAGE_DONE_SHORT" }
STAT_LINES[#STAT_LINES + 1] = { school .. "_PENETRATION", "SP", "ITEM_MOD_" .. school .. "_PENETRATION_SHORT" }
end
for _, kind in ipairs({ "BEAST", "DEMON", "DRAGONKIN", "ELEMENTAL", "GIANT", "HUMANOID", "MECHANICAL",
"UNDEAD" }) do
STAT_LINES[#STAT_LINES + 1] = { "AP_VS_" .. kind, "AP", "ITEM_MOD_ATTACK_POWER_VS_" .. kind .. "_SHORT" }
STAT_LINES[#STAT_LINES + 1] = { "SD_VS_" .. kind, "SP", "ITEM_MOD_SPELL_DAMAGE_VS_" .. kind .. "_SHORT" }
end
local SKILL_NAMES = { DUAL_WIELD = "DUAL_WIELDING", THROWN = "THROWN_WEAPONS",
TWOHANDED_AXES = "TWO-HANDED_AXES", TWOHANDED_MACES = "TWO-HANDED_MACES",
TWOHANDED_SWORDS = "TWO-HANDED_SWORDS" }
for gameKey, key in pairs(ItemStats.LINE_KEYS) do
if key == "SKILL" then
local skill = match(gameKey, "^ITEM_MOD_(.+)_SHORT$")
STAT_LINES[#STAT_LINES + 1] = { "SKILL_" .. (SKILL_NAMES[skill] or skill), "SKILL", gameKey }
end
end
local statPatterns
local function statPattern(text)
local equip = _G.ITEM_SPELL_TRIGGER_ONEQUIP
if type(equip) == "string" and equip ~= "" and text:sub(1, #equip) == equip then
text = text:sub(#equip + 1):gsub("^%s+", "")
end
text = text:gsub("%%%d*%$?%.?%d*[df]", "\1"):gsub("%%%%", "\2")
text = text:gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]", "%%%0")
return "^" .. text:gsub("\1", "([%%d%%.]+)"):gsub("\2", "%%%%") .. "$"
end
local function buildStatPatterns()
statPatterns = {}
for _, entry in ipairs(STAT_LINES) do
local text = _G["TOOLTIP_ITEM_STAT_" .. entry[1] .. "_INCREASE"]
if type(text) == "string" and text ~= "" then
local first, second = text:find("%1$", 1, true), text:find("%2$", 1, true)
statPatterns[#statPatterns + 1] = {
pattern = statPattern(text), entry = entry,
percent = text:find("%%", 1, true) ~= nil,
swapped = first ~= nil and second ~= nil and second < first,
}
end
end
sort(statPatterns, function(a, b)
return #a.pattern > #b.pattern
end)
end
local function statLine(effect)
if not statPatterns then
buildStatPatterns()
end
for _, known in ipairs(statPatterns) do
local first, second = match(effect, known.pattern)
if first then
if known.swapped then
first, second = second, first
end
return known.entry, first, second, known.percent
end
end
return nil
end
local function written(number)
return (number:gsub("%.0*$", ""))
end
local linePatterns, lineNames
local function buildLinePatterns()
linePatterns, lineNames = {}, {}
local gameKeys = {}
for _, keys in ipairs({ ItemStats.KEYS, ItemStats.LINE_KEYS }) do
for gameKey in pairs(keys) do
gameKeys[#gameKeys + 1] = gameKey
end
end
for _, gameKey in ipairs(gameKeys) do
local key = ourKey(gameKey)
local long = _G[(gameKey:gsub("_SHORT$", ""))]
if key ~= "DPS" and gameKey:find("_SHORT$") and type(long) == "string" then
local pattern = ns.Text.FormatPattern((long:gsub("%%c", "\2")))
pattern = "^" .. pattern:gsub("\2", "[%%+%%-]") .. "$"
if pcall(match, "", pattern) then
linePatterns[#linePatterns + 1] = { pattern, key }
end
end
local short = _G[gameKey]
if key ~= "DPS" and type(short) == "string" and short ~= "" then
lineNames[short] = key
end
end
sort(linePatterns, function(a, b)
return #a[1] > #b[1]
end)
end
local function equipKeyByNumber(text, raw)
if type(raw) ~= "table" then
return nil
end
local numbers = {}
for number in gmatch(text, "%d+%.?%d*") do
numbers[#numbers + 1] = tonumber(number)
end
if #numbers == 0 then
return nil
end
local rates = ItemStats.RatingRates()
local found
for gameKey, value in pairs(raw) do
local key = ns.IsReadable(gameKey) and ns.IsNumber(value) and ourKey(gameKey)
if key and EQUIP_KEYS[key] then
local percent = rates[key] and value * rates[key]
for _, number in ipairs(numbers) do
if number == value or (percent and abs(number - percent) < 0.05) then
if found and found ~= key then
return nil
end
found = key
end
end
end
end
return found
end
function ItemStats.LineStat(text, raw)
if type(text) ~= "string" or text == "" then
return nil
end
if not linePatterns then
buildLinePatterns()
end
local equip = _G.ITEM_SPELL_TRIGGER_ONEQUIP
local effect
if type(equip) == "string" and equip ~= "" and text:sub(1, #equip) == equip then
effect = text:sub(#equip + 1):gsub("^%s+", "")
end
local body = effect or text
if effect then
local known = statLine(effect)
if known then
return known[2], effect
end
end
for _, entry in ipairs(linePatterns) do
if match(body, entry[1]) then
return entry[2], effect
end
end
if effect then
local key = equipKeyByNumber(effect, raw)
if not key then
local kind = healingAndDamage(effect, raw)
key = kind == "power" and "SP" or kind == "pair" and "HEAL" or nil
end
return key, key and effect or nil
end
local name = match(text, "^[%+%-]%d+%s+(.+)$")
return name and lineNames[name] or nil
end
local LINE_GROUPS = {
AP = "combat", RAP = "combat", HIT = "combat", CRIT = "combat", HASTE = "combat", EXPERTISE = "combat",
ARMORPEN = "combat", DEF = "combat", DODGE = "combat", PARRY = "combat", BLOCK = "combat",
BLOCKVALUE = "combat",
SP = "spell", HEAL = "spell", SPELLHIT = "spell", SPELLCRIT = "spell",
MP5 = "regen", HP5 = "regen",
SKILL = "skill",
}
function ItemStats.LineGroup(key)
return LINE_GROUPS[key]
end
function ItemStats.ShortEffect(key, effect, raw)
if type(effect) ~= "string" then
return nil
end
local known, first, second, percent = statLine(effect)
if known then
local name, other = _G[known[3]], known[4] and _G[known[4]]
if type(name) ~= "string" or name == "" or (known[4] and type(other) ~= "string") then
return nil
end
local short = format(percent and L.ITEMSTATS_SHORT_PERCENT or L.ITEMSTATS_SHORT, written(first), name)
if known[4] then
return second and format(L.ITEMSTATS_SHORT_AND, short, format(L.ITEMSTATS_SHORT, written(second), other))
or nil
end
return short
end
if type(raw) ~= "table" then
return nil
end
local kind, value = healingAndDamage(effect, raw)
if kind then
local power, healing, damage = _G.ITEM_MOD_SPELL_POWER_SHORT, _G[HEALING], _G[DAMAGE]
if kind == "power" then
return type(power) == "string" and format(L.ITEMSTATS_SHORT, value, power) or nil
end
if type(healing) ~= "string" or type(damage) ~= "string" then
return nil
end
healing = format(L.ITEMSTATS_SHORT, raw[HEALING], healing)
damage = format(L.ITEMSTATS_SHORT, raw[DAMAGE], damage)
return format(L.ITEMSTATS_SHORT_AND, value and healing or damage, value and damage or healing)
end
if (key == "HEAL" or key == "SP") and ns.IsNumber(raw[HEALING]) and ns.IsNumber(raw[DAMAGE]) then
return nil
end
local rate = ItemStats.RatingRates()[key]
local short
for gameKey, value in pairs(raw) do
if ns.IsReadable(gameKey) and ns.IsNumber(value) and ourKey(gameKey) == key then
local name = _G[gameKey]
local percent = rate and value * rate
for number in gmatch(effect, "%d+%.?%d*") do
local amount = tonumber(number)
local asPercent = percent and amount ~= value and abs(amount - percent) < 0.05
if amount == value or asPercent then
if type(name) ~= "string" or name == "" then
return nil
end
local written = number:gsub("%.$", "")
local this = format(asPercent and L.ITEMSTATS_SHORT_PERCENT or L.ITEMSTATS_SHORT,
written, name)
if short and short ~= this then
return nil
end
short = this
end
end
end
end
return short
end
