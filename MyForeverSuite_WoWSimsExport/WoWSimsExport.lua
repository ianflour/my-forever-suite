local _, ns = ...
local format, tostring, tonumber, type, pairs, ipairs, sort, concat = string.format, tostring, tonumber, type, pairs,
ipairs, table.sort, table.concat
local L = ns.L
-- WoWSims Export: this character's race, class, level, talents, professions and equipped gear as the JSON the
-- WoWSims Forever sim (wowsims.com/forever) imports under Import > Addon. Same format as the WoWSims Exporter addon
-- (github.com/wowsims/exporter, MIT): its Forever flavor, character, item and talent export are rebuilt here.
local module = ns.NewModule("WoWSimsExport", L.WOWSIMSEXPORT_DESC, { enabled = false, layout = {} })
module.title = L.WOWSIMSEXPORT_TITLE
module.category = "character"
module.added = "1.37.0"
module.internal = {}
local internal = module.internal

internal.SIM = "https://www.wowsims.com/forever/"
-- The exporter version the sim expects in "version"; the sim only reads the fields below.
internal.VERSION = "3.2.22"
-- Equipment slots in the sim's order (no ammo).
internal.SLOTS = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
internal.PROFESSIONS = {
[164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [182] = "Herbalism", [186] = "Mining",
[197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [393] = "Skinning", [755] = "Jewelcrafting",
[773] = "Inscription",
}
-- Pages the sim has (ui/specs/<class>/<spec>/spec.ts in wowsims/forever).
internal.PAGES = {
["druid/balance"] = true, ["druid/feralbear"] = true, ["druid/feralcat"] = true, ["druid/restoration"] = true,
["hunter/dps"] = true, ["mage/dps"] = true, ["paladin/holy"] = true, ["paladin/protection"] = true,
["paladin/retribution"] = true, ["priest/dps"] = true, ["priest/healer"] = true, ["rogue/dps"] = true,
["shaman/elemental"] = true, ["shaman/enhancement"] = true, ["shaman/restoration"] = true, ["warlock/dps"] = true,
["warrior/dps"] = true, ["warrior/protection"] = true,
}
-- Spec names per class by the tree with the most points (1, 2, 3).
local SPECS = {
SHAMAN = { "elemental", "enhancement", "restoration" }, HUNTER = { "beast_mastery", "marksman", "survival" },
DRUID = { "balance", "feral", "restoration" }, WARLOCK = { "affliction", "demonology", "destruction" },
ROGUE = { "assassination", "combat", "subtlety" }, MAGE = { "arcane", "fire", "frost" },
WARRIOR = { "arms", "fury", "protection" }, PALADIN = { "holy", "protection", "retribution" },
PRIEST = { "holy_disc", "holy_disc", "shadow" },
}
local ROLES = { protection = "tank", feral_bear = "tank", restoration = "healer", holy = "healer", holy_disc = "healer" }
local PAGE_SPEC = { feral = "feralcat", feral_bear = "feralbear" }
local THICK_HIDE, SHREDDING_ATTACKS = 134403, 134406

-- JSON with sorted keys; a table whose keys are 1..n numbers is an array, gaps written as null.
local function encode(v, out)
local kind = type(v)
if v == nil then
out[#out + 1] = "null"
elseif kind == "boolean" or kind == "number" then
out[#out + 1] = tostring(v)
elseif kind == "string" then
out[#out + 1] = '"' .. v:gsub('[%c\\"]', function(c)
local named = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
return named[c] or format("\\u%04x", c:byte())
end) .. '"'
else
local max, keys, array = 0, {}, true
for k in pairs(v) do
if k ~= "isArray" then
keys[#keys + 1] = k
if type(k) == "number" and k > 0 and k % 1 == 0 then
max = k > max and k or max
else
array = false
end
end
end
if array and (max > 0 or v.isArray) then
out[#out + 1] = "["
for i = 1, max do
if i > 1 then
out[#out + 1] = ","
end
encode(v[i], out)
end
out[#out + 1] = "]"
else
sort(keys, function(a, b) return tostring(a) < tostring(b) end)
out[#out + 1] = "{"
for i, k in ipairs(keys) do
if i > 1 then
out[#out + 1] = ","
end
encode(tostring(k), out)
out[#out + 1] = ":"
encode(v[k], out)
end
out[#out + 1] = "}"
end
end
return out
end
function internal.JSON(v)
return concat(encode(v, {}))
end

-- definitionID -> rank, from the suite's talent reader.
function internal.Ranks()
local ranks = {}
for _, t in ipairs(ns.Talents.Entries()) do
if t.rank > 0 then
ranks[t.definitionID] = t.rank
end
end
return ranks
end
-- The sim's talent string ("0500032-05-3") and the points per tree.
function internal.TalentString(class, ranks)
local trees = internal.TREES[class]
local parts, points = {}, { 0, 0, 0 }
if not trees then
return "", points
end
for t, ids in ipairs(trees) do
local digits = {}
for i, id in ipairs(ids) do
local r = ranks[id] or 0
digits[i] = tostring(r)
points[t] = points[t] + r
end
parts[t] = (concat(digits):gsub("0+$", ""))
end
return (concat(parts, "-"):gsub("%-+$", "")), points
end
function internal.Spec(class, points, ranks)
local best = 1
for i = 2, 3 do
if points[i] > points[best] then
best = i
end
end
local spec = SPECS[class] and SPECS[class][best] or ""
if class == "DRUID" and best == 2 and (ranks[THICK_HIDE] or 0) > 0 and (ranks[SHREDDING_ATTACKS] or 0) == 0 then
spec = "feral_bear"
end
return spec
end
function internal.Page(class, spec)
if spec == "" then
return ""
end
class = class:lower()
local candidates = { class .. "/" .. (PAGE_SPEC[spec] or spec) }
local role = ROLES[spec] or "dps"
if role == "tank" then
candidates[#candidates + 1] = class .. "/protection"
elseif role == "healer" then
candidates[#candidates + 1] = class .. "/healer"
end
candidates[#candidates + 1] = class .. "/dps"
for _, page in ipairs(candidates) do
if internal.PAGES[page] then
return page
end
end
return ""
end
-- The sim's race name for the game's race file name.
function internal.Race(file, shown, faction)
local names = ((file or "") .. " " .. (shown or "")):lower()
if names:find("skyborne") then
local compact = names:gsub("[%s_%-]", "")
if compact:find("highorder") then
return "HighOrderSkyborne"
elseif compact:find("windshaper") then
return "WindshaperSkyborne"
end
return faction == "Horde" and "WindshaperSkyborne" or "HighOrderSkyborne"
end
return (tostring(file or ""):gsub("Scourge", "Undead"))
end
-- One equipped item: { id, enchant, random_suffix } from its link.
function internal.Item(link)
local itemString = ns.IsText(link) and link:match("item:[%-%d:]*")
if not itemString then
return nil
end
local f = {}
for part in (itemString .. ":"):gmatch("([^:]*):") do
f[#f + 1] = part
end
local item = { id = tonumber(f[2]) }
local enchant, suffix = tonumber(f[3]), tonumber(f[8])
if enchant and enchant ~= 0 then
item.enchant = enchant
end
if suffix and suffix ~= 0 then
item.random_suffix = suffix
end
return item.id and item or nil
end
function internal.Professions()
local list = {}
if not (_G.GetProfessions and _G.GetProfessionInfo) then
return list
end
local p1, p2 = _G.GetProfessions()
for _, index in ipairs({ p1, p2 }) do
if ns.IsNumber(index) then
local _, _, level, _, _, _, line = _G.GetProfessionInfo(index)
local name = ns.IsNumber(line) and internal.PROFESSIONS[line]
if name then
list[#list + 1] = { name = name, level = ns.IsNumber(level) and level or 0 }
end
end
end
list.isArray = true
return list
end

-- The character table the sim imports, and the sim page for its spec.
function internal.Character()
local unit = "player"
local guid = _G.UnitGUID(unit)
local _, class, _, raceFile, _, _, guidRealm = _G.GetPlayerInfoByGUID(guid)
local name, realm = _G.UnitFullName(unit)
-- Forever: UnitFullName gives first name and surname, not the realm.
name = ns.IsText(realm) and realm ~= "" and (name .. " " .. realm) or name
realm = ns.IsText(guidRealm) and guidRealm ~= "" and guidRealm or _G.GetRealmName()
local ranks = internal.Ranks()
local talents, points = internal.TalentString(class, ranks)
local spec = internal.Spec(class, points, ranks)
local items = {}
for i, slot in ipairs(internal.SLOTS) do
items[i] = internal.Item(_G.GetInventoryItemLink(unit, slot))
end
local c = {
version = internal.VERSION, flavor = "forever", unit = unit, id = guid, name = name, realm = realm,
race = internal.Race(raceFile, _G.UnitRace(unit), _G.UnitFactionGroup(unit)), class = class:lower(),
level = _G.UnitLevel(unit), talents = talents, spec = spec, professions = internal.Professions(),
gear = { items = items },
}
return c, internal.Page(class, spec), next(ranks) ~= nil
end

local window
local function show()
if not module.enabled then
return
end
local character, page, hasTalents = internal.Character()
window = window or ns.Frames.CopyWindow("MyForeverSuiteWoWSimsExport", L.WOWSIMSEXPORT_WINDOW, {
layout = function() return module.db.layout end,
})
local url = internal.SIM .. page
local notes = { format(L.WOWSIMSEXPORT_HOWTO, url) }
if page == "" then
notes[#notes + 1] = L.WOWSIMSEXPORT_NO_PAGE
end
if not hasTalents then
notes[#notes + 1] = L.WOWSIMSEXPORT_NO_TALENTS
end
window.hint:SetText(concat(notes, "  "))
window:SetText(internal.JSON(character))
end
internal.Show = show

function module:OnEnable()
ns.Slash.Add("MFSWOWSIMS", "/wowsims", show, L.WOWSIMSEXPORT_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSWOWSIMS", "/wowsims")
if window then
window:Hide()
end
end
module.actions = {
{ name = L.WOWSIMSEXPORT_OPEN, button = L.WOWSIMSEXPORT_OPEN_BUTTON, description = L.WOWSIMSEXPORT_OPEN_DESC, fn = show },
ns.Slash.MacroAction(L.WOWSIMSEXPORT_MACRO_WHAT, "WoWSims - MFS", "INV_Misc_Note_01", "/wowsims"),
}
