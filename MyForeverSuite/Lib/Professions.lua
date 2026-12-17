local _, ns = ...
local _G, type, ipairs, pairs, select, setmetatable = _G, type, ipairs, pairs, select, setmetatable
local tinsert = table.insert
local floor, max, min = math.floor, math.max, math.min
local GetProfessions, GetProfessionInfo = GetProfessions, GetProfessionInfo
local Professions = {
HERBALISM = 182,
MINING = 186,
SKINNING = 393,
FISHING = 356,
LOCKPICKING = 633,
BLACKSMITHING = 164,
}
ns.Professions = Professions
local COLORS = QuestDifficultyColors or {}
local RED = COLORS.impossible or { r = 1, g = 0.1, b = 0.1 }
local ORANGE = COLORS.verydifficult or { r = 1, g = 0.5, b = 0.25 }
local YELLOW = { r = 1, g = 1, b = 0 }
local GREEN = COLORS.standard or { r = 0.25, g = 0.75, b = 0.25 }
local GRAY = COLORS.trivial or { r = 0.5, g = 0.5, b = 0.5 }
Professions.STANDARD = GREEN
Professions.TRIVIAL = GRAY
local HERB, MINE = Professions.HERBALISM, Professions.MINING
local Data = ns.Data
local NODES = ns.GameData.New("professionNodes", Data.professionNodes, { label = "Herbs and veins" })
local STONES = ns.GameData.New("miningStones", Data.miningStones,
{ kind = "item", label = "Stones from veins" })
local TOOLS = ns.GameData.New("professionTools", Data.professionTools,
{ kind = "item", label = "Profession tools" })
do
local items = {}
for _, node in pairs(Data.professionNodes) do
items[node[3]] = true
end
ns.GameData.New("professionNodeItems", items, { kind = "item", label = "Herb and ore items" })
end
function Professions.IsStone(itemID)
return STONES:Get(itemID) ~= nil
end
function Professions.IsTool(itemID, classID, subclassID)
local Equipment = ns.Equipment
if classID == Equipment.WEAPON and subclassID == Equipment.FISHING_POLE then
return true
end
return TOOLS:Get(itemID) ~= nil
end
local itemSkills
local variants = {}
local function variantOf(name)
local found = variants[name]
if found ~= nil then
return found or nil
end
local best, bestLength = false, 0
for known, node in NODES:Pairs() do
local length = #known
if length > bestLength and length < #name and type(known) == "string"
and ((name:sub(-length - 1) == " " .. known) or (name:sub(1, length + 1) == known .. " ")) then
best, bestLength = node, length
end
end
variants[name] = best
return best or nil
end
function Professions.Node(name)
local node = NODES:Get(name)
if (node and node[1] and node[2] and node[3]) or type(name) ~= "string" then
return node
end
local base = variantOf(name)
if not base then
return node
elseif not node then
return base
end
return { node[1] or base[1], node[2] or base[2], node[3] or base[3] }
end
function Professions.ItemSkill(itemID)
if not itemSkills then
itemSkills = {}
for _, node in NODES:Pairs() do
local line, skill, item = node[1], node[2], node[3]
local known = item and itemSkills[item]
if line and skill and item and not (known and known[2] <= skill) then
itemSkills[item] = { line, skill }
end
end
for item, skill in STONES:Pairs() do
itemSkills[item] = itemSkills[item] or { MINE, skill }
end
end
local entry = itemSkills[itemID]
if entry then
return entry[1], entry[2]
end
end
local GATHERING = { HERB, MINE }
local ENGLISH = { [HERB] = "Herbalism", [MINE] = "Mining" }
local lineNames = {}
local function lineName(line)
if lineNames[line] then
return lineNames[line]
end
local name
if C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID then
local info = C_TradeSkillUI.GetProfessionInfoBySkillLineID(line)
name = info and info.professionName
end
if not (name and ns.IsText(name, true))
and C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName then
name = C_TradeSkillUI.GetTradeSkillDisplayName(line)
end
if name and ns.IsText(name, true) then
lineNames[line] = name
return name
end
end
function Professions.LineName(line)
return lineName(line) or ENGLISH[line]
end
function Professions.GatheringLine(skill)
for _, line in ipairs(GATHERING) do
if skill == ENGLISH[line] or skill == lineName(line) or skill == select(2, Professions.Rank(line)) then
return line
end
end
end
function Professions.LearnRequirement(name, skill, need)
local line = type(name) == "string" and name ~= "" and type(need) == "number"
and Professions.GatheringLine(skill)
if not line then
return false
end
local node = NODES:Get(name)
if node and node[1] == line and node[2] == need then
return false
end
itemSkills, variants = nil, {}
return NODES:Learn(name, { line, need, node and node[3] })
end
function Professions.LearnNodeItem(name, item, line)
if type(name) ~= "string" or name == "" or type(item) ~= "number" then
return false
end
if line ~= HERB and line ~= MINE then
line = nil
end
local node = NODES:Get(name)
local knownItem, knownLine = node and node[3], node and node[1]
if knownItem and (knownLine or not line) then
return false
end
itemSkills, variants = nil, {}
return NODES:Learn(name, { knownLine or line, node and node[2], knownItem or item })
end
local SPAWNS = ns.GameData.New("sharedSpawns", Data.sharedSpawns, { label = "Shared vein spawns" })
function Professions.SharesSpawn(a, b)
if a == b then
return true
end
local groupA, groupB = SPAWNS:Get(a) or a, SPAWNS:Get(b) or b
if groupA == groupB then
return true
end
local nodeA, nodeB = Professions.Node(a), Professions.Node(b)
return nodeA ~= nil and nodeB ~= nil and nodeA[3] ~= nil and nodeA[3] == nodeB[3]
end
Professions.KINDS = { "herb", "ore", "treasure", "fish" }
local LINE_KINDS = {
[HERB] = "herb",
[MINE] = "ore",
[Professions.LOCKPICKING] = "treasure",
[Professions.FISHING] = "fish",
}
local KIND_LINES = {}
for line, kind in pairs(LINE_KINDS) do
KIND_LINES[kind] = line
end
local CHESTS = ns.GameData.New("treasureNodes", Data.treasureNodes)
local LOCK = Professions.LOCKPICKING
function Professions.Chest(name)
local value = type(name) == "string" and CHESTS:Get(name)
if not value then
return false
end
return true, type(value) == "number" and value or nil
end
function Professions.EachChest()
return CHESTS:Pairs()
end
function Professions.LearnChest(name, need)
if type(name) ~= "string" or name == "" then
return false
end
local chest, known = Professions.Chest(name)
if chest and (known or not need) then
return false
end
return CHESTS:Learn(name, type(need) == "number" and need or true)
end
local POOLS = ns.GameData.New("fishingPools", Data.fishingPools)
local POOL_OBJECTS = ns.GameData.New("fishingPoolObjects", {})
function Professions.Pool(name)
return type(name) == "string" and POOLS:Get(name) == true
end
function Professions.EachPool()
return POOLS:Pairs()
end
function Professions.PoolByObject(objectID)
return type(objectID) == "number" and POOL_OBJECTS:Get(objectID) or nil
end
function Professions.LearnPool(name, objectID)
if type(name) ~= "string" or name == "" then
return false
end
local changed = POOLS:Learn(name, true)
if type(objectID) == "number" then
changed = POOL_OBJECTS:Learn(objectID, name) or changed
end
return changed
end
function Professions.IsLockpicking(skill)
return skill == "Lockpicking" or skill == select(2, Professions.Rank(LOCK))
end
function Professions.LineKind(line)
return LINE_KINDS[line]
end
function Professions.KindLine(kind)
return KIND_LINES[kind]
end
function Professions.Kind(name)
local node = Professions.Node(name)
return node and LINE_KINDS[node[1]]
end
function Professions.EachNode()
return NODES:Pairs()
end
function Professions.ForgetNodes()
NODES:Forget()
itemSkills, variants = nil, {}
end
function Professions.Difficulty(rank, need)
if not rank or rank < need then
return RED
elseif rank < need + 25 then
return ORANGE
elseif rank < need + 50 then
return YELLOW
elseif rank < need + 100 then
return GREEN
end
return GRAY
end
function Professions.SkinningNeed(level)
if level <= 10 then
return 1
elseif level <= 20 then
return level * 10 - 100
end
return level * 5
end
local SKINNED = ns.GameData.New("skinnedCreatures", {}, { label = "Skinnable creatures" })
local UNSKINNED_FAMILIES = Data.unskinnedFamilies
function Professions.Skinnable(npc, family)
local known = npc and SKINNED:Get(npc)
if known ~= nil then
return known
end
if family and UNSKINNED_FAMILIES[family] then
return false
end
return nil
end
function Professions.LearnSkinnable(npc, skinnable)
if npc and (skinnable or SKINNED:Get(npc) == nil) then
SKINNED:Learn(npc, skinnable and true or false)
end
end
local DIFFICULTY = { OPTIMAL = 0, MEDIUM = 1, EASY = 2, TRIVIAL = 3 }
Professions.DIFFICULTY = DIFFICULTY
local BAR_PAD = 5
function Professions.RecipeLevels(yellow, gray)
if type(yellow) ~= "number" or type(gray) ~= "number" or yellow < 1 or yellow > gray then
return nil
end
return { yellow = yellow, green = floor((yellow + gray) / 2), gray = gray }
end
function Professions.LevelDifficulty(levels, skill)
if skill >= levels.gray then
return DIFFICULTY.TRIVIAL
elseif skill >= levels.green then
return DIFFICULTY.EASY
elseif skill >= levels.yellow then
return DIFFICULTY.MEDIUM
end
return DIFFICULTY.OPTIMAL
end
function Professions.LevelBar(levels, skill)
local pad = max(floor((levels.gray - levels.yellow) / 2), BAR_PAD)
local from, to = levels.yellow - pad, levels.gray + pad
local span = to - from
local function at(level)
return (level - from) / span
end
local bounds = {
{ DIFFICULTY.OPTIMAL, from, levels.yellow },
{ DIFFICULTY.MEDIUM, levels.yellow, levels.green },
{ DIFFICULTY.EASY, levels.green, levels.gray },
{ DIFFICULTY.TRIVIAL, levels.gray, to },
}
local segments = {}
for _, bound in ipairs(bounds) do
if bound[3] > bound[2] then
segments[#segments + 1] = { bound[1], at(bound[2]), at(bound[3]), bound[2] }
end
end
local marker
if type(skill) == "number" then
marker = min(max(at(skill), 0), 1)
end
return { from = from, to = to, segments = segments, marker = marker }
end
function Professions.LevelNumbers(levels, skill, left)
local starts = {}
if levels.yellow < levels.green then
starts[#starts + 1] = { DIFFICULTY.MEDIUM, levels.yellow }
end
if levels.green < levels.gray then
starts[#starts + 1] = { DIFFICULTY.EASY, levels.green }
end
starts[#starts + 1] = { DIFFICULTY.TRIVIAL, levels.gray }
if not left then
return starts
end
local numbers = {}
for _, start in ipairs(starts) do
if start[2] > skill then
numbers[#numbers + 1] = { start[1], start[2] - skill }
end
end
if #numbers == 0 then
numbers[1] = { DIFFICULTY.TRIVIAL, 0 }
end
return numbers
end
function Professions.LearnState(learn, skill, max, soon)
if type(learn) ~= "number" or type(skill) ~= "number" then
return "unknown"
end
if skill >= learn then
return "now"
elseif type(max) == "number" and max > 0 and learn > max then
return "rank"
elseif learn - skill <= soon then
return "soon"
end
return "later"
end
local LEARN_WHEN = { now = "now", soon = "soon", later = "later", rank = "later", unknown = "unknown" }
function Professions.LearnWhen(state)
return LEARN_WHEN[state]
end
local TRAINED = ns.GameData.New("trainerRecipes", {})
function Professions.TrainerSkill(name)
local value = type(name) == "string" and TRAINED:Get(name)
return type(value) == "number" and value or nil
end
function Professions.LearnTrainerSkill(name, skill)
if type(name) ~= "string" or name == "" or type(skill) ~= "number" or skill <= 0 then
return false
end
return TRAINED:Learn(name, skill)
end
Professions.RECIPE_SOURCES = {
{ key = "item", test = function(recipe) return recipe.item ~= nil end },
{ key = "other", test = function() return true end },
}
function Professions.RecipeSource(recipe)
for _, kind in ipairs(Professions.RECIPE_SOURCES) do
if kind.test(recipe) then
return kind.key
end
end
return "other"
end
function Professions.PassesUnlearned(recipe, filters)
if not filters.sources[Professions.RecipeSource(recipe)] then
return false
end
local when = Professions.LearnWhen(recipe.state)
if when and not filters.when[when] then
return false
end
if filters.bags and not recipe.inBags then
return false
end
return true
end
function Professions.MatchesSearch(name, text)
if not text or text == "" then
return true
end
return name:lower():find(text:lower(), 1, true) ~= nil
end
local JUNK_NAMES = { "^%[DNT%]", "^%[PH%]", "^Deprecated", "^DEPRECATED", "^zz", "^Test " }
function Professions.IsJunkRecipe(info)
local name = info.name
if info.disabled or info.isDummyRecipe or type(name) ~= "string" or name == "" then
return true
end
for _, pattern in ipairs(JUNK_NAMES) do
if name:find(pattern) then
return true
end
end
return false
end
local function byOrderThenName(a, b)
local oa, ob = a.info.uiOrder or 0, b.info.uiOrder or 0
if oa ~= ob then
return oa < ob
end
return (a.info.name or ""):lower() < (b.info.name or ""):lower()
end
local NO_DIFFICULTY = 99
local function byRecipe(a, b)
local da = type(a.difficulty) == "number" and a.difficulty or NO_DIFFICULTY
local db = type(b.difficulty) == "number" and b.difficulty or NO_DIFFICULTY
if da ~= db then
return da < db
end
local ga, gb = a.maxTrivialLevel or 0, b.maxTrivialLevel or 0
if ga ~= gb then
return ga > gb
end
local la, lb = a.itemLevel or 0, b.itemLevel or 0
if la ~= lb then
return la > lb
end
local na, nb = (a.name or ""):lower(), (b.name or ""):lower()
if na ~= nb then
return na < nb
end
return (a.recipeID or 0) < (b.recipeID or 0)
end
function Professions.RecipeTree(recipes, categoryOf, keepEmpty, order)
local nodes = {}
local function nodeOf(id)
local node = nodes[id]
if node == nil then
local info = id and categoryOf(id)
node = info and { info = info, categories = {}, recipes = {} } or false
nodes[id] = node
if node and info.parentCategoryID then
nodeOf(info.parentCategoryID)
end
end
return node
end
for _, recipe in ipairs(recipes) do
local node = nodeOf(recipe.categoryID)
if node then
node.recipes[#node.recipes + 1] = recipe
end
end
local top = {}
for _, node in pairs(nodes) do
if node and (keepEmpty or #node.recipes > 0) then
local parent = nodes[node.info.parentCategoryID]
if parent and (keepEmpty or #parent.recipes > 0) then
parent.categories[#parent.categories + 1] = node
else
top[#top + 1] = node
end
end
end
local function sortNode(node)
table.sort(node.categories, byOrderThenName)
table.sort(node.recipes, order or byRecipe)
for _, child in ipairs(node.categories) do
sortNode(child)
end
end
for _, node in ipairs(top) do
sortNode(node)
end
table.sort(top, byOrderThenName)
return top
end
function Professions.RecipeOrder(valueOf, highFirst)
local values = {}
local function value(info)
local v = values[info]
if v == nil then
v = valueOf(info)
if type(v) ~= "number" or v ~= v then
v = false
end
values[info] = v
end
return v
end
return function(a, b)
local va, vb = value(a), value(b)
if va and vb then
if va ~= vb then
if highFirst then
return va > vb
end
return va < vb
end
elseif va or vb then
return va and true or false
end
return byRecipe(a, b)
end
end
function Professions.OrderAmong(items, recipeOf, order)
local out, slots, recipes = {}, {}, {}
for i, item in ipairs(items) do
out[i] = item
local info = recipeOf(item)
if info then
slots[#slots + 1] = i
recipes[#recipes + 1] = { item = item, info = info }
end
end
table.sort(recipes, function(a, b)
return order(a.info, b.info)
end)
for n, i in ipairs(slots) do
out[i] = recipes[n].item
end
return out
end
local known
local listening = false
local function readable(value)
return ns.IsReadable(value) and value ~= nil
end
local function add(index)
if not index then
return
end
local name, icon, level, maxLevel, _, _, line, modifier = GetProfessionInfo(index)
if readable(line) and ns.IsNumber(level) then
local rank = level + (ns.IsNumber(modifier) and modifier or 0)
known[line] = { rank = rank, name = readable(name) and name or nil,
icon = readable(icon) and icon or nil, level = level,
max = ns.IsNumber(maxLevel) and maxLevel or nil }
end
end
local function read()
known = {}
local first, second, archaeology, fishing, cooking = GetProfessions()
add(first)
add(second)
add(archaeology)
add(fishing)
add(cooking)
end
local function forget()
known = nil
end
local PICK_LOCK = ns.Data.Spell("PICK_LOCK")
local LOCKPICKING_CAP = 300
local function lockpicking()
if not ns.Spellbook.IsKnown(PICK_LOCK) then
return nil
end
local level = UnitLevel("player")
if not (ns.IsNumber(level)) then
return nil
end
local rank = level * 5
if rank > LOCKPICKING_CAP then
rank = LOCKPICKING_CAP
end
local name, icon
if C_Spell and C_Spell.GetSpellTexture then
icon = C_Spell.GetSpellTexture(PICK_LOCK)
end
if C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID then
local info = C_TradeSkillUI.GetProfessionInfoBySkillLineID(Professions.LOCKPICKING)
name = info and readable(info.professionName) and info.professionName ~= "" and info.professionName or nil
end
return rank, name, readable(icon) and icon or nil
end
function Professions.Rank(line)
if line == Professions.LOCKPICKING then
return lockpicking()
end
if not (GetProfessions and GetProfessionInfo) then
return nil
end
if not listening then
listening = true
ns.On("SKILL_LINES_CHANGED", forget)
ns.On("CHAT_MSG_SKILL", forget)
end
if not known then
read()
end
local info = known[line]
if info then
return info.rank, info.name, info.icon
end
end
function Professions.Progress(line)
if line == Professions.LOCKPICKING or not Professions.Rank(line) then
return nil
end
local info = known and known[line]
return info and info.level, info and info.max
end
function Professions.EachRecipeRow(fn)
local frame = _G.ProfessionsFrame
local page = frame and frame.CraftingPage
local box = page and page.RecipeList and page.RecipeList.ScrollBox
if box and box.ForEachFrame then
box:ForEachFrame(fn)
end
end
function Professions.HookRecipeRows(module, hooks)
local mixin = _G.ProfessionsRecipeListRecipeMixin
if not mixin then
return false
end
for method, fn in pairs(hooks) do
module:Hook(mixin, method, fn)
end
Professions.EachRecipeRow(function(row)
for method, fn in pairs(hooks) do
if row[method] ~= mixin[method] then
module:Hook(row, method, fn)
end
end
end)
return true
end
function Professions.WatchWindow(module, hook, catchUp)
local function onEvent()
if hook() ~= false then
catchUp()
end
end
hook()
module:On("ADDON_LOADED", onEvent)
module:On("TRADE_SKILL_SHOW", onEvent)
module:On("TRADE_SKILL_LIST_UPDATE", onEvent)
end
function Professions.BestRank(info)
local blizzard = _G.Professions
if info and type(blizzard) == "table" and blizzard.GetHighestLearnedRecipe then
return blizzard.GetHighestLearnedRecipe(info) or info
end
return info
end
function Professions.RowRecipe(row, node)
node = node or (row.GetElementData and row:GetElementData())
local data = node and (node.GetData and node:GetData() or node.data)
return Professions.BestRank(data and data.recipeInfo)
end
function Professions.RecipeForm()
local frame = _G.ProfessionsFrame
local page = frame and frame.CraftingPage
return page and page.SchematicForm
end
local ROW_PADDING = 10
local LABEL_MIN = 40
local LABEL_GAP = 6
local LOCK_NUDGE = 2
local columns = {}
local placed = setmetatable({}, { __mode = "k" })
local Column = {}
Column.__index = Column
local function offsetOf(column)
local x = 0
for _, other in ipairs(columns) do
if other == column then
return x + other.gap
elseif other.used then
x = x + other.gap + other.width
end
end
return x
end
local function layout(row)
local label, here = row.Label, placed[row]
if not (label and here) then
return
end
local lock, count, skill = row.LockedIcon, row.Count, row.SkillUps
lock = lock and lock:IsShown() and lock or nil
local taken = skill and skill:GetWidth() or 0
if lock then
taken = taken + lock:GetWidth()
end
if count and count:IsShown() then
taken = taken + count:GetStringWidth()
end
local full, room = label:GetStringWidth(), row:GetWidth() - taken
local reserved
repeat
reserved = ROW_PADDING
local last
for column, entry in pairs(here) do
entry.x = offsetOf(column)
local need = entry.x + entry.width + LABEL_GAP
if need > reserved then
reserved, last = need, column
end
end
local fits = room - reserved >= LABEL_MIN or full <= room - reserved
if not fits and last then
here[last].region:Hide()
here[last] = nil
end
until fits or not last
for _, entry in pairs(here) do
local region = entry.region
region:ClearAllPoints()
if lock then
region:SetPoint("RIGHT", lock, "LEFT", LOCK_NUDGE - entry.x, 0)
else
region:SetPoint("RIGHT", row, "RIGHT", -entry.x, 0)
end
end
local width = room - reserved
label:SetWidth(width < full and width or full)
end
function Column:Use(on)
on = on and true or false
if self.used == on then
return
end
self.used = on
if not on then
for _, here in pairs(placed) do
here[self] = nil
end
end
Professions.EachRecipeRow(layout)
end
function Column:Place(row, region, width)
if not (row and row.Label) then
return
end
local here = placed[row]
if not here then
here = {}
placed[row] = here
end
here[self] = region and { region = region, width = width or self.width } or nil
layout(row)
end
function Professions.NewRowColumn(order, width, gap)
local column = setmetatable({ order = order, width = width, gap = gap, used = false }, Column)
local at = #columns + 1
for i, other in ipairs(columns) do
if order < other.order then
at = i
break
end
end
tinsert(columns, at, column)
return column
end
local BASIC_REAGENT = 1
function Professions.TrackedReagents()
local tradeSkill = _G.C_TradeSkillUI
if not (tradeSkill and tradeSkill.GetRecipesTracked and tradeSkill.GetRecipeSchematic) then
return {}
end
local basic = _G.Enum and _G.Enum.CraftingReagentType and _G.Enum.CraftingReagentType.Basic or BASIC_REAGENT
local slots = {}
for _, isRecraft in ipairs({ false, true }) do
for _, recipeID in ipairs(tradeSkill.GetRecipesTracked(isRecraft) or {}) do
local schematic = tradeSkill.GetRecipeSchematic(recipeID, isRecraft)
for _, slot in ipairs(schematic and schematic.reagentSlotSchematics or {}) do
if slot.required and slot.reagentType == basic
and not (slot.variableQuantities and #slot.variableQuantities > 0) then
local itemIDs = {}
for _, reagent in ipairs(slot.reagents or {}) do
if reagent.itemID and reagent.itemID ~= 0 then
itemIDs[#itemIDs + 1] = reagent.itemID
end
end
if #itemIDs > 0 then
slots[#slots + 1] = { itemIDs = itemIDs, quantity = slot.quantityRequired or 1,
recipe = schematic.name }
end
end
end
end
end
return slots
end
function Professions.ReagentCount(itemID)
local fromBank = _G.ReagentsFromBankAllowed and _G.ReagentsFromBankAllowed() or false
return _G.C_Item.GetItemCount(itemID, fromBank, false, fromBank, fromBank) or 0
end
function Professions.Missing(slots, count)
local byItem, order = {}, {}
for _, slot in ipairs(slots) do
local itemID = slot.itemIDs[1]
local entry = byItem[itemID]
if not entry then
entry = { itemID = itemID, required = 0, takes = {}, recipes = {}, named = {} }
byItem[itemID] = entry
order[#order + 1] = entry
end
entry.required = entry.required + slot.quantity
for _, id in ipairs(slot.itemIDs) do
entry.takes[id] = true
end
if slot.recipe and not entry.named[slot.recipe] then
entry.named[slot.recipe] = true
entry.recipes[#entry.recipes + 1] = slot.recipe
end
end
local list = {}
for _, entry in ipairs(order) do
local have = 0
for id in pairs(entry.takes) do
have = have + count(id)
end
if have < entry.required then
list[#list + 1] = { itemID = entry.itemID, required = entry.required, have = have,
need = entry.required - have, recipes = entry.recipes }
end
end
return list
end
