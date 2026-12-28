local _, ns = ...
local ipairs, type, sort, wipe = ipairs, type, table.sort, wipe
local C_Item, C_TooltipInfo = C_Item, C_TooltipInfo
local L = ns.L
local internal = ns.modules.WaylaidCrates.internal
local module = ns.modules.WaylaidCrates:NewPart({
key = "list", name = L.WAYLAIDCRATES_LIST, description = L.WAYLAIDCRATES_LIST_DESC,
section = L.WAYLAIDCRATES_LIST,
choices = {
{ "off", L.WAYLAIDCRATES_LIST_OFF },
{ "top", L.WAYLAIDCRATES_LIST_TOP },
{ "bottom", L.WAYLAIDCRATES_LIST_BOTTOM },
},
}, {
list = "bottom",
})
local crates = 0
local needs = {}
local function byName(a, b)
return a.name < b.name
end
local bundlesOf = {}
local function readCrates()
wipe(needs)
crates = 0
local wanted, names = {}, {}
ns.Bags.Each(function(bag, slot, info)
local link = info and info.hyperlink
local bundles = link and bundlesOf[link]
if link and not bundles then
local data = C_TooltipInfo.GetBagItem(bag, slot)
bundles = data and internal.Bundles(data)
local lines = data and data.lines
if bundles and (#bundles > 0 or (type(lines) == "table" and #lines > 1)) then
bundlesOf[link] = bundles
end
end
if bundles and #bundles > 0 then
crates = crates + 1
for _, bundle in ipairs(bundles) do
local count, name = bundle[1], bundle[2]
if not wanted[name] then
names[#names + 1] = name
end
wanted[name] = (wanted[name] or 0) + count
end
end
end, true)
for _, name in ipairs(names) do
local itemID = ns.Prices.ItemByName(name)
local still = wanted[name] - (itemID and C_Item.GetItemCount(itemID, true) or 0)
if still > 0 then
needs[#needs + 1] = { name = name, count = still, itemID = itemID }
end
end
sort(needs, byName)
end
local category = ns.AuctionCategory.New(module, {
text = L.WAYLAIDCRATES_CATEGORY,
title = L.WAYLAIDCRATES_NEEDS,
position = function()
return module.db.list
end,
refreshOn = { "BAG_UPDATE_DELAYED" },
read = function()
if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then
return {}
end
readCrates()
if crates == 0 then
return needs, L.WAYLAIDCRATES_NO_CRATES
end
return needs, L.WAYLAIDCRATES_DONE
end,
})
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
