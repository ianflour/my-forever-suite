local _, ns = ...
local type, hooksecurefunc, CreateFrame = type, hooksecurefunc, CreateFrame
local L = ns.L
local _G = _G
local module = ns.NewModule("WideVendor", L.WIDEVENDOR_DESC, {
enabled = false,
})
module.title = L.WIDEVENDOR_TITLE
module.category = "interface"
module.added = "1.10.0"
module.notice = {
{ text = L.WIDEVENDOR_NOTICE, description = L.WIDEVENDOR_NOTICE_DESC },
{ text = L.WIDEVENDOR_CONTROLLER, description = L.WIDEVENDOR_CONTROLLER_DESC, shown = ns.Gamepad.On },
}
local PER_PAGE = 20
local ITEM_WIDTH, GAP = 153, 12
local WIDER = 2 * (ITEM_WIDTH + GAP)
function module:IsAvailable()
return _G.MerchantFrame and _G.MerchantItem12 and _G.MerchantNextPageButton
and type(_G.MERCHANT_ITEMS_PER_PAGE) == "number"
and _G.MerchantFrame_UpdateMerchantInfo and _G.MerchantFrame_UpdateBuybackInfo and true or false
end
local applied = false
local blizzardPerPage, blizzardWidth
local hooked = false
local function item(i)
return _G["MerchantItem" .. i]
end
local function makeItems()
for i = 13, PER_PAGE do
if not item(i) then
CreateFrame("Frame", "MerchantItem" .. i, MerchantFrame, "MerchantItemTemplate")
end
end
end
local function place(i, anchor, relativePoint, x, y)
local frame = item(i)
frame:ClearAllPoints()
frame:SetPoint("TOPLEFT", anchor, relativePoint, x, y)
end
local function layoutMerchant()
if not applied then
return
end
place(7, item(5), "BOTTOMLEFT", 0, -8)
place(11, item(2), "TOPRIGHT", GAP, 0)
for i = 12, PER_PAGE do
if i % 2 == 0 then
place(i, item(i - 1), "TOPRIGHT", GAP, 0)
else
place(i, item(i - 2), "BOTTOMLEFT", 0, -8)
end
end
for i = 11, PER_PAGE do
item(i):Show()
end
end
local function layoutBuyback()
if not applied then
return
end
place(7, item(2), "TOPRIGHT", GAP, 0)
place(11, item(9), "BOTTOMLEFT", 0, -15)
place(12, item(11), "TOPRIGHT", GAP, 0)
for i = 13, PER_PAGE do
item(i):Hide()
end
end
local function restore()
place(7, item(5), "BOTTOMLEFT", 0, -8)
place(11, item(9), "BOTTOMLEFT", 0, -15)
place(12, item(11), "TOPRIGHT", GAP, 0)
item(11):Hide()
item(12):Hide()
for i = 13, PER_PAGE do
if item(i) then
item(i):Hide()
end
end
local button = _G.MerchantNextPageButton
button:ClearAllPoints()
button:SetPoint("CENTER", MerchantFrame, "BOTTOMLEFT", 310, 96)
end
local function apply(wide)
if wide == applied then
return
end
if wide then
blizzardPerPage = blizzardPerPage or MERCHANT_ITEMS_PER_PAGE
blizzardWidth = blizzardWidth or MerchantFrame:GetWidth()
makeItems()
MERCHANT_ITEMS_PER_PAGE = PER_PAGE
MerchantFrame:SetWidth(blizzardWidth + WIDER)
local button = _G.MerchantNextPageButton
button:ClearAllPoints()
button:SetPoint("CENTER", MerchantFrame, "BOTTOMRIGHT", -26, 96)
applied = true
else
MERCHANT_ITEMS_PER_PAGE = blizzardPerPage
MerchantFrame:SetWidth(blizzardWidth)
applied = false
restore()
end
end
local function sync()
if MerchantFrame:IsShown() then
return
end
apply(module.enabled and not ns.Gamepad.On())
end
function module:OnEnable()
if not hooked then
hooked = true
hooksecurefunc("MerchantFrame_UpdateMerchantInfo", layoutMerchant)
hooksecurefunc("MerchantFrame_UpdateBuybackInfo", layoutBuyback)
MerchantFrame:HookScript("OnHide", sync)
end
sync()
end
function module:OnDisable()
sync()
end
