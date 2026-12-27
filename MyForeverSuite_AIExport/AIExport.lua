local _, ns = ...
local format, tostring, ipairs, pairs, sort, concat, floor = string.format, tostring, ipairs, pairs, table.sort,
table.concat, math.floor
local L = ns.L
-- AI Export: this character as Markdown for ChatGPT, Claude or another assistant: who it is, its stats, every
-- equipped item with item level, stats and enchant, the talents by tree, and its professions. The text says it's
-- WoW: Forever, so the assistant doesn't answer for retail or Classic rules. English on purpose: assistants
-- read it best, and item stats come from the game's own tooltips.
local module = ns.NewModule("AIExport", L.AIEXPORT_DESC, { enabled = false, layout = {}, bags = false, ids = true })
module.title = L.AIEXPORT_TITLE
module.category = "character"
module.added = "1.37.0"
module.options = {
{ key = "ids", name = L.AIEXPORT_IDS, description = L.AIEXPORT_IDS_DESC },
{ key = "bags", name = L.AIEXPORT_BAGS, description = L.AIEXPORT_BAGS_DESC },
}
module.internal = {}
local internal = module.internal

internal.SLOTS = {
{ 1, "Head" }, { 2, "Neck" }, { 3, "Shoulder" }, { 15, "Back" }, { 5, "Chest" }, { 4, "Shirt" }, { 19, "Tabard" },
{ 9, "Wrist" }, { 10, "Hands" }, { 6, "Waist" }, { 7, "Legs" }, { 8, "Feet" }, { 11, "Finger 1" },
{ 12, "Finger 2" }, { 13, "Trinket 1" }, { 14, "Trinket 2" }, { 16, "Main Hand" }, { 17, "Off Hand" },
{ 18, "Ranged" },
}
local SCHOOLS = { "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane" }

local function safe(fn, ...)
if not fn then
return nil
end
local ok, a, b, c, d = pcall(fn, ...)
if ok then
return a, b, c, d
end
end
local function num(v)
return ns.IsNumber(v) and v or nil
end
local function pct(v)
v = num(v)
return v and format("%.2f%%", v) or nil
end

