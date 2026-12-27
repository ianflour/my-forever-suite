local _, ns = ...
local ipairs, type, sort, concat, format = ipairs, type, table.sort, table.concat, string.format
local C_ClassTalents, C_Traits = C_ClassTalents, C_Traits
local Talents = {}
ns.Talents = Talents
local readable = ns.IsReadable
local function spentIn(configID, groupID)
local ok, result = pcall(C_Traits.GetGroupCurrencyInfo, configID, { groupID })
local entry = ok and type(result) == "table" and result[1]
local currency = entry and type(entry.currencyInfos) == "table" and entry.currencyInfos[1]
local spent = currency and currency.spent
return ns.IsNumber(spent) and spent or 0
end
Talents.INSPECT = -1
function Talents.Tabs(configID)
if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits
and C_Traits.GetConfigInfo and C_Traits.GetGroupDisplayInfoByTreeID
and C_Traits.GetGroupCurrencyInfo) then
return nil
end
configID = configID or C_ClassTalents.GetActiveConfigID()
local info = configID and C_Traits.GetConfigInfo(configID)
local trees = info and readable(info.treeIDs) and info.treeIDs
local treeID = type(trees) == "table" and trees[1]
if not treeID then
return nil
end
local tabs = {}
for _, group in ipairs(C_Traits.GetGroupDisplayInfoByTreeID(treeID) or {}) do
if type(group) == "table" and readable(group.groupID) then
local icon = group.icon
tabs[#tabs + 1] = {
groupID = group.groupID,
name = ns.IsText(group.displayName) and group.displayName or "",
icon = ns.IsNumber(icon) and icon > 0 and icon or nil,
order = readable(group.orderIndex) and group.orderIndex or 0,
spent = spentIn(configID, group.groupID),
}
end
end
if #tabs == 0 then
return nil
end
sort(tabs, function(a, b)
return a.order < b.order
end)
for i, tab in ipairs(tabs) do
tab.index = i
end
return tabs
end
local function activeTree()
if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo) then
return nil
end
local configID = C_ClassTalents.GetActiveConfigID()
local info = configID and C_Traits.GetConfigInfo(configID)
local trees = info and readable(info.treeIDs) and info.treeIDs
local treeID = type(trees) == "table" and trees[1]
return treeID and configID, treeID
end
-- Talent points not spent yet, or nil when the game doesn't say.
function Talents.Unspent()
local configID, treeID = activeTree()
if not (configID and C_Traits.GetTreeCurrencyInfo) then
return nil
end
local ok, list = pcall(C_Traits.GetTreeCurrencyInfo, configID, treeID, false)
local entry = ok and type(list) == "table" and list[1]
local quantity = type(entry) == "table" and entry.quantity
return ns.IsNumber(quantity) and quantity or nil
end
-- Your rank in each talent: [talent name] = rank.
function Talents.Ranks()
local ranks = {}
local configID, treeID = activeTree()
if not (configID and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo and C_Traits.GetEntryInfo
and C_Traits.GetDefinitionInfo) then
return ranks
end
local spellName = _G.C_Spell and _G.C_Spell.GetSpellName
pcall(function()
for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
local node = C_Traits.GetNodeInfo(configID, nodeID)
local entryID = type(node) == "table" and (node.activeEntry and node.activeEntry.entryID
or (type(node.entryIDs) == "table" and node.entryIDs[1]))
local entry = entryID and C_Traits.GetEntryInfo(configID, entryID)
local def = type(entry) == "table" and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
local spell = type(def) == "table" and def.spellID
local name = spell and spellName and spellName(spell)
if ns.IsText(name) and ns.IsNumber(node.activeRank) then
ranks[name] = node.activeRank
end
end
end)
return ranks
end
-- Every talent of the active tree: { definitionID, spellID, name, rank, max, groupID, posY, posX }, ranks 0 included,
-- in tree order (top to bottom, left to right). Empty when the game has no talent data yet.
function Talents.Entries()
local list = {}
local configID, treeID = activeTree()
if not (configID and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo and C_Traits.GetEntryInfo
and C_Traits.GetDefinitionInfo) then
return list
end
local spellName = _G.C_Spell and _G.C_Spell.GetSpellName
pcall(function()
for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
local node = C_Traits.GetNodeInfo(configID, nodeID)
if type(node) == "table" and readable(node.maxRanks) and node.maxRanks > 0 then
local entryID = node.activeEntry and node.activeEntry.entryID
or (type(node.entryIDs) == "table" and node.entryIDs[1])
local entry = entryID and C_Traits.GetEntryInfo(configID, entryID)
local defID = type(entry) == "table" and entry.definitionID
local def = defID and C_Traits.GetDefinitionInfo(defID)
local spell = type(def) == "table" and def.spellID
local name = type(def) == "table" and ns.IsText(def.overrideName) and def.overrideName
or spell and spellName and spellName(spell)
local rank = ns.IsNumber(node.currentRank) and node.currentRank or ns.IsNumber(node.activeRank) and node.activeRank or 0
local group = type(node.groupIDs) == "table" and node.groupIDs[1]
if defID and ns.IsText(name) then
list[#list + 1] = { definitionID = defID, spellID = spell, name = name, rank = rank, max = node.maxRanks,
groupID = ns.IsNumber(group) and group or nil, posY = ns.IsNumber(node.posY) and node.posY or 0,
posX = ns.IsNumber(node.posX) and node.posX or 0 }
end
end
end
end)
sort(list, function(a, b)
if a.posY ~= b.posY then
return a.posY < b.posY
end
return a.posX < b.posX
end)
return list
end
function Talents.Dominant(configID, tabs)
tabs = tabs or Talents.Tabs(configID)
if not tabs then
return nil, 0
end
local best, total = nil, 0
for _, tab in ipairs(tabs) do
total = total + tab.spent
if not best or tab.spent > best.spent then
best = tab
end
end
return best, total
end
function Talents.Points(tabs)
local points = {}
for i, tab in ipairs(tabs) do
points[i] = tab.spent
end
return concat(points, "/")
end
function Talents.Icon(tab)
return tab.icon and format("|T%d:0|t", tab.icon) or nil
end
