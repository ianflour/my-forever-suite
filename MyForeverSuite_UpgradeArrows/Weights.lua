local _, ns = ...
local pairs, next, type, format, tonumber, concat = pairs, next, type, string.format, tonumber, table.concat
local L = ns.L
local ItemStats = ns.ItemStats
local module = ns.modules.UpgradeArrows
local internal = module.internal
local TEMPLATES = {
strength = { STR = 1, AGI = 0.6, AP = 0.5, HIT = 10, CRIT = 10, HASTE = 7, EXPERTISE = 8, STA = 0.3,
HEALTH = 0.03, ARMOR = 0.01, DPS = 7, DPS_OFF = 3.5 },
agility = { AGI = 1, STR = 0.5, AP = 0.5, HIT = 10, CRIT = 10, HASTE = 7, EXPERTISE = 8, STA = 0.3,
HEALTH = 0.03, ARMOR = 0.01, DPS = 7, DPS_OFF = 3.5 },
ranged = { AGI = 1, RAP = 0.5, AP = 0.1, HIT = 12, CRIT = 12, HASTE = 7, INT = 0.3, MANA = 0.02, MP5 = 0.3,
STA = 0.3, HEALTH = 0.03, ARMOR = 0.01, DPS_RANGED = 7.5, DPS = 0.2 },
caster = { SP = 1, SPELLHIT = 10, SPELLCRIT = 7, HASTE = 6, INT = 0.35, MANA = 0.02, STA = 0.3,
HEALTH = 0.03, MP5 = 0.6, SPI = 0.15, DPS_RANGED = 1.2 },
healer = { HEAL = 1, SP = 0.1, MP5 = 1.5, INT = 0.6, MANA = 0.04, SPI = 0.5, SPELLCRIT = 3, HASTE = 3,
STA = 0.2, HEALTH = 0.02, DPS_RANGED = 0.5 },
tank = { STA = 1, HEALTH = 0.1, DEF = 1.5, DODGE = 8, PARRY = 7, BLOCK = 3, BLOCKVALUE = 0.3, ARMOR = 0.04,
STR = 0.5, AGI = 0.7, AP = 0.25, HIT = 6, CRIT = 3, EXPERTISE = 4, DPS = 2 },
bear = { STA = 1, HEALTH = 0.1, AGI = 0.8, ARMOR = 0.1, STR = 0.4, AP = 0.2, DEF = 1, DODGE = 8, HIT = 5,
CRIT = 3 },
fallback = { STR = 1, AGI = 1, STA = 0.5, HEALTH = 0.05, INT = 1, MANA = 0.03, SPI = 0.5, AP = 0.3, SP = 0.8,
HEAL = 0.6, HIT = 5, CRIT = 5, SPELLHIT = 5, SPELLCRIT = 5, DPS = 2 },
}
local DERIVED = { STR = true, AGI = true, STA = true, INT = true }
internal.DERIVED = DERIVED
local playerClass = internal.PlayerClass
local function derive(class, defaults, cat)
if class ~= playerClass() then
return nil
end
local rates = ItemStats.PlayerRates()
if cat and (rates.AP_AGI or 0) < 1 then
rates.AP_AGI = 1
end
for stat, value in pairs(ItemStats.DeriveAttributes(defaults, rates)) do
defaults[stat] = value
end
return rates
end
local function rateText(value)
return ns.Text.Decimal(value, 3)
end
function internal.DerivedText(stat, profile)
local rates = profile.rates
if not (DERIVED[stat] and rates) then
return nil
end
local parts = {}
local function add(key, template)
local rate = rates[key]
if rate and rate ~= 0 then
parts[#parts + 1] = format(template, rateText(rate))
end
end
if stat == "STR" then
add("AP_STR", L.UPGRADEARROWS_DERIVED_AP)
if profile.defaults.BLOCKVALUE then
add("BLOCKVALUE_STR", L.UPGRADEARROWS_DERIVED_BLOCKVALUE)
end
elseif stat == "AGI" then
add("AP_AGI", L.UPGRADEARROWS_DERIVED_AP)
add("RAP_AGI", L.UPGRADEARROWS_DERIVED_RAP)
add("CRIT_AGI", L.UPGRADEARROWS_DERIVED_CRIT)
add("DODGE_AGI", L.UPGRADEARROWS_DERIVED_DODGE)
add("ARMOR_AGI", L.UPGRADEARROWS_DERIVED_ARMOR)
elseif stat == "STA" then
add("HEALTH_STA", L.UPGRADEARROWS_DERIVED_HEALTH)
elseif stat == "INT" then
add("SPELLCRIT_INT", L.UPGRADEARROWS_DERIVED_SPELLCRIT)
add("MANA_INT", L.UPGRADEARROWS_DERIVED_MANA)
end
if #parts == 0 then
return nil
end
return format(L.UPGRADEARROWS_DERIVED, L["UPGRADEARROWS_STAT_" .. stat], concat(parts, ", "))
end
local CLASS_TABS = {
WARRIOR = { "strength", "strength", "tank" },
PALADIN = { "healer", "tank", "strength" },
HUNTER = { "ranged", "ranged", "ranged" },
ROGUE = { "agility", "agility", "agility" },
PRIEST = { "healer", "healer", "caster" },
SHAMAN = { "caster", "strength", "healer" },
MAGE = { "caster", "caster", "caster" },
WARLOCK = { "caster", "caster", "caster" },
DRUID = { "caster", "agility", "healer" },
}
function internal.TabName(class, index)
local key = format("UPGRADEARROWS_TAB_%s_%d", class, index)
local name = L[key]
if name ~= key then
return name
end
return format(L.UPGRADEARROWS_PROFILE_TREE, index)
end
local NUDGES = {
WARRIOR = {
[1] = { CRIT = 11, DPS = 8, DPS_OFF = 0 },
[2] = { HIT = 11, DPS_OFF = 4.5 },
[3] = {},
},
PALADIN = {
[1] = { SPELLCRIT = 8, MP5 = 2, SPI = 0.15, INT = 0.8 },
[2] = { SP = 0.5, SPELLHIT = 2, INT = 0.5, MANA = 0.03, MP5 = 1, BLOCK = 3.5, BLOCKVALUE = 0.35, DPS = 1 },
[3] = { CRIT = 11, DPS = 8, DPS_OFF = 0, SP = 0.25, SPELLCRIT = 1, SPELLHIT = 1, INT = 0.25, MANA = 0.015,
MP5 = 0.5 },
},
HUNTER = {
[1] = { STA = 0.35, INT = 0.35, MANA = 0.025 },
[2] = { RAP = 0.55, CRIT = 13, DPS_RANGED = 8 },
[3] = { AGI = 1.1 },
},
ROGUE = {
[1] = { CRIT = 11 },
[2] = { HIT = 11, DPS_OFF = 4.5 },
[3] = { DPS = 7.5, AGI = 1.1 },
},
PRIEST = {
[1] = { SPI = 0.9, INT = 0.7, SP = 0.2 },
[2] = { SPI = 0.9, SPELLCRIT = 4, SP = 0.2 },
[3] = { SPELLHIT = 11, SPI = 0.4 },
},
SHAMAN = {
[1] = { SPELLCRIT = 9 },
[2] = { DPS = 8, DPS_OFF = 0.5, CRIT = 11, SP = 0.15, INT = 0.25, MANA = 0.01 },
[3] = { MP5 = 1.7, SPELLCRIT = 4 },
},
MAGE = {
[1] = { INT = 0.5, MANA = 0.03, SPELLCRIT = 6 },
[2] = { SPELLCRIT = 9 },
[3] = { SPELLCRIT = 8, SPI = 0.3 },
},
WARLOCK = {
[1] = { MP5 = 0.2, SPI = 0.25 },
[2] = { MP5 = 0.2, STA = 0.4, HEALTH = 0.04 },
[3] = { MP5 = 0.2, SPELLCRIT = 9 },
},
DRUID = {
[1] = { SPELLCRIT = 8, SPI = 0.3 },
[2] = { STR = 1, CRIT = 11, DPS = 0, DPS_OFF = 0 },
[3] = { SPI = 0.9 },
},
}
function internal.Profile(class, index, bear)
class = class or "?"
index = tonumber(index) or 1
local template = bear and "bear" or (CLASS_TABS[class] and CLASS_TABS[class][index]) or "fallback"
local key = bear and (class .. ":bear") or format("%s:%d", class, index)
local defaults, weights = {}, {}
for stat, weight in pairs(TEMPLATES[template]) do
defaults[stat] = weight
end
local nudge = not bear and NUDGES[class] and NUDGES[class][index]
for stat, weight in pairs(nudge or {}) do
defaults[stat] = weight
end
local rates = derive(class, defaults, class == "DRUID" and index == 2 and not bear)
for stat, weight in pairs(defaults) do
weights[stat] = weight
end
local saved = module.db and module.db.weights and module.db.weights[key]
for stat, weight in pairs(type(saved) == "table" and saved or {}) do
if type(weight) == "number" then
weights[stat] = weight
end
end
return { key = key, template = template, defaults = defaults, weights = weights,
class = class, index = index, bear = bear or nil, rates = rates }
end
function internal.SetWeight(profile, stat, value)
local all = module.db.weights
local saved = all[profile.key]
local default = profile.defaults[stat] or 0
if value == default then
if saved then
saved[stat] = nil
if next(saved) == nil then
all[profile.key] = nil
end
end
else
if not saved then
saved = {}
all[profile.key] = saved
end
saved[stat] = value
end
profile.weights[stat] = value ~= 0 and value or nil
internal.WeightsChanged()
end
function internal.ResetWeights(profile)
module.db.weights[profile.key] = nil
for stat in pairs(profile.weights) do
profile.weights[stat] = nil
end
for stat, weight in pairs(profile.defaults) do
profile.weights[stat] = weight
end
internal.WeightsChanged()
end
