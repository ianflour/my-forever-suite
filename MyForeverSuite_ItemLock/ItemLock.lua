local _, ns = ...
local format, ipairs = string.format, ipairs
local CreateFrame, GameTooltip, IsAltKeyDown, IsControlKeyDown, IsShiftKeyDown =
CreateFrame, GameTooltip, IsAltKeyDown, IsControlKeyDown, IsShiftKeyDown
local C_Container, C_Item = C_Container, C_Item
local L = ns.L
local ItemButtons = ns.ItemButtons
local module = ns.NewModule("ItemLock", L.ITEMLOCK_DESC, {
enabled = false,
modifier = "alt",
chat = true,
locked = {},
})
module.title = L.ITEMLOCK_TITLE
module.category = "items"
module.perCharacter = { locked = true }
module.options = {
{
key = "modifier", name = L.ITEMLOCK_MODIFIER, description = L.ITEMLOCK_MODIFIER_DESC,
choices = {
{ "alt", L.ITEMLOCK_ALT }, { "ctrl", L.ITEMLOCK_CTRL }, { "altctrl", L.ITEMLOCK_ALTCTRL },
},
},
ns.ChatOption(L.ITEMLOCK_CHAT_DESC),
}
local LOCK_ICON = "Interface\\LFGFrame\\UI-LFG-ICON-LOCK"
local DELETE_POPUPS = { DELETE_ITEM = true, DELETE_GOOD_ITEM = true, DELETE_QUEST_ITEM = true,
DELETE_GOOD_QUEST_ITEM = true }
local function isLocked(itemID)
return itemID and module.db.locked[itemID] or false
end
local function itemAt(bag, slot)
return bag and slot and C_Container.GetContainerItemID(bag, slot)
end
local function modifierDown()
local m = module.db.modifier
if m == "ctrl" then
return IsControlKeyDown() and not IsAltKeyDown() and not IsShiftKeyDown()
elseif m == "altctrl" then
return IsAltKeyDown() and IsControlKeyDown() and not IsShiftKeyDown()
end
return IsAltKeyDown() and not IsControlKeyDown() and not IsShiftKeyDown()
end
-- Windows where a bag click hands the item away (sell, trade, mail, auction), and spell targeting.
local DANGER_FRAMES = { "MerchantFrame", "TradeFrame", "SendMailFrame", "AuctionHouseFrame" }
local function danger()
for _, name in ipairs(DANGER_FRAMES) do
local frame = _G[name]
if frame and frame.IsShown and frame:IsShown() then
return true
end
end
return (SpellIsTargeting and SpellIsTargeting()) or false
end
local shields = setmetatable({}, { __mode = "k" })
local function onShieldEnter(shield)
GameTooltip:SetOwner(shield, "ANCHOR_RIGHT")
if shield.bag and shield.slot then
GameTooltip:SetBagItem(shield.bag, shield.slot)
end
GameTooltip:AddLine(L.ITEMLOCK_LOCKED_LINE, 1, 0.3, 0.3)
GameTooltip:Show()
end
local function onShieldClick(shield)
local link = shield.bag and C_Container.GetContainerItemLink(shield.bag, shield.slot)
ns.Frames.ErrorMessage(format(L.ITEMLOCK_BLOCKED, ns.IsText(link, true) and link or ""))
end
local function shieldFor(button)
local shield = shields[button]
if not shield then
if InCombatLockdown() and button.IsProtected and button:IsProtected() then
return nil
end
shield = CreateFrame("Button", nil, button)
shield:SetAllPoints(button)
shield:SetFrameLevel(button:GetFrameLevel() + 5)
shield:RegisterForClicks("AnyUp", "AnyDown")
shield:SetScript("OnClick", onShieldClick)
shield:SetScript("OnEnter", onShieldEnter)
shield:SetScript("OnLeave", GameTooltip_Hide)
shield:RegisterForDrag("LeftButton")
shield:SetScript("OnDragStart", onShieldClick)
shield.lock = shield:CreateTexture(nil, "OVERLAY")
shield.lock:SetTexture(LOCK_ICON)
shield.lock:SetSize(14, 14)
shield.lock:SetPoint("TOPLEFT", 1, -1)
shield.button = button
shields[button] = shield
end
return shield
end
local function setShield(button, on, bag, slot)
if not button then
return
end
if not on then
local shield = shields[button]
if shield then
shield:Hide()
end
return
end
local shield = shieldFor(button)
if not shield then
return
end
shield.bag, shield.slot = bag, slot
shield:EnableMouse(danger())
shield:Show()
end
local walk = ItemButtons.Walk(module, function(icon, link, place, bag, slot)
local button = icon and icon:GetParent()
if place ~= "bags" then
return
end
local itemID = link and C_Item.GetItemInfoInstant(link)
setShield(button, isLocked(itemID), bag, slot)
end, { places = { "bags" }, shows = function() return true end })
local function refresh()
walk:Refresh()
end
local function onDanger()
local on = danger()
for _, shield in pairs(shields) do
if shield:IsShown() then
shield:EnableMouse(on)
end
end
end
local onDangerSoon = ns.Frames.Coalesce(onDanger, 0.05, module)
local DANGER_EVENTS = { "MERCHANT_SHOW", "MERCHANT_CLOSED", "TRADE_SHOW", "TRADE_CLOSED", "MAIL_SHOW", "MAIL_CLOSED",
"AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }
module.internal = { danger = function() return danger() end }
local function toggle(bag, slot)
local itemID = itemAt(bag, slot)
if not itemID then
return
end
local locked = module.db.locked
locked[itemID] = not locked[itemID] or nil
local link = C_Container.GetContainerItemLink(bag, slot)
module:Print(format(locked[itemID] and L.ITEMLOCK_NOW_LOCKED or L.ITEMLOCK_NOW_UNLOCKED,
ns.IsText(link, true) and link or tostring(itemID)))
refresh()
end
local hookedButtons = setmetatable({}, { __mode = "k" })
local function onItemClick(button, mouse)
if not module.enabled or mouse ~= "RightButton" or not modifierDown() then
return
end
local bag = button.GetBagID and button:GetBagID() or (button:GetParent() and button:GetParent():GetID())
toggle(bag, button:GetID())
end
local function hookButton(button)
if button and not hookedButtons[button] and button.HookScript then
hookedButtons[button] = true
button:HookScript("OnClick", onItemClick)
end
end
local function hookAll()
for _, frame in ipairs(ItemButtons.Frames()) do
ItemButtons.EachBagButton(frame, hookButton)
end
ItemButtons.EachAddonBagButton(function(button, _, _, _, bank)
if not bank then
hookButton(button)
end
end)
end
local hookSoon = ns.Frames.Coalesce(hookAll, 0.1, module)
local function onPopup(which)
if not (module.enabled and DELETE_POPUPS[which]) then
return
end
local kind, itemID = GetCursorInfo()
if kind == "item" and isLocked(itemID) then
StaticPopup_Hide(which)
ClearCursor()
ns.Frames.ErrorMessage(format(L.ITEMLOCK_BLOCKED, select(2, C_Item.GetItemInfo(itemID)) or ""))
end
end
local popupHooked
function module:OnEnable()
walk:Hook()
-- Closing events fire before the window hides: look again a moment later.
for _, event in ipairs(DANGER_EVENTS) do
self:On(event, onDangerSoon)
end
if _G.SendMailFrame then
self:HookScript(_G.SendMailFrame, "OnShow", onDangerSoon)
self:HookScript(_G.SendMailFrame, "OnHide", onDangerSoon)
end
self:On("CURRENT_SPELL_CAST_CHANGED", onDanger)
self:On("BAG_UPDATE_DELAYED", hookSoon)
ItemButtons.HookAddonBags(self, hookSoon)
for _, frame in ipairs(ItemButtons.Frames()) do
self:HookScript(frame, "OnShow", hookSoon)
end
if not popupHooked and StaticPopup_Show then
popupHooked = true
hooksecurefunc("StaticPopup_Show", onPopup)
end
hookSoon()
refresh()
end
function module:OnDisable()
walk:Stop()
for _, shield in pairs(shields) do
shield:Hide()
end
end
function module:OnOptionChanged()
refresh()
end
module.actions = {
{
name = L.ITEMLOCK_CLEAR, button = L.ITEMLOCK_CLEAR_BUTTON, description = L.ITEMLOCK_CLEAR_DESC,
fn = function()
wipe(module.db.locked)
refresh()
end,
},
}
