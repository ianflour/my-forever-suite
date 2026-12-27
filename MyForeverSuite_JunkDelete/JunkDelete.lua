local _, ns = ...
local _G, format, min, max, select = _G, string.format, math.min, math.max, select
local C_Container, C_Item, CreateFrame = C_Container, C_Item, CreateFrame
local GetNumLootItems, GetLootSlotType = GetNumLootItems, GetLootSlotType
local GetLootSlotLink, GetLootSlotInfo = GetLootSlotLink, GetLootSlotInfo
local GetCursorInfo, CursorHasItem, ClearCursor = GetCursorInfo, CursorHasItem, ClearCursor
local DeleteCursorItem, InCombatLockdown, GameTooltip = DeleteCursorItem, InCombatLockdown, GameTooltip
local L = ns.L
local module = ns.NewModule("JunkDelete", L.JUNKDELETE_DESC, {
enabled = false,
common = false,
confirm = true,
place = "corner",
onButton = false,
chat = true,
upTo = -1,
bound = false,
auction = false,
ignored = {},
})
module.perCharacter = { ignored = true }
module.title = L.JUNKDELETE_TITLE
module.presets = { developer = { enabled = true } }
module.category = "items"
module.added = "1.10.0"
module.quickToggle = "loot"
module.notice = {
{ text = L.JUNKDELETE_NOTICE, description = L.JUNKDELETE_NOTICE_DESC },
ns.Gamepad.LimitedNotice(),
}
module.options = {
{ key = "common", name = L.JUNKDELETE_COMMON, description = L.JUNKDELETE_COMMON_DESC },
{
key = "upTo", name = L.JUNKDELETE_UPTO, description = L.JUNKDELETE_UPTO_DESC, added = "1.11.0",
choices = {
{ -1, L.JUNKDELETE_UPTO_JUNK },
{ 1, _G.ITEM_QUALITY1_DESC or "Common" },
{ 2, _G.ITEM_QUALITY2_DESC or "Uncommon" },
{ 3, _G.ITEM_QUALITY3_DESC or "Rare" },
},
},
{ key = "bound", name = L.JUNKDELETE_BOUND, description = L.JUNKDELETE_BOUND_DESC, added = "1.11.0",
shown = function(db) return db.upTo >= 0 end },
{ key = "auction", name = L.JUNKDELETE_AUCTION, description = L.JUNKDELETE_AUCTION_DESC, added = "1.11.0" },
{ key = "confirm", name = L.JUNKDELETE_CONFIRM, description = L.JUNKDELETE_CONFIRM_DESC },
{
key = "place", name = L.JUNKDELETE_PLACE, description = L.JUNKDELETE_PLACE_DESC,
choices = {
{ "corner", L.JUNKDELETE_PLACE_CORNER },
{ "below", L.JUNKDELETE_PLACE_BELOW },
},
},
{
key = "onButton", name = L.JUNKDELETE_ONBUTTON, description = L.JUNKDELETE_ONBUTTON_DESC,
shown = function(db)
return db.place == "below"
end,
},
ns.ChatOption(L.JUNKDELETE_CHAT_DESC),
}
local MIN_WIDTH, MAX_WIDTH, LOOT_WIDTH, PADDING = 100, 320, 200, 40
local ART = "128-redbutton-delete"
local CORNER_SIZE = 24
local FIT, NUDGE_X, NUDGE_Y = 1.08, 3.6, 2.3
local function eligible(bag, slot, info)
local db = module.db
if not info or not info.itemID or db.ignored[info.itemID] or ns.ItemLocked(info.itemID) then
return false
end
if ns.Bags.IsJunk(bag, slot, info, db.common) then
return true
end
if db.upTo < 0 or info.isLocked or info.hasNoValue or not info.hyperlink
or (info.quality or 99) > db.upTo or (info.isBound and not db.bound) then
return false
end
local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
if quest and (quest.isQuestItem or quest.questID) then
return false
end
local inSet = C_Container.GetContainerItemEquipmentSetInfo
and C_Container.GetContainerItemEquipmentSetInfo(bag, slot)
return not inSet
end
module.internal = { eligible = eligible }
local function worth(link)
local vendor = ns.Prices.Vendor(link)
if not module.db.auction then
return vendor
end
local itemID = C_Item.GetItemInfoInstant(link)
local auction = itemID and ns.Prices.Auction(itemID)
if ns.IsNumber(auction) and auction > (vendor or 0) then
return auction
end
return vendor
end
local button
local corner
local target
-- The loot window the buttons sit on: ElvUI's own while its loot window replaces the game's.
local owner
local function lootFrame()
return owner or ns.UICompat.LootFrame()
end
-- The corner button sits by the game's close button: a window without one gets the button below.
local function placeBelow()
local loot = lootFrame()
return module.db.place == "below" or not (loot and loot.ClosePanelButton)
end
local function lootFits(index)
local link = GetLootSlotLink and GetLootSlotLink(index)
if not ns.IsText(link, true) then
return nil
end
local itemID = C_Item.GetItemInfoInstant(link)
local stack = itemID and (C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID)
or select(8, C_Item.GetItemInfo(link)))
if not (itemID and ns.IsNumber(stack) and stack > 0) then
return nil
end
local quantity = GetLootSlotInfo and select(3, GetLootSlotInfo(index))
if not (ns.IsNumber(quantity) and quantity > 0) then
quantity = 1
end
return ns.Bags.Room(itemID, stack) >= quantity
end
local function lootNeedsRoom()
local kind = Enum and Enum.LootSlotType and Enum.LootSlotType.Item
local count = GetNumLootItems()
if not (kind and ns.IsNumber(count)) then
return false
end
local full
for i = 1, count do
if GetLootSlotType(i) == kind then
local fits = lootFits(i)
if fits == nil then
if full == nil then
full = ns.Bags.FreeSlots() == 0
end
fits = not full
end
if not fits then
return true
end
end
end
return false
end
local function wanted()
local loot = lootFrame()
return module.enabled and loot ~= nil and loot:IsShown() and not InCombatLockdown()
and not ns.Gamepad.On() and lootNeedsRoom()
end
local function showTooltip(self)
if not target then
return
end
GameTooltip:SetOwner(self, "ANCHOR_TOP")
GameTooltip:SetText(target.name)
local quantity = GRAY_FONT_COLOR:WrapTextInColorCode(format(L.PRICE_QUANTITY, target.count))
GameTooltip:AddDoubleLine(format(L.PRICE_LINE, L.SELLPRICE_TITLE, quantity), ns.Money(target.value),
1, 1, 1, 1, 1, 1)
local green = GREEN_FONT_COLOR
GameTooltip:AddLine(L.JUNKDELETE_HINT, green.r, green.g, green.b)
GameTooltip:AddLine(L.JUNKDELETE_HINT_IGNORE, green.r, green.g, green.b)
GameTooltip:Show()
end
local highlightAtlas
local function placeHighlight(close, width, height)
local theirs = close.GetHighlightTexture and close:GetHighlightTexture()
local atlas = theirs and theirs.GetAtlas and theirs:GetAtlas()
if not ns.IsText(atlas, true) then
atlas = ns.Frames.FirstAtlas("redbutton-highlight-c60", "RedButton-Highlight")
end
if not atlas then
return
end
if atlas ~= highlightAtlas then
corner:SetHighlightAtlas(atlas, "ADD")
highlightAtlas = atlas
end
local highlight = corner:GetHighlightTexture()
if highlight then
highlight:ClearAllPoints()
highlight:SetSize(width, height)
highlight:SetPoint("TOP", corner, "TOP", 0, -NUDGE_Y)
end
end
local function placeCorner()
local loot = lootFrame()
local close = loot and loot.ClosePanelButton
if not (close and close:IsShown()) then
return
end
local art = close.GetNormalTexture and close:GetNormalTexture()
local shown = art and art:GetRight() and art or close
local scale, closeScale = loot:GetEffectiveScale(), close:GetEffectiveScale()
local right, top = loot:GetRight(), loot:GetTop()
local closeRight, closeTop = shown:GetRight(), shown:GetTop()
local width, height = shown:GetSize()
if not (scale and scale > 0 and closeScale and right and top and closeRight and closeTop
and width and width > 0 and height and height > 0) then
return
end
local ratio = closeScale / scale
corner:SetSize(width * ratio * FIT, height * ratio * FIT)
corner:ClearAllPoints()
corner:SetPoint("TOPLEFT", loot, "TOPLEFT", right - closeRight * ratio + NUDGE_X,
closeTop * ratio - top + NUDGE_Y)
placeHighlight(close, width * ratio, height * ratio)
end
local function refresh()
if not button then
return
end
target = nil
if wanted() then
local bag, slot, info, value = ns.Bags.CheapestJunk(worth, module.db.common, eligible)
if bag then
local name = C_Item.GetItemNameByID(info.itemID) or info.hyperlink
local color = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[info.quality]
if color and color.hex then
name = color.hex .. name .. "|r"
end
if info.iconFileID then
name = format("|T%s:0|t %s", info.iconFileID, name)
end
target = {
bag = bag, slot = slot, link = info.hyperlink, count = info.stackCount,
itemID = info.itemID, value = value, name = name,
}
local widest = MAX_WIDTH
if not placeBelow() then
widest = MIN_WIDTH
elseif module.db.onButton then
button:SetText(format(L.JUNKDELETE_BUTTON, name, ns.Money(value)))
else
button:SetText(L.JUNKDELETE_LABEL)
local lootWidth = lootFrame():GetWidth()
widest = ns.IsNumber(lootWidth) and lootWidth > MIN_WIDTH and lootWidth or LOOT_WIDTH
end
button:SetWidth(min(widest, max(MIN_WIDTH, button:GetTextWidth() + PADDING)))
end
end
local below = placeBelow()
button:SetShown(target ~= nil and below)
if target and not below then
placeCorner()
end
corner:SetShown(target ~= nil and not below)
local owner = GameTooltip:GetOwner()
if owner == button or owner == corner then
if target and owner:IsShown() then
showTooltip(owner)
else
GameTooltip:Hide()
end
end
end
local function destroy(want)
target = nil
if not module.enabled or InCombatLockdown() or CursorHasItem() then
refresh()
return
end
local info = C_Container.GetContainerItemInfo(want.bag, want.slot)
if not eligible(want.bag, want.slot, info) or info.hyperlink ~= want.link
or info.stackCount ~= want.count then
refresh()
return
end
C_Container.PickupContainerItem(want.bag, want.slot)
local kind, itemID = GetCursorInfo()
if kind ~= "item" or itemID ~= want.itemID then
ClearCursor()
refresh()
return
end
DeleteCursorItem()
if CursorHasItem() then
ClearCursor()
refresh()
return
end
button:Hide()
corner:Hide()
module:Print(format(L.JUNKDELETE_DELETED, want.link, ns.Money(want.value)))
end
local function onClick(_, mouse)
local want = target
if not want then
refresh()
return
end
if mouse == "RightButton" then
module.db.ignored[want.itemID] = true
module:Print(format(L.JUNKDELETE_IGNORED, want.link))
refresh()
return
end
if module.db.confirm then
ns.Confirm("JUNKDELETE_CONFIRM", L.JUNKDELETE_CONFIRM_TEXT, function()
destroy(want)
end, want.link)
return
end
destroy(want)
end
local function build()
local loot = lootFrame()
if button or not loot then
return
end
owner = loot
-- ElvUI shows its loot window from its own LOOT_OPENED handler, which may run after this one.
module:HookScript(loot, "OnShow", refresh)
button = ns.Frames.Button(loot, nil, MIN_WIDTH, onClick)
button:SetPoint("TOP", loot, "BOTTOM", 0, -4)
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:SetScript("OnClick", onClick)
button:SetScript("OnEnter", showTooltip)
button:SetScript("OnLeave", function()
GameTooltip:Hide()
end)
button:Hide()
corner = CreateFrame("Button", nil, loot)
local close = loot.ClosePanelButton
if close then
corner:SetFrameLevel(close:GetFrameLevel())
end
corner:SetSize(CORNER_SIZE, CORNER_SIZE)
corner:SetPoint("TOPLEFT", loot, "TOPLEFT", 2, 1)
local own = ns.Frames.HasAtlas(ART .. "-c60") and "-c60" or ""
corner:SetNormalAtlas(ART .. own)
corner:SetPushedAtlas(ART .. "-pressed" .. own)
corner:SetHighlightAtlas(ART .. "-highlight", "ADD")
corner:RegisterForClicks("LeftButtonUp", "RightButtonUp")
corner:SetScript("OnClick", onClick)
corner:SetScript("OnEnter", showTooltip)
corner:SetScript("OnLeave", function()
GameTooltip:Hide()
end)
corner:Hide()
end
local function onLoot()
build()
refresh()
end
function module:IsAvailable()
return DeleteCursorItem ~= nil and C_Container ~= nil and C_Container.PickupContainerItem ~= nil
and GetNumLootItems ~= nil
end
function module:OnOptionChanged()
refresh()
end
module.actions = {
{
name = L.JUNKDELETE_FORGET_NAME, button = L.JUNKDELETE_FORGET, description = L.JUNKDELETE_FORGET_DESC,
fn = function()
wipe(module.db.ignored)
refresh()
end,
},
}
function module:OnEnable()
self:On("LOOT_OPENED", onLoot)
self:On("LOOT_SLOT_CLEARED", refresh)
self:On("LOOT_SLOT_CHANGED", refresh)
self:On("LOOT_CLOSED", refresh)
self:On("BAG_UPDATE_DELAYED", refresh)
self:On("PLAYER_REGEN_DISABLED", function()
target = nil
if button then
button:Hide()
corner:Hide()
end
end)
self:On("PLAYER_REGEN_ENABLED", refresh)
onLoot()
end
function module:OnDisable()
target = nil
if button then
button:Hide()
corner:Hide()
end
end
