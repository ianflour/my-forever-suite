local _, ns = ...
-- Quest Items at Auction: a category in the auction house listing the items your quests still need
-- that can be traded, how many you're missing and their price; a click searches for all of them.
local ipairs, type, sort, wipe, format, min = ipairs, type, table.sort, wipe, string.format, math.min
local C_QuestLog, C_Item = C_QuestLog, C_Item
local L = ns.L
local QuestieDB = ns.QuestieDB
local module = ns.NewModule("AuctionQuestItems", L.AUCTIONQUESTITEMS_DESC, {
enabled = false,
list = "top",
})
module.title = L.AUCTIONQUESTITEMS_TITLE
module.category = "items"
module.added = "1.41.0"
module.loadWhen = "auction"
QuestieDB.Require(module)
module.options = {
{ key = "list", name = L.AUCTIONQUESTITEMS_LIST, description = L.AUCTIONQUESTITEMS_LIST_DESC, choices = {
{ "top", L.AUCTIONQUESTITEMS_LIST_TOP }, { "bottom", L.AUCTIONQUESTITEMS_LIST_BOTTOM },
} },
}
module.internal = {}
local internal = module.internal

-- Soulbound and quest items can't be on the auction house; nil while the client hasn't the item yet.
local BOP, QUEST = 1, 4
function internal.Tradeable(itemID)
local info = { C_Item.GetItemInfo(itemID) }
local bind = info[14]
if not info[1] or type(bind) ~= "number" then
if C_Item.RequestLoadItemDataByID then
C_Item.RequestLoadItemDataByID(itemID)
end
return nil
end
return bind ~= BOP and bind ~= QUEST
end

local function byName(a, b)
return a.name < b.name
end
-- One entry per tradeable item: { name, itemID, count (still missing), note (price), quests }.
function internal.Needs()
local needs, seen = {}, {}
if not QuestieDB.IsReady() then
return needs
end
for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
local info = C_QuestLog.GetInfo(i)
local questID = type(info) == "table" and not info.isHeader and info.questID
local data = type(questID) == "number" and questID > 0 and QuestieDB.Quest(questID)
if data and not (C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID)) then
local live = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(questID)
local rows = {}
for _, objective in ipairs(data.objectives or {}) do
if objective.kind ~= "reputation" and objective.kind ~= "spell" then
rows[#rows + 1] = objective
end
end
local lined = type(live) == "table" and #live == #rows
for n, objective in ipairs(rows) do
local row = lined and live[n]
if objective.kind == "item" and not (type(row) == "table" and ns.IsTrue(row.finished)) then
local itemID = objective.id
local need = type(row) == "table" and ns.IsNumber(row.numRequired) and row.numRequired or 1
if internal.Tradeable(itemID) then
local entry = seen[itemID]
if not entry then
local item = QuestieDB.Item(itemID)
entry = { itemID = itemID, name = C_Item.GetItemInfo(itemID) or (item and item.name) or ("item " .. itemID),
required = 0 }
seen[itemID] = entry
needs[#needs + 1] = entry
end
entry.required = entry.required + need
end
end
end
end
end
-- Quests that need the same item each take their own, so what you hold counts once.
local missing = {}
for _, entry in ipairs(needs) do
entry.count = entry.required - min(C_Item.GetItemCount(entry.itemID, true) or 0, entry.required)
if entry.count > 0 then
missing[#missing + 1] = entry
end
end
needs = missing
for _, entry in ipairs(needs) do
local price = ns.Prices.Auction(entry.itemID)
entry.note = price and price > 0 and ns.MoneyShort(price) or nil
end
sort(needs, byName)
return needs
end

local category = ns.AuctionCategory.New(module, {
text = L.AUCTIONQUESTITEMS_CATEGORY,
title = L.AUCTIONQUESTITEMS_NEEDS,
position = function()
return module.db.list
end,
refreshOn = { "BAG_UPDATE_DELAYED", "QUEST_LOG_UPDATE", "GET_ITEM_INFO_RECEIVED" },
read = function()
return internal.Needs(), L.AUCTIONQUESTITEMS_NONE
end,
})
internal.Category = category
function module:OnEnable()
category:Enable()
end
function module:OnDisable()
category:Disable()
end
function module:OnOptionChanged(key)
if key == "list" then
category:Place()
end
end