-- The tooltip lines of an equipped item (stats, enchant, set bonus), without the name line, sell price and
-- durability; or nil when the game gives none.
function internal.TooltipLines(slot)
local info = _G.C_TooltipInfo and safe(_G.C_TooltipInfo.GetInventoryItem, "player", slot)
if type(info) ~= "table" or type(info.lines) ~= "table" then
return nil
end
local out = {}
for i, line in ipairs(info.lines) do
local text = line.leftText
if i > 1 and ns.IsText(text) and text ~= "" and not text:find("^Durability") and not text:find("^Sell Price")
and not text:find("|T") then
local right = ns.IsText(line.rightText) and line.rightText ~= "" and ("  " .. line.rightText) or ""
out[#out + 1] = (text .. right):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
end
end
return out
end

function internal.ItemLine(slot, label, withIds)
local link = _G.GetInventoryItemLink("player", slot)
if not ns.IsText(link) then
return format("- **%s:** empty", label)
end
local name, _, quality, level = _G.C_Item.GetItemInfo(link)
local id = tonumber(link:match("item:(%d+)"))
local enchant = tonumber(link:match("item:%d+:(%d*)") or "")
local ilvl = ns.Equipment and ns.Equipment.ItemLevel and safe(ns.Equipment.ItemLevel, link) or level
local parts = { format("- **%s:** %s", label, ns.IsText(name) and name or link:match("%[(.-)%]") or "?") }
local meta = {}
if num(ilvl) then
meta[#meta + 1] = "ilvl " .. ilvl
end
if num(quality) then
local q = { [0] = "poor", "common", "uncommon", "rare", "epic", "legendary", "artifact", "heirloom" }
meta[#meta + 1] = q[quality] or tostring(quality)
end
if withIds and id then
meta[#meta + 1] = "item " .. id .. (enchant and enchant > 0 and (", enchant " .. enchant) or "")
end
if #meta > 0 then
parts[#parts + 1] = " (" .. concat(meta, ", ") .. ")"
end
local lines = internal.TooltipLines(slot)
if lines and #lines > 0 then
parts[#parts + 1] = ": " .. concat(lines, "; ")
end
return concat(parts)
end

function internal.Stats()
local out = {}
local function add(label, value)
if value ~= nil then
out[#out + 1] = format("- %s: %s", label, tostring(value))
end
end
local names = { "Strength", "Agility", "Stamina", "Intellect", "Spirit" }
for i, n in ipairs(names) do
local _, effective = safe(_G.UnitStat, "player", i)
add(n, num(effective))
end
add("Health", num(safe(_G.UnitHealthMax, "player")))
add("Mana", num(safe(_G.UnitPowerMax, "player", 0)))
local _, armor = safe(_G.UnitArmor, "player")
add("Armor", num(armor))
local base, pos, neg = safe(_G.UnitAttackPower, "player")
add("Melee attack power", num(base) and base + (num(pos) or 0) + (num(neg) or 0))
base, pos, neg = safe(_G.UnitRangedAttackPower, "player")
add("Ranged attack power", num(base) and base + (num(pos) or 0) + (num(neg) or 0))
add("Melee crit", pct(safe(_G.GetCritChance)))
add("Ranged crit", pct(safe(_G.GetRangedCritChance)))
add("Spell crit", pct(safe(_G.GetSpellCritChance)))
add("Melee hit bonus", pct(safe(_G.GetHitModifier)))
add("Spell hit bonus", pct(safe(_G.GetSpellHitModifier)))
local best = 0
for i = 2, 7 do
best = math.max(best, num(safe(_G.GetSpellBonusDamage, i)) or 0)
end
add("Spell damage (highest school)", best > 0 and best or nil)
add("Healing power", num(safe(_G.GetSpellBonusHealing)))
add("Dodge", pct(safe(_G.GetDodgeChance)))
add("Parry", pct(safe(_G.GetParryChance)))
add("Block", pct(safe(_G.GetBlockChance)))
local mh, oh = safe(_G.UnitAttackSpeed, "player")
add("Weapon speed", num(mh) and (format("%.2f", mh) .. (num(oh) and format(" / %.2f", oh) or "")))
local regen, casting = safe(_G.GetManaRegen)
add("Mana regen per 5 s (not casting / casting)", num(regen) and format("%d / %d", floor(regen * 5 + 0.5),
floor((num(casting) or 0) * 5 + 0.5)))
local resist = {}
for i, school in ipairs(SCHOOLS) do
if i > 1 then
local _, _, effective = safe(_G.UnitResistance, "player", i)
if num(effective) and effective > 0 then
resist[#resist + 1] = school .. " " .. effective
end
end
end
add("Resistances", #resist > 0 and concat(resist, ", ") or nil)
return out
end

-- Talents grouped by tree: "### Tree (points)" then "Name rank/max" for every talent with points.
function internal.Talents()
local out = {}
local tabs = ns.Talents.Tabs() or {}
local entries = ns.Talents.Entries()
local byGroup = {}
for _, t in ipairs(entries) do
if t.rank > 0 then
local key = t.groupID or 0
byGroup[key] = byGroup[key] or {}
local list = byGroup[key]
list[#list + 1] = format("%s %d/%d", t.name, t.rank, t.max)
end
end
local shown = {}
for _, tab in ipairs(tabs) do
local list = byGroup[tab.groupID]
out[#out + 1] = format("- **%s (%d points):** %s", tab.name, tab.spent, list and concat(list, ", ") or "none")
shown[tab.groupID] = true
end
for group, list in pairs(byGroup) do
if not shown[group] then
out[#out + 1] = "- **Other:** " .. concat(list, ", ")
end
end
local unspent = ns.Talents.Unspent()
if unspent and unspent > 0 then
out[#out + 1] = format("- Unspent talent points: %d", unspent)
end
return out, tabs
end

function internal.Professions()
local out = {}
if not (_G.GetProfessions and _G.GetProfessionInfo) then
return out
end
local list = { safe(_G.GetProfessions) }
for i = 1, 6 do
local index = list[i]
if num(index) then
local name, _, level, max = safe(_G.GetProfessionInfo, index)
if ns.IsText(name) then
out[#out + 1] = format("- %s %d/%d", name, num(level) or 0, num(max) or 0)
end
end
end
return out
end

function internal.BagGear()
local out = {}
local C = _G.C_Container
if not C then
return out
end
for bag = 0, 4 do
for slot = 1, num(safe(C.GetContainerNumSlots, bag)) or 0 do
local link = safe(C.GetContainerItemLink, bag, slot)
if ns.IsText(link) then
local name, _, _, level, _, _, _, _, equipLoc = _G.C_Item.GetItemInfo(link)
if ns.IsText(equipLoc) and equipLoc ~= "" and equipLoc ~= "INVTYPE_BAG" and ns.IsText(name) then
out[#out + 1] = format("- %s (ilvl %s, %s)", name, tostring(level or "?"), (_G[equipLoc] or equipLoc))
end
end
end
end
return out
end

function internal.Text(question)
local db = module.db
local name = _G.UnitName("player")
local level = _G.UnitLevel("player")
local race = _G.UnitRace("player")
local className = _G.UnitClass("player")
local faction = _G.UnitFactionGroup("player")
local talents, tabs = internal.Talents()
local best = ns.Talents.Dominant(nil, tabs)
local lines = {
"# My World of Warcraft character",
"",
"Game: **WoW: Forever** (Blizzard's 2026 relaunch of classic World of Warcraft: level cap 60, classic talent "
.. "trees with Forever's own changes, new Forever items, races and hotfixes). Please answer for WoW: Forever, "
.. "not retail or Season of Discovery, and say when you're unsure whether something applies to Forever.",
"",
format("- **Character:** %s, level %s %s %s (%s)", tostring(name), tostring(level), tostring(race),
tostring(className), tostring(faction)),
best and format("- **Spec:** %s (%s)", best.name, ns.Talents.Points(tabs)) or nil,
format("- **Average item level:** %s", tostring(num(select(2, safe(_G.GetAverageItemLevel))) and
floor(select(2, safe(_G.GetAverageItemLevel)) + 0.5) or "?")),
"",
"## " .. L.AIEXPORT_STATS,
}
local filtered = {}
for _, l in ipairs(lines) do
if l then
filtered[#filtered + 1] = l
end
end
lines = filtered
for _, l in ipairs(internal.Stats()) do
lines[#lines + 1] = l
end
lines[#lines + 1] = ""
lines[#lines + 1] = "## Equipped items"
for _, s in ipairs(internal.SLOTS) do
lines[#lines + 1] = internal.ItemLine(s[1], s[2], db.ids)
end
lines[#lines + 1] = ""
lines[#lines + 1] = "## Talents"
for _, l in ipairs(talents) do
lines[#lines + 1] = l
end
local profs = internal.Professions()
if #profs > 0 then
lines[#lines + 1] = ""
lines[#lines + 1] = "## Professions"
for _, l in ipairs(profs) do
lines[#lines + 1] = l
end
end
if db.bags then
local bags = internal.BagGear()
if #bags > 0 then
lines[#lines + 1] = ""
lines[#lines + 1] = "## Gear in my bags"
for _, l in ipairs(bags) do
lines[#lines + 1] = l
end
end
end
lines[#lines + 1] = ""
lines[#lines + 1] = "## My question"
lines[#lines + 1] = ns.IsText(question) and question ~= "" and question or ""
return concat(lines, "\n")
end

local window
local function show(question)
if not module.enabled then
return
end
window = window or ns.Frames.CopyWindow("MyForeverSuiteAIExport", L.AIEXPORT_WINDOW, {
layout = function() return module.db.layout end,
})
window.hint:SetText(L.AIEXPORT_HINT)
window:SetText(internal.Text(ns.IsText(question) and question:match("^%s*(.-)%s*$") or ""))
end
internal.Show = show

function module:OnEnable()
ns.Slash.Add("MFSAIEXPORT", "/aiexport", show, L.AIEXPORT_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSAIEXPORT", "/aiexport")
if window then
window:Hide()
end
end
module.actions = {
{ name = L.AIEXPORT_OPEN, button = L.AIEXPORT_OPEN_BUTTON, description = L.AIEXPORT_OPEN_DESC, fn = function() show("") end },
ns.Slash.MacroAction(L.AIEXPORT_MACRO_WHAT, "AI Export - MFS", "INV_Misc_Book_09", "/aiexport"),
}
