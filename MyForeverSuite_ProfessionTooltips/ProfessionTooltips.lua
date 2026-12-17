local _, ns = ...
local type, ipairs, setmetatable = type, ipairs, setmetatable
local match = string.match
local format = string.format
local TooltipDataProcessor, Enum = TooltipDataProcessor, Enum
local UnitIsPlayer, UnitPlayerControlled, UnitCreatureType = UnitIsPlayer, UnitPlayerControlled, UnitCreatureType
local UnitLevel, UnitIsDead, UnitCanAttack = UnitLevel, UnitIsDead, UnitCanAttack
local UnitGUID, UnitCreatureFamily, UnitIsTapDenied = UnitGUID, UnitCreatureFamily, UnitIsTapDenied
local CanLootUnit, UNIT_SKINNABLE_LEATHER = CanLootUnit, UNIT_SKINNABLE_LEATHER
local L = ns.L
local Colors = ns.Colors
local readable = ns.IsReadable
local Professions, Units = ns.Professions, ns.Units
local ItemTooltip = ns.ItemTooltip
local HERB, MINE, SKIN = Professions.HERBALISM, Professions.MINING, Professions.SKINNING
local LOCK, SMITH = Professions.LOCKPICKING, Professions.BLACKSMITHING
local select = select
local NORMAL_FONT_COLOR = NORMAL_FONT_COLOR
local module = ns.NewModule("ProfessionTooltips", L.PROFTOOLTIPS_DESC, {
enabled = false,
show = "known",
herbalism = true,
mining = true,
skinning = true,
lockpicking = true,
blacksmithing = true,
items = true,
})
module.title = L.PROFTOOLTIPS_TITLE
module.category = "items"
local GATHERING, LOCKS = L.PROFTOOLTIPS_SECTION_GATHERING, L.PROFTOOLTIPS_SECTION_LOCKS
local ITEMS_SECTION = L.PROFTOOLTIPS_SECTION_ITEMS
module.options = {
{
key = "show", name = L.PROFTOOLTIPS_SHOW, description = L.PROFTOOLTIPS_SHOW_DESC,
choices = {
{ "known", L.PROFTOOLTIPS_SHOW_KNOWN },
{ "always", L.PROFTOOLTIPS_SHOW_ALWAYS },
},
section = GATHERING,
},
{
key = "herbalism", name = L.PROFTOOLTIPS_HERBALISM, description = L.PROFTOOLTIPS_HERBALISM_DESC,
section = GATHERING,
},
{
key = "mining", name = L.PROFTOOLTIPS_MINING, description = L.PROFTOOLTIPS_MINING_DESC,
section = GATHERING,
},
{
key = "skinning", name = L.PROFTOOLTIPS_SKINNING, description = L.PROFTOOLTIPS_SKINNING_DESC,
section = GATHERING,
},
{
key = "lockpicking", name = L.PROFTOOLTIPS_LOCKPICKING, description = L.PROFTOOLTIPS_LOCKPICKING_DESC,
section = LOCKS,
},
{
key = "blacksmithing", name = L.PROFTOOLTIPS_BLACKSMITHING,
description = L.PROFTOOLTIPS_BLACKSMITHING_DESC, section = LOCKS,
},
{
key = "items", name = L.PROFTOOLTIPS_ITEMS, description = L.PROFTOOLTIPS_ITEMS_DESC,
section = ITEMS_SECTION,
},
}
local NODES = setmetatable({}, {
__index = function(_, name)
local node = Professions.Node(name)
if node and node[1] and node[2] then
return node
end
local chest, need = Professions.Chest(name)
if chest then
return { LOCK, need }
end
end,
})
local LOCKBOXES = ns.GameData.New("lockboxes", ns.TableData and ns.TableData.lockboxSkills or {},
{ kind = "item", label = "Lockboxes" })
local KEYS = ns.Data.skeletonKeys
local KEY_SKILL = {}
for _, key in ipairs(KEYS) do
KEY_SKILL[key.id] = key.skill
end
ns.GameData.New("skeletonKeys", KEY_SKILL, { kind = "item", label = "Skeleton keys" })
local OPTION = { [HERB] = "herbalism", [MINE] = "mining", [SKIN] = "skinning", [LOCK] = "lockpicking" }
local FALLBACK_NAME = {
[HERB] = L.PROFTOOLTIPS_HERBALISM_NAME,
[MINE] = L.PROFTOOLTIPS_MINING_NAME,
[SKIN] = L.PROFTOOLTIPS_SKINNING_NAME,
[LOCK] = L.PROFTOOLTIPS_LOCKPICKING_NAME,
}
local SKINNABLE_TYPES = { [1] = true, [2] = true }
local SKINNABLE_NAMES = { [L.PROFTOOLTIPS_BEAST] = true, [L.PROFTOOLTIPS_DRAGONKIN] = true }
local function lockRank()
local rank, name = Professions.Rank(LOCK)
if module.db.blacksmithing then
local smith = Professions.Rank(SMITH)
if smith then
local best = 0
for _, key in ipairs(KEYS) do
if smith >= key.smith and key.skill > best then
best = key.skill
end
end
rank = rank and rank > best and rank or best
end
end
return rank, name
end
local function skillLine(line, need, text)
if not module.db[OPTION[line]] then
return nil
end
local rank, name
if line == LOCK then
rank, name = lockRank()
if not rank then
return nil
end
else
rank, name = Professions.Rank(line)
if not rank and module.db.show ~= "always" then
return nil
end
end
local color = Professions.Difficulty(rank, need)
return format(text, name or FALLBACK_NAME[line], need), color, rank, name or FALLBACK_NAME[line]
end
local function yourSkill(color, rank, name)
if rank then
return Colors.Text(color, format(L.PROFTOOLTIPS_YOURS, name, rank))
end
end
local function addLine(tooltip, text, color)
tooltip:AddLine(text, color.r, color.g, color.b)
end
local REQUIRES = "^" .. ns.Text.FormatPattern(ITEM_MIN_SKILL or L.PROFTOOLTIPS_REQUIRES, true) .. "$"
local function clean(text)
return strtrim(ns.Text.Plain(text))
end
local leftLine = ns.Text.LeftLine
local function nodeLine(text)
local node = NODES[clean(text)]
if node and node[2] then
return skillLine(node[1], node[2], L.PROFTOOLTIPS_REQUIRES)
end
end
local function requiresColor(text, line)
local plain = clean(text)
local _, digits = match(plain, REQUIRES)
local need = tonumber(digits)
if need then
local _, color, rank, name = skillLine(line, need, L.PROFTOOLTIPS_REQUIRES)
return color, plain, rank, name
end
end
local function isProfessionName(text, line)
local plain = clean(text)
local _, name = Professions.Rank(line)
return plain == FALLBACK_NAME[line] or (name ~= nil and plain == name)
end
local function findNameLine(data, index, line)
local entry = data.lines[index + 1]
local text = entry and entry.leftText
if ns.IsText(text) and isProfessionName(text, line) then
return index + 1
end
end
local function findRequires(data)
local lines = data.lines
if not (readable(lines) and type(lines) == "table") then
return nil
end
for i = 2, #lines do
local text = lines[i] and lines[i].leftText
if ns.IsText(text) and match(clean(text), REQUIRES) then
return i
end
end
end
local function restyle(tooltip, job)
local fontString = leftLine(tooltip, job[1])
if job[5] then
local want = clean(job[3])
local function drawn(fs)
local text = fs and fs.GetText and fs:GetText()
return ns.IsText(text) and clean(text) == want
end
if not drawn(fontString) then
fontString = nil
for i = 2, tooltip.NumLines and tooltip:NumLines() or 0 do
local fs = leftLine(tooltip, i)
if drawn(fs) then
fontString = fs
break
end
end
end
local text, color = skillLine(job[2], job[5], L.PROFTOOLTIPS_REQUIRES)
if fontString and text then
fontString:SetText(Colors.Text(color, text))
end
return
end
local color, _, rank, name = requiresColor(job[3], job[2])
if fontString and color then
fontString:SetText(Colors.Text(color, clean(job[3])))
local nameString = job[4] and leftLine(tooltip, job[4])
local text = nameString and yourSkill(color, rank, name)
if text then
nameString:SetText(text)
end
end
end
local restyling = setmetatable({}, { __mode = "k" })
local function addNodeLines(tooltip, data)
if not (module.enabled and readable(data.lines) and type(data.lines) == "table") then
return
end
local first = data.lines[1]
local text = first and first.leftText
if not ns.IsText(text) then
return
end
local skill, need = ns.GameData.TooltipRequires(data)
if skill then
Professions.LearnRequirement(clean(text), skill, need)
end
local node = NODES[clean(text)]
if not node then
return
end
local index = findRequires(data)
if index then
restyling[tooltip] = { index, node[1], data.lines[index].leftText, findNameLine(data, index, node[1]) }
return
end
for i = 2, #data.lines do
local other = data.lines[i] and data.lines[i].leftText
if ns.IsText(other) and isProfessionName(other, node[1]) then
restyling[tooltip] = { i, node[1], other, nil, node[2] }
return
end
end
local line, color = nodeLine(text)
if line then
addLine(tooltip, line, color)
end
end
local pending = setmetatable({}, { __mode = "k" })
local function onObjectPre(tooltip, data)
pending[tooltip] = data
restyling[tooltip] = nil
end
local function onLinePost(tooltip, lineData)
local data = pending[tooltip]
local lines = data and data.lines
if lines and readable(lines) and type(lines) == "table" and lines[1] == lineData then
pending[tooltip] = nil
addNodeLines(tooltip, data)
end
end
local function onObject(tooltip, data)
local waiting = pending[tooltip]
pending[tooltip] = nil
if data and (waiting or not TooltipDataProcessor.AddTooltipPreCall) then
addNodeLines(tooltip, data)
end
local job = restyling[tooltip]
restyling[tooltip] = nil
if job then
restyle(tooltip, job)
end
end
local yes = ns.IsTrue
local function creature(unit)
local family
if UnitCreatureFamily then
local _, id = UnitCreatureFamily(unit)
family = ns.IsNumber(id) and id or nil
end
return Units.NpcID(UnitGUID(unit)), family
end
local function canSkin(unit)
if yes(UnitIsPlayer(unit)) or yes(UnitPlayerControlled(unit)) then
return false
end
local known = Professions.Skinnable(creature(unit))
if known == false then
return false
end
if known == nil then
local name, kind = UnitCreatureType(unit)
if ns.IsNumber(kind) then
if not SKINNABLE_TYPES[kind] then
return false
end
elseif not (readable(name) and SKINNABLE_NAMES[name]) then
return false
end
end
return yes(UnitIsDead(unit)) or yes(UnitCanAttack("player", unit))
end
local function saysSkinnable(data)
local lines = data and data.lines
if not (readable(lines) and type(lines) == "table") then
return false
end
local skill = ns.GameData.TooltipRequires(data)
if skill and isProfessionName(skill, SKIN) then
return true
end
for i = 2, #lines do
local text = lines[i] and lines[i].leftText
if UNIT_SKINNABLE_LEATHER and ns.IsText(text) and clean(text) == UNIT_SKINNABLE_LEATHER then
return true
end
end
return false
end
local function learnFromCorpse(unit, data)
if not yes(UnitIsDead(unit)) or yes(UnitIsPlayer(unit)) or yes(UnitPlayerControlled(unit)) then
return
end
local guid = UnitGUID(unit)
local npc = Units.NpcID(guid)
if not (npc and ns.IsText(guid)) then
return
end
if saysSkinnable(data) then
Professions.LearnSkinnable(npc, true)
elseif CanLootUnit and UnitIsTapDenied then
local denied = UnitIsTapDenied(unit)
local hasLoot = CanLootUnit(guid)
if readable(denied) and readable(hasLoot) and denied == false and hasLoot == false then
Professions.LearnSkinnable(npc, false)
end
end
end
local unitData = setmetatable({}, { __mode = "k" })
local function addSkinLine(tooltip)
if not (module.enabled and module.db.skinning and tooltip.GetUnit) then
return
end
local _, unit = tooltip:GetUnit()
if not ns.IsText(unit) then
return
end
local data = unitData[tooltip]
learnFromCorpse(unit, data)
if not canSkin(unit) then
return
end
local index = data and findRequires(data)
if index then
restyling[tooltip] = { index, SKIN, data.lines[index].leftText, findNameLine(data, index, SKIN) }
return
end
local level = UnitLevel(unit)
if not (ns.IsNumber(level) and level > 0) then
return
end
local line, color = skillLine(SKIN, Professions.SkinningNeed(level), L.PROFTOOLTIPS_REQUIRES)
if line then
addLine(tooltip, line, color)
end
end
local unitPending = setmetatable({}, { __mode = "k" })
local function onUnitPre(tooltip, data)
unitPending[tooltip] = true
unitData[tooltip] = data
restyling[tooltip] = nil
end
local function onQuestLinePre(tooltip)
if unitPending[tooltip] then
unitPending[tooltip] = nil
addSkinLine(tooltip)
end
end
local function onUnit(tooltip, data)
local waiting = unitPending[tooltip]
unitPending[tooltip] = nil
if data and (waiting or not TooltipDataProcessor.AddTooltipPreCall) then
addSkinLine(tooltip)
end
local job = restyling[tooltip]
restyling[tooltip] = nil
unitData[tooltip] = nil
if job then
restyle(tooltip, job)
end
end
local lockLines = {}
local function lockLine(id, data)
local cached = lockLines[id]
if cached == nil then
local skill, need, index = ns.GameData.TooltipRequires(data)
cached = skill and (LOCKBOXES:Get(id) or isProfessionName(skill, LOCK)) and { index, need } or false
if cached then
LOCKBOXES:Learn(id, need)
end
local lines = data.lines
if cached or (type(lines) == "table" and #lines > 1) then
lockLines[id] = cached
end
end
return cached
end
local function onItemLine(tooltip, data, lineData)
if not module.enabled then
return
end
local id = ItemTooltip.ItemID(data)
local lock = id and lockLine(id, data)
if not (lock and module.db.items and data.lines[lock[1]] == lineData) then
return
end
local need = lock[2]
local line, color = skillLine(LOCK, need, L.PROFTOOLTIPS_REQUIRES)
if line then
addLine(tooltip, line, color)
return true
end
end
local function itemNeed(id, data)
local lock = LOCKBOXES:Get(id)
if lock then
if lockLine(id, data) then
return nil
end
return LOCK, lock
end
return Professions.ItemSkill(id)
end
local function onItem(tooltip, data)
if not (module.enabled and module.db.items) then
return
end
local id = ItemTooltip.ItemID(data)
local keySkill = id and module.db.blacksmithing and KEY_SKILL[id]
if keySkill then
local name = select(2, lockRank())
addLine(tooltip, format(L.PROFTOOLTIPS_KEY, name or L.PROFTOOLTIPS_LOCKPICKING_NAME, keySkill),
NORMAL_FONT_COLOR or { r = 1, g = 0.82, b = 0 })
end
local skillLineID, need = nil, nil
if id then
skillLineID, need = itemNeed(id, data)
end
if skillLineID then
local text = skillLineID == LOCK and L.PROFTOOLTIPS_REQUIRES or L.PROFTOOLTIPS_GATHERED
local line, color = skillLine(skillLineID, need, text)
if line then
addLine(tooltip, line, color)
end
end
end
local preHooked = false
function module:OnEnable()
local types = Enum.TooltipDataType
self:TooltipPostCall(types.Object, onObject)
self:TooltipPostCall(types.Unit, onUnit)
ItemTooltip.OnInfo(onItem, module)
ItemTooltip.ReplaceLine(onItemLine, module)
if preHooked then
return
end
preHooked = true
if TooltipDataProcessor.AddTooltipPreCall then
TooltipDataProcessor.AddTooltipPreCall(types.Object, onObjectPre)
TooltipDataProcessor.AddTooltipPreCall(types.Unit, onUnitPre)
end
if TooltipDataProcessor.AllTypes and TooltipDataProcessor.AddLinePostCall then
TooltipDataProcessor.AddLinePostCall(TooltipDataProcessor.AllTypes, onLinePost)
end
local lineTypes = Enum.TooltipDataLineType
if lineTypes and TooltipDataProcessor.AddLinePreCall then
for _, key in ipairs({ "QuestTitle", "QuestObjective", "QuestPlayer" }) do
if lineTypes[key] then
TooltipDataProcessor.AddLinePreCall(lineTypes[key], onQuestLinePre)
end
end
end
end
