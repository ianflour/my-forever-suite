local _, ns = ...
local _G, ipairs, pairs, type, setmetatable, floor = _G, ipairs, pairs, type, setmetatable, math.floor
local C_TooltipInfo = C_TooltipInfo
local ItemButtons = {}
ns.ItemButtons = ItemButtons
local function weak()
return setmetatable({}, { __mode = "k" })
end
local L = ns.L
ItemButtons.CORNERS = {
{ "TOPLEFT", L.ICONMARK_CORNER_TOPLEFT },
{ "TOPRIGHT", L.ICONMARK_CORNER_TOPRIGHT },
{ "BOTTOMLEFT", L.ICONMARK_CORNER_BOTTOMLEFT },
{ "BOTTOMRIGHT", L.ICONMARK_CORNER_BOTTOMRIGHT },
}
local function withExtra(option, extra)
for key, value in pairs(extra or {}) do
option[key] = value
end
return option
end
function ItemButtons.CornerOption(description, section, extra)
return withExtra({
key = "corner", name = L.ICONMARK_CORNER, description = description, section = section,
choices = ItemButtons.CORNERS,
}, extra)
end
function ItemButtons.SizeOption(name, description, section, extra)
return withExtra({
key = "size", name = name, description = description, section = section,
min = 8, max = 32, step = 2, format = L.ICONMARK_PIXELS,
}, extra)
end
function ItemButtons.PaddingOption(section, extra)
return withExtra({
key = "padding", name = L.ICONMARK_PADDING, description = L.ICONMARK_PADDING_DESC,
section = section, min = 0, max = 10, step = 1, format = L.ICONMARK_PIXELS,
}, extra)
end
local PLACE_NAMES = {
bags = L.ICONMARK_PLACE_BAGS,
bank = L.ICONMARK_PLACE_BANK,
merchant = L.ICONMARK_PLACE_MERCHANT,
auction = L.ICONMARK_PLACE_AUCTION,
loot = L.ICONMARK_PLACE_LOOT,
mail = L.ICONMARK_PLACE_MAIL,
quests = L.ICONMARK_PLACE_QUESTS,
}
function ItemButtons.PlaceOption(place, description, extra)
return withExtra({
key = place, name = PLACE_NAMES[place], description = description,
section = L.ICONMARK_SECTION_SHOW,
}, extra)
end
ItemButtons.BAG_ICON = 37
function ItemButtons.MarkSize(icon, size, reference)
local width = icon and icon.GetWidth and icon:GetWidth()
if ns.IsNumber(width) and width > 0 then
return floor(size * width / (reference or ItemButtons.BAG_ICON) + 0.5)
end
return size
end
function ItemButtons.PlaceInCorner(mark, icon, corner, padding)
padding = padding or 0
local x = corner:find("LEFT") and padding or -padding
local y = corner:find("TOP") and -padding or padding
mark:ClearAllPoints()
mark:SetPoint(corner, icon, corner, x, y)
end
function ItemButtons.PlaceMark(mark, icon, db, reference)
local size = ItemButtons.MarkSize(icon, db.size, reference)
mark:SetSize(size, size)
ItemButtons.PlaceInCorner(mark, icon, db.corner, db.padding)
end
local bagFrames
function ItemButtons.Frames()
if not bagFrames then
bagFrames = { _G.ContainerFrameCombinedBags }
for i = 1, _G.NUM_CONTAINER_FRAMES or 13 do
bagFrames[#bagFrames + 1] = _G["ContainerFrame" .. i]
end
end
return bagFrames
end
function ItemButtons.ButtonIcon(button)
local icon = button.icon or button.Icon
if not icon and button.GetName then
local name = button:GetName()
icon = name and _G[name .. "IconTexture"]
end
return icon
end
function ItemButtons.EachBagButton(frame, fn)
if not frame.EnumerateValidItems then
return
end
-- While the combined bag is being rebuilt (shownSlots = 0) it hands out empty entries: skip them.
for _, button in frame:EnumerateValidItems() do
if button then
local parent = button.GetParent and button:GetParent()
local bag = button.GetBagID and button:GetBagID() or (parent and parent:GetID())
if bag then
fn(button, button.icon or button.Icon, bag, button:GetID())
end
end
end
end
function ItemButtons.HookBags(module, update)
for _, frame in ipairs(ItemButtons.Frames()) do
module:Hook(frame, "UpdateItems", update)
end
end
function ItemButtons.EachOpenBag(update)
for _, frame in ipairs(ItemButtons.Frames()) do
if frame:IsShown() then
update(frame)
end
end
end
function ItemButtons.EachAddonBagButton(fn)
ns.BagAddons.EachButton(function(button, bag, slot, bank, art)
fn(button, ItemButtons.ButtonIcon(art or button), bag, slot, bank)
end)
end
local addonBagUpdates = weak()
function ItemButtons.HookAddonBags(module, update)
local coalesced = addonBagUpdates[update]
if not coalesced then
coalesced = ns.Frames.Coalesce(update, nil, module)
addonBagUpdates[update] = coalesced
end
ns.BagAddons.Watch(module, coalesced)
end
function ItemButtons.EachBankButton(fn)
local panel = _G.BankPanel
if not (panel and panel.EnumerateValidItems) then
return
end
for button in panel:EnumerateValidItems() do
local tab, slot
if button.GetBankTabID and button.GetContainerSlotID then
tab, slot = button:GetBankTabID(), button:GetContainerSlotID()
end
fn(button.icon, tab, slot)
end
end
function ItemButtons.HookBank(module, update)
module:Hook(_G.BankPanel, "RefreshAllItemsForSelectedTab", update)
module:Hook(_G.BankPanel, "GenerateItemSlotsForSelectedTab", update)
end
function ItemButtons.MerchantIcon(i)
local button = _G["MerchantItem" .. i .. "ItemButton"]
return button and (button.icon or _G["MerchantItem" .. i .. "ItemButtonIconTexture"])
end
function ItemButtons.EachMerchantItem(fn)
local frame = _G.MerchantFrame
if not (frame and _G.GetMerchantItemLink) then
return
end
local perPage = _G.MERCHANT_ITEMS_PER_PAGE or 10
for i = 1, perPage do
fn(ItemButtons.MerchantIcon(i), ((frame.page or 1) - 1) * perPage + i)
end
end
function ItemButtons.MerchantShown()
local frame = _G.MerchantFrame
return frame and frame:IsShown() and (frame.selectedTab or 1) == 1 or false
end
local clearers = weak()
function ItemButtons.HookMerchant(module, update, clear)
module:Hook("MerchantFrame_UpdateMerchantInfo", update)
local clearAll = clearers[clear]
if not clearAll then
clearAll = function()
ItemButtons.EachMerchantItem(clear)
end
clearers[clear] = clearAll
end
module:Hook("MerchantFrame_UpdateBuybackInfo", clearAll)
end
local function browseList()
local frame = _G.AuctionHouseFrame
local results = frame and frame.BrowseResultsFrame
return results and results.ItemList and results.ItemList.ScrollBox
end
function ItemButtons.EachAuctionRow(fn)
local frame = _G.AuctionHouseFrame
local box = frame and frame:IsShown() and browseList()
if not (box and box.ScrollTarget) then
return
end
for _, row in ipairs({ box.ScrollTarget:GetChildren() }) do
local itemKey = row.rowData and row.rowData.itemKey
local cell = row.cells and row.cells[2]
if itemKey and cell and cell.Icon then
local id, suffix = itemKey.itemID, itemKey.itemSuffix
local link = id and "item:" .. id
if link and type(suffix) == "number" and suffix ~= 0 then
link = link .. "::::::" .. suffix
end
fn(cell.Icon, id, link)
end
end
end
local auctionHooks = {}
function ItemButtons.HookAuction(module, update)
local hook = auctionHooks[update]
if not hook then
hook = function()
local box = browseList()
if box and type(box.Update) == "function" then
module:Hook(box, "Update", update)
update()
end
end
auctionHooks[update] = hook
end
ns.AddOns.WhenLoaded("Blizzard_AuctionHouseUI", hook)
end
function ItemButtons.CancelAuction(update)
local hook = auctionHooks[update]
if hook then
ns.AddOns.Cancel("Blizzard_AuctionHouseUI", hook)
end
end
local function lootSlot(frame, elementData, fn)
local item = frame.Item
local icon = item and (item.icon or item.Icon)
local slot = elementData and elementData.slotIndex
if type(slot) ~= "number" then
fn(icon, nil, nil)
return
end
fn(icon, slot, _G.GetLootSlotLink and _G.GetLootSlotLink(slot))
end
local lootHooked = {}
local lootHooks = {}
function ItemButtons.HookLoot(module, fn)
local hook = lootHooks[fn]
if not hook then
hook = function()
local box = _G.LootFrame and _G.LootFrame.ScrollBox
if lootHooked[fn] or not (box and _G.ScrollUtil and _G.ScrollUtil.AddAcquiredFrameCallback) then
return
end
lootHooked[fn] = true
_G.ScrollUtil.AddAcquiredFrameCallback(box, function(_, frame, elementData)
if module.enabled then
lootSlot(frame, elementData, fn)
end
end, module, false)
if module.enabled then
ItemButtons.EachLootSlot(fn)
end
end
lootHooks[fn] = hook
end
hook()
module:On("LOOT_OPENED", hook)
end
function ItemButtons.EachLootSlot(fn)
local loot = _G.LootFrame
local box = loot and loot.ScrollBox
if loot and loot:IsShown() and box and box.ForEachFrame then
box:ForEachFrame(function(frame, elementData)
lootSlot(frame, elementData, fn)
end)
end
end
local ROLL_FRAMES = _G.NUM_GROUP_LOOT_FRAMES or 4
local function roll(frame, fn)
local icon = frame.IconFrame and frame.IconFrame.Icon
local rollID = frame.rollID
fn(icon, rollID and _G.GetLootRollItemLink and _G.GetLootRollItemLink(rollID))
end
local padRefreshHooks = weak()
function ItemButtons.EachPadRoll(fn)
local list = _G.GamepadGroupLootRollFrame
local box = list and list:IsShown() and list.ScrollBox
if box and box.ForEachFrame then
box:ForEachFrame(function(card)
fn(card)
end)
end
end
function ItemButtons.HookPadRolls(module, fn)
local list = _G.GamepadGroupLootRollFrame
if not (list and list.DoFullRefresh) then
return
end
local hook = padRefreshHooks[fn]
if not hook then
hook = function()
C_Timer.After(0, function()
if module.enabled then
fn()
end
end)
end
padRefreshHooks[fn] = hook
end
module:Hook(list, "DoFullRefresh", hook)
end
local rollHooks = weak()
local padHooks = weak()
local rollOwners = {}
function ItemButtons.HookRolls(module, fn)
local onShow = rollHooks[fn]
if not onShow then
onShow = function(frame)
roll(frame, fn)
end
rollHooks[fn] = onShow
end
rollOwners[fn] = module
for i = 1, ROLL_FRAMES do
module:HookScript(_G["GroupLootFrame" .. i], "OnShow", onShow)
end
local onPad = padHooks[fn]
if not onPad then
onPad = function()
ItemButtons.EachPadRoll(onShow)
end
padHooks[fn] = onPad
end
ItemButtons.HookPadRolls(module, onPad)
end
function ItemButtons.MarkExampleRoll(icon, link)
for fn, module in pairs(rollOwners) do
if module.enabled then
ns.Call(fn, icon, link)
end
end
end
function ItemButtons.EachRoll(fn)
for i = 1, ROLL_FRAMES do
local frame = _G["GroupLootFrame" .. i]
if frame and frame:IsShown() then
roll(frame, fn)
end
end
ItemButtons.EachPadRoll(function(card)
roll(card, fn)
end)
end
function ItemButtons.RewardIcon(button)
return button.Icon or button.icon or button
end
function ItemButtons.EachRewardChoice(rewardsFrame, fn, overlays)
local info = _G.QuestInfoFrame
local buttons = rewardsFrame and rewardsFrame.RewardButtons
if not (info and type(buttons) == "table") then
return false
end
local questLog = info.questLog
for _, button in ipairs(buttons) do
if overlays then
overlays:Set(button, false)
end
local object = button.objectType
if button:IsShown() and button.type == "choice" and (object == nil or object == "item") then
local index = button:GetID()
local link
if questLog then
link = _G.GetQuestLogItemLink and _G.GetQuestLogItemLink("choice", index)
else
link = _G.GetQuestItemLink and _G.GetQuestItemLink("choice", index)
end
fn(button, index, link, questLog)
end
end
return true
end
local Overlays = {}
Overlays.__index = Overlays
function Overlays:Set(key, on)
if not key then
return nil
end
local texture = self.made[key]
if not on then
if texture then
texture:Hide()
end
return nil
end
if not texture then
texture = self.make(key)
self.made[key] = texture
end
texture:Show()
return texture
end
function Overlays:HideAll()
for _, texture in pairs(self.made) do
texture:Hide()
end
end
function ItemButtons.Overlays(make)
return setmetatable({ make = make, made = weak() }, Overlays)
end
function ItemButtons.Tint(icon, color)
local layer, sublevel = icon:GetDrawLayer()
sublevel = sublevel or 0
local tint = icon:GetParent():CreateTexture(nil, layer, nil, sublevel < 7 and sublevel + 1 or 7)
tint:SetColorTexture(color[1], color[2], color[3])
tint:SetBlendMode("MOD")
tint:SetAllPoints(icon)
return tint
end
local PLACES = { "bags", "bank", "merchant", "auction", "loot" }
function ItemButtons.Walk(module, mark, opts)
local has = {}
for _, place in ipairs(opts and opts.places or PLACES) do
has[place] = true
end
local shows = opts and opts.shows or function(place)
return module.db[place]
end
local function updateBag(frame)
local on, linkOf = shows("bags"), _G.C_Container.GetContainerItemLink
ItemButtons.EachBagButton(frame, function(_, icon, bag, slot)
mark(icon, on and linkOf(bag, slot), "bags", bag, slot)
end)
end
local function updateBank()
local on, linkOf = shows("bank"), _G.C_Container.GetContainerItemLink
ItemButtons.EachBankButton(function(icon, tab, slot)
mark(icon, on and tab and linkOf(tab, slot), "bank", tab, slot)
end)
end
local function updateAddonBags()
local bags, bank, linkOf = shows("bags"), shows("bank"), _G.C_Container.GetContainerItemLink
if opts and opts.addonBags and not opts.addonBags() then
bags, bank = false, false
end
ItemButtons.EachAddonBagButton(function(_, icon, bag, slot, inBank)
local place = inBank and "bank" or "bags"
if has[place] then
local on = inBank and bank or bags
mark(icon, on and linkOf(bag, slot), place, bag, slot)
end
end)
end
local function updateMerchant()
local on = shows("merchant")
ItemButtons.EachMerchantItem(function(icon, index)
mark(icon, on and _G.GetMerchantItemLink(index), "merchant", index)
end)
end
local function clearMerchant(icon)
mark(icon, false, "merchant")
end
local function updateAuction()
local on = shows("auction")
ItemButtons.EachAuctionRow(function(icon, itemID, link)
mark(icon, on and link, "auction", itemID)
end)
end
local function markLoot(icon, slot, link)
mark(icon, shows("loot") and link, "loot", slot)
end
local function markRoll(icon, link)
mark(icon, shows("loot") and link, "loot")
end
local walk = {}
function walk:Hook()
if has.merchant then
ItemButtons.HookMerchant(module, updateMerchant, clearMerchant)
end
if has.bags then
ItemButtons.HookBags(module, updateBag)
end
if has.bank then
ItemButtons.HookBank(module, updateBank)
end
if has.bags or has.bank then
ItemButtons.HookAddonBags(module, updateAddonBags)
end
if has.loot then
ItemButtons.HookLoot(module, markLoot)
ItemButtons.HookRolls(module, markRoll)
end
if has.auction then
ItemButtons.HookAuction(module, updateAuction)
end
end
function walk:Refresh()
if has.bags then
ItemButtons.EachOpenBag(updateBag)
end
local bank = _G.BankFrame
if has.bank and bank and bank:IsShown() then
updateBank()
end
if has.bags or has.bank then
updateAddonBags()
end
if has.merchant and ItemButtons.MerchantShown() then
updateMerchant()
end
if has.auction then
updateAuction()
end
if has.loot then
ItemButtons.EachLootSlot(markLoot)
ItemButtons.EachRoll(markRoll)
end
end
function walk:Stop()
ItemButtons.CancelAuction(updateAuction)
end
return walk
end
function ItemButtons.TooltipLines(link)
local data = C_TooltipInfo and C_TooltipInfo.GetHyperlink(link)
local lines = data and ns.IsReadable(data) and data.lines
if type(lines) ~= "table" or #lines == 0 then
return nil
end
return lines
end
local function isRed(color)
if not (color and ns.IsReadable(color)) then
return false
end
local r, g, b = color.r, color.g, color.b
if not (ns.IsNumber(r) and type(g) == "number" and type(b) == "number") then
return false
end
local red = _G.RED_FONT_COLOR
local rr, rg, rb = red and red.r or 1, red and red.g or 0.125, red and red.b or 0.125
return r > rr - 0.05 and g < rg + 0.05 and b < rb + 0.05
end
function ItemButtons.IsRedLine(line)
if not ns.IsReadable(line) then
return false
end
return isRed(line.leftColor) or (line.rightText ~= nil and isRed(line.rightColor))
end
