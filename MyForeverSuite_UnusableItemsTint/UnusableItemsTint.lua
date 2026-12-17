local _, ns = ...
local _G, wipe, select, pairs = _G, wipe, select, pairs
local C_Item = C_Item
local L = ns.L
local ItemButtons = ns.ItemButtons
local module = ns.NewModule("UnusableItemsTint", L.UNUSABLEITEMSTINT_DESC, {
enabled = false,
bags = true,
bank = true,
merchant = true,
auction = false,
loot = false,
})
module.title = L.UNUSABLEITEMSTINT_TITLE
module.category = "items"
module.added = "0.8.0"
module.options = {
ItemButtons.PlaceOption("bags", L.UNUSABLEITEMSTINT_BAGS_DESC),
ItemButtons.PlaceOption("bank", L.UNUSABLEITEMSTINT_BANK_DESC),
ItemButtons.PlaceOption("merchant", L.UNUSABLEITEMSTINT_MERCHANT_DESC),
ItemButtons.PlaceOption("auction", L.UNUSABLEITEMSTINT_AUCTION_DESC, { added = "0.9.0" }),
ItemButtons.PlaceOption("loot", L.UNUSABLEITEMSTINT_LOOT_DESC, { added = "0.9.0" }),
}
local TINT = { 0.9, 0, 0 }
local RECIPE = 9
local function isBlank(text)
return ns.IsReadable(text) and text == ""
end
local function isUse(text)
local use = _G.ITEM_SPELL_TRIGGER_ONUSE
return use and ns.IsText(text) and text:sub(1, #use) == use or false
end
local function tooltipUnusable(link)
local lines = ItemButtons.TooltipLines(link)
if not lines then
return nil
end
local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(link)
local recipe = classID == RECIPE
local crafted = false
local alreadyKnown = _G.ITEM_SPELL_KNOWN
for i = 2, #lines do
local line = lines[i]
local text = line.leftText
if recipe then
if isUse(text) then
crafted = false
elseif isBlank(text) then
crafted = true
end
end
if not crafted and not (alreadyKnown and ns.IsReadable(text) and text == alreadyKnown)
and ItemButtons.IsRedLine(line) then
return true
end
end
return false
end
local Profiler = ns.Profiler
local PART_LOOKUP = Profiler.Part(module, L.UNUSABLEITEMSTINT_PART_LOOKUP)
local results = {}
local waiting = {}
local function unusable(link)
if not link then
return false
end
local itemID = C_Item.GetItemInfoInstant(link)
if not itemID then
return false
end
local result = results[itemID]
if result == nil then
result = Profiler.Call(PART_LOOKUP, tooltipUnusable, link)
results[itemID] = result
if result == nil then
waiting[itemID] = true
end
end
return result or false
end
local tints = ItemButtons.Overlays(function(icon)
return ItemButtons.Tint(icon, TINT)
end)
local function blizzardTinted(index)
local info = _G.C_MerchantFrame and _G.C_MerchantFrame.GetItemInfo
and _G.C_MerchantFrame.GetItemInfo(index)
return info and (info.isPurchasable == false or info.isUsable == false)
end
local walk = ItemButtons.Walk(module, function(icon, link, place, a)
if not link then
tints:Set(icon, false)
return
end
if place == "merchant" then
link = not blizzardTinted(a) and link
elseif place == "auction" then
link = a and "item:" .. a
elseif place == "loot" then
local locked = a and _G.GetLootSlotInfo and select(6, _G.GetLootSlotInfo(a))
link = not locked and link
end
tints:Set(icon, link and unusable(link))
end)
local function refresh()
walk:Refresh()
end
local forget
local function forgetUnusable()
for itemID, result in pairs(results) do
if result then
results[itemID] = nil
end
end
end
local refreshSoon = ns.Frames.Coalesce(function()
if forget then
forget = false
forgetUnusable()
end
if module.enabled then
refresh()
end
end, 0.5, module)
local function onPlayerChanged()
forget = true
refreshSoon()
end
local function onItemInfo(_, itemID)
if itemID and waiting[itemID] then
waiting[itemID] = nil
refreshSoon()
end
end
function module:OnEnable()
walk:Hook()
self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
self:On("PLAYER_LEVEL_UP", onPlayerChanged)
self:On("SKILL_LINES_CHANGED", onPlayerChanged)
self:On("LEARNED_SPELL_IN_SKILL_LINE", onPlayerChanged)
refresh()
end
function module:OnDisable()
walk:Stop()
forget = false
wipe(results)
wipe(waiting)
tints:HideAll()
end
function module:OnOptionChanged()
if self.enabled then
refresh()
end
end
