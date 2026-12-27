local _, ns = ...
local C_Container = C_Container
local CreateFrame, InCombatLockdown, IsModifierKeyDown = CreateFrame, InCombatLockdown, IsModifierKeyDown
local GameTooltip, UIParent = GameTooltip, UIParent
local pairs, setmetatable, _G = pairs, setmetatable, _G
local tremove = table.remove
local BagClicks = {}
ns.BagClicks = BagClicks
local function busy()
local frames = { _G.MerchantFrame, _G.BankFrame, _G.SendMailFrame, _G.TradeFrame, _G.AuctionHouseFrame,
_G.GuildBankFrame }
for i = 1, 6 do
if frames[i] and frames[i]:IsShown() then
return true
end
end
return ns.BagAddons.BankShown()
end
local ABOVE = { BACKGROUND = "LOW", LOW = "MEDIUM", MEDIUM = "HIGH", HIGH = "DIALOG", DIALOG = "FULLSCREEN",
FULLSCREEN = "FULLSCREEN_DIALOG" }
local info = {}
local function onPreClick(self, mouseButton, down)
local data = info[self]
local handled = false
if not InCombatLockdown() then
self:SetAttribute("type2", nil)
local button = data.button
local moved = button.GetBagID and (button:GetBagID() ~= data.bag or button:GetID() ~= data.slot)
if moved then
data.set:Refresh()
elseif mouseButton == "RightButton" and not IsModifierKeyDown() and not busy() then
handled = data.set.click(self, data.value, data.bag, data.slot, down) and true or false
end
end
data.handled = handled
end
local function onPostClick(self, mouseButton, down)
local data = info[self]
if not down and not data.handled then
data.button:Click(mouseButton)
end
end
local function onDrag(self)
local data = info[self]
C_Container.PickupContainerItem(data.bag, data.slot)
end
local function onEnter(self)
local data = info[self]
GameTooltip:SetOwner(self, "ANCHOR_NONE")
if ContainerFrameItemButton_CalculateItemTooltipAnchors then
ContainerFrameItemButton_CalculateItemTooltipAnchors(self, GameTooltip)
else
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
end
GameTooltip:SetBagItem(data.bag, data.slot)
GameTooltip:Show()
end
local function onLeave(self)
if GameTooltip:IsOwned(self) then
GameTooltip:Hide()
end
end
local function newOverlay(set)
local overlay = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
overlay:RegisterForClicks("AnyUp", "AnyDown")
overlay:RegisterForDrag("LeftButton")
overlay:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
overlay:SetScript("PreClick", onPreClick)
overlay:SetScript("PostClick", onPostClick)
overlay:SetScript("OnDragStart", onDrag)
overlay:SetScript("OnReceiveDrag", onDrag)
overlay:SetScript("OnEnter", onEnter)
overlay:SetScript("OnLeave", onLeave)
info[overlay] = { set = set }
return overlay
end
local Set = {}
Set.__index = Set
function Set:Clear()
if InCombatLockdown() then
ns.AfterCombat(self.clear)
return
end
local active, spare = self.active, self.spare
for i = #active, 1, -1 do
local overlay = active[i]
overlay:Hide()
overlay:ClearAllPoints()
active[i] = nil
spare[#spare + 1] = overlay
end
end
function Set:Place(button, bag, slot, value)
local overlay = tremove(self.spare) or newOverlay(self)
local data = info[overlay]
data.bag, data.slot, data.button, data.value, data.handled = bag, slot, button, value, false
overlay:SetFrameStrata(ABOVE[button:GetFrameStrata()] or "DIALOG")
overlay:SetAllPoints(button)
overlay:Show()
self.active[#self.active + 1] = overlay
end
function Set:Update()
if InCombatLockdown() then
return
end
self:Clear()
if not self.module.enabled or (self.wanted and not self.wanted()) then
return
end
if ns.Gamepad.On() then
return
end
local match = self.match
for _, frame in pairs(ns.ItemButtons.Frames()) do
if frame:IsVisible() and frame:GetEffectiveAlpha() > 0 and frame.EnumerateValidItems then
for _, button in frame:EnumerateValidItems() do
-- Bag replacements can leave holes in the list.
if button and button.IsVisible and button.GetBagID and button:IsVisible() then
local bag, slot = button:GetBagID(), button:GetID()
local itemID = C_Container.GetContainerItemID(bag, slot)
local value = itemID and match(itemID, bag, slot)
if value then
self:Place(button, bag, slot, value)
end
end
end
end
end
ns.BagAddons.EachButton(function(button, bag, slot, bank)
local itemID = not bank and C_Container.GetContainerItemID(bag, slot)
local value = itemID and match(itemID, bag, slot)
if value then
self:Place(button, bag, slot, value)
end
end)
end
function Set:Refresh()
self.refresh()
end
function Set:Enable()
local module, refresh = self.module, self.refresh
for _, frame in pairs(ns.ItemButtons.Frames()) do
module:Hook(frame, "UpdateItems", refresh)
module:HookScript(frame, "OnShow", refresh)
module:HookScript(frame, "OnHide", refresh)
end
ns.BagAddons.Watch(module, refresh)
module:On("BAG_UPDATE_DELAYED", refresh)
module:On("PLAYER_REGEN_ENABLED", refresh)
module:On("PLAYER_REGEN_DISABLED", self.clear)
refresh()
end
function Set:Disable()
ns.AfterCombat(self.clear)
end
function BagClicks.New(module, match, click, wanted)
local set = setmetatable({ module = module, match = match, click = click, wanted = wanted,
active = {}, spare = {} }, Set)
set.refresh = ns.Frames.Coalesce(function()
set:Update()
end, nil, set.module)
set.clear = function()
set:Clear()
end
return set
end
function BagClicks.IsAvailable()
return C_Container and C_Container.GetContainerItemID and C_Container.PickupContainerItem
and _G.ContainerFrame1 and true or false
end
