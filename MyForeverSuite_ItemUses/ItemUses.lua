local _, ns = ...
local _G, ipairs, pairs, sort, format, concat, min = _G, ipairs, pairs, table.sort, string.format, table.concat,
math.min
local IsShiftKeyDown = IsShiftKeyDown
local L = ns.L
-- What an item is for, in its tooltip: the recipes it goes into (by profession, and with Shift,
-- each one), the class spells it's a reagent for, Craftsman's Writs that want it, Waylaid Crates
-- it fills and factions that take it for reputation. Quests are Item Tooltips' (Item Quests).
-- Data: Data.lua, from the client's own tables (see mfs-tools/gen_itemuses.py).
local module = ns.NewModule("ItemUses", L.ITEMUSES_DESC, {
enabled = false,
recipes = true,
onlyMine = false,
spells = true,
waylaid = true,
reputation = true,
lines = 6,
paused = false,
})
module.title = L.ITEMUSES_TITLE
module.category = "items"
module.added = "1.12.0"
module.options = {
{ key = "recipes", name = L.ITEMUSES_RECIPES, description = L.ITEMUSES_RECIPES_DESC },
{ key = "onlyMine", name = L.ITEMUSES_ONLY_MINE, description = L.ITEMUSES_ONLY_MINE_DESC },
{ key = "spells", name = L.ITEMUSES_SPELLS, description = L.ITEMUSES_SPELLS_DESC },
{ key = "waylaid", name = L.ITEMUSES_WAYLAID, description = L.ITEMUSES_WAYLAID_DESC },
{ key = "reputation", name = L.ITEMUSES_REPUTATION, description = L.ITEMUSES_REPUTATION_DESC },
{ key = "lines", name = L.ITEMUSES_LINES, description = L.ITEMUSES_LINES_DESC, min = 1, max = 20, step = 1,
format = "%d" },
}
module.internal = {}
local internal = module.internal
local CLASS_BITS = {
{ 1, "WARRIOR" }, { 2, "PALADIN" }, { 4, "HUNTER" }, { 8, "ROGUE" }, { 16, "PRIEST" }, { 32, "DEATHKNIGHT" },
{ 64, "SHAMAN" }, { 128, "MAGE" }, { 256, "WARLOCK" }, { 1024, "DRUID" },
}
local bit = _G.bit

-- Names, loaded when the client has them.
local function itemName(id)
local name = _G.C_Item.GetItemNameByID(id)
if ns.IsText(name, true) then
return name
end
local request = _G.C_Item.RequestLoadItemDataByID
if request then
request(id)
end
return format(L.ITEMUSES_ITEM, id)
end
local function spellName(id)
local S = _G.C_Spell
local name = S and S.GetSpellName and S.GetSpellName(id)
if not name and _G.GetSpellInfo then
name = _G.GetSpellInfo(id)
end
return ns.IsText(name, true) and name or format(L.ITEMUSES_SPELL, id)
end
local function factionName(id)
local R = _G.C_Reputation
local data = R and R.GetFactionDataByID and R.GetFactionDataByID(id)
local name = type(data) == "table" and data.name
if not ns.IsText(name, true) and _G.GetFactionInfoByID then
name = _G.GetFactionInfoByID(id)
end
return ns.IsText(name, true) and name or nil
end
function internal.ClassNames(mask)
local names = {}
for _, entry in ipairs(CLASS_BITS) do
if bit.band(mask, entry[1]) ~= 0 then
local localized = _G.LOCALIZED_CLASS_NAMES_MALE
names[#names + 1] = type(localized) == "table" and localized[entry[2]] or entry[2]
end
end
return concat(names, ", ")
end
-- Do you have this profession? (Secondary skills too.)
local function haveSkill(line)
return ns.Professions.Rank(line) ~= nil
end
internal.haveSkill = haveSkill
local function knows(spell)
local fn = _G.IsPlayerSpell or _G.IsSpellKnown
return fn and ns.IsTrue(fn(spell)) or false
end

-- What an item goes into: { skill = line, name, count = recipes, list = { { made, count, spell } } },
-- by profession, most recipes first.
function internal.Recipes(item, onlyMine)
local flat = internal.recipes[item]
if not flat then
return {}
end
local bySkill, order = {}, {}
for i = 1, #flat, 4 do
local line = flat[i]
if not onlyMine or haveSkill(line) then
local group = bySkill[line]
if not group then
group = { skill = line, name = internal.skills[line] or tostring(line), list = {} }
bySkill[line] = group
order[#order + 1] = group
end
group.list[#group.list + 1] = { made = flat[i + 1], count = flat[i + 2], spell = flat[i + 3] }
end
end
sort(order, function(a, b)
if #a.list ~= #b.list then
return #a.list > #b.list
end
return a.name < b.name
end)
return order
end

-- Tooltip lines.
local function add(tooltip, label, text, color)
ns.ItemTooltip.AddInfo(tooltip, label, text, "right", color or "white")
end
local function recipeLines(tooltip, item, budget)
local groups = internal.Recipes(item, module.db.onlyMine)
if #groups == 0 then
return budget
end
local shift = IsShiftKeyDown()
if not shift then
local parts = {}
for _, group in ipairs(groups) do
parts[#parts + 1] = format("%s %d", group.name, #group.list)
end
add(tooltip, L.ITEMUSES_USED_IN, concat(parts, ", "))
return budget - 1
end
for _, group in ipairs(groups) do
if budget <= 0 then
break
end
for _, recipe in ipairs(group.list) do
if budget <= 0 then
add(tooltip, "", L.ITEMUSES_MORE, "gray")
break
end
local text = recipe.made > 0 and itemName(recipe.made) or spellName(recipe.spell)
if recipe.count > 1 then
text = format(L.ITEMUSES_COUNT, text, recipe.count)
end
add(tooltip, group.name, text, knows(recipe.spell) and "green" or "white")
budget = budget - 1
end
end
return budget
end
local function spellLines(tooltip, item, budget)
local flat = internal.spells[item]
for i = 1, flat and #flat or 0, 3 do
if budget <= 0 then
break
end
local text = format("%s (%s)", spellName(flat[i + 1]), internal.ClassNames(flat[i]))
add(tooltip, L.ITEMUSES_REAGENT, flat[i + 2] > 1 and format(L.ITEMUSES_COUNT, text, flat[i + 2]) or text)
budget = budget - 1
end
return budget
end
local function waylaidLines(tooltip, item, budget)
for _, writ in ipairs(internal.writs[item] or {}) do
if budget <= 0 then
return 0
end
add(tooltip, L.ITEMUSES_WRIT, itemName(writ))
budget = budget - 1
end
local flat = internal.crates[item]
for i = 1, flat and #flat or 0, 2 do
if budget <= 0 then
break
end
add(tooltip, L.ITEMUSES_CRATE, format(L.ITEMUSES_COUNT, itemName(flat[i]), flat[i + 1]))
budget = budget - 1
end
return budget
end
local function repLines(tooltip, item, budget)
local flat = internal.reps[item]
local seen = {}
for i = 1, flat and #flat or 0, 2 do
if budget <= 0 then
break
end
local name = factionName(flat[i])
if name and not seen[name] then
seen[name] = true
add(tooltip, L.ITEMUSES_REP, name)
budget = budget - 1
end
end
return budget
end
local function addLines(tooltip, data)
if not module.enabled or module.db.paused then
return
end
local item = ns.ItemTooltip.ItemID(data)
if not item then
return
end
local db = module.db
local budget = IsShiftKeyDown() and 20 or db.lines
if db.recipes then
budget = recipeLines(tooltip, item, budget)
end
if db.spells then
budget = spellLines(tooltip, item, budget)
end
if db.waylaid then
budget = waylaidLines(tooltip, item, budget)
end
if db.reputation then
repLines(tooltip, item, budget)
end
end
internal.addLines = addLines
-- /itemuses: the lines on or off, for a while.
function module.Toggle()
module.db.paused = not module.db.paused
module:Print(module.db.paused and L.ITEMUSES_PAUSED or L.ITEMUSES_RESUMED)
end
module.actions = {
{ name = L.ITEMUSES_TOGGLE, button = L.ITEMUSES_TOGGLE_BUTTON, description = L.ITEMUSES_TOGGLE_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.ITEMUSES_MACRO_WHAT, "Item Uses - MFS", "INV_Misc_Book_09", "/itemuses"),
}
function module:OnEnable()
ns.ItemTooltip.OnInfo(addLines, self)
ns.ItemTooltip.RedrawOnShift(self, true)
ns.Slash.Add("MFSITEMUSES", "/itemuses", function() module.Toggle() end, L.ITEMUSES_SLASH_HELP)
end
function module:OnDisable()
ns.ItemTooltip.RedrawOnShift(self, false)
ns.Slash.Remove("MFSITEMUSES", "/itemuses")
end
