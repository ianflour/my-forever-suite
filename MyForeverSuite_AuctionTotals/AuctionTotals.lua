local _, ns = ...
local L = ns.L
local C_AuctionHouse, Enum, CreateFrame, format = C_AuctionHouse, Enum, CreateFrame, format
local ADDON = "Blizzard_AuctionHouseUI"
local GAP = 12
local module = ns.NewModule("AuctionTotals", L.AUCTIONTOTALS_DESC, {
enabled = false,
})
module.title = L.AUCTIONTOTALS_TITLE
-- Loaded only once you get there: see Packs.lua.
module.loadWhen = "auction"
module.category = "items"
module.added = "1.9.0"
function module:IsAvailable()
return C_AuctionHouse and C_AuctionHouse.GetNumOwnedAuctions and C_AuctionHouse.GetOwnedAuctionInfo
and true or false
end
local holder, label
local function totals()
local soldStatus = Enum.AuctionStatus and Enum.AuctionStatus.Sold
local listed, sold = 0, 0
for index = 1, C_AuctionHouse.GetNumOwnedAuctions() do
local info = C_AuctionHouse.GetOwnedAuctionInfo(index)
if info then
local price = info.buyoutAmount or info.bidAmount or 0
if soldStatus and info.status == soldStatus then
sold = sold + price
else
listed = listed + price * (info.quantity or 1)
end
end
end
return listed, sold
end
local function refresh()
if not label then
return
end
local listed, sold = totals()
local white = HIGHLIGHT_FONT_COLOR
local text = format(L.AUCTIONTOTALS_FORMAT,
white:WrapTextInColorCode(ns.Money(listed)), white:WrapTextInColorCode(ns.Money(sold)))
local full = C_AuctionHouse.HasFullOwnedAuctionResults
if full and not full() then
text = format(L.AUCTIONTOTALS_PARTIAL, text)
end
label:SetText(text)
end
local function build()
local frame = _G.AuctionHouseFrame
local auctions = frame and frame.AuctionsFrame
local button = auctions and auctions.CancelAuctionButton
if holder or not button then
return
end
holder = CreateFrame("Frame", nil, button)
holder:SetSize(1, 1)
holder:SetPoint("RIGHT", button, "LEFT", -GAP, 0)
label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
label:SetPoint("RIGHT")
-- the money frame sits at the bottom left of the Auction House: stop well short of it and end in "..."
label:SetWidth(360)
label:SetJustifyH("RIGHT")
label:SetWordWrap(false)
end
local function onLoaded()
build()
if holder then
holder:Show()
refresh()
end
end
function module:OnEnable()
self:On("OWNED_AUCTIONS_UPDATED", refresh)
ns.AddOns.WhenLoaded(ADDON, onLoaded)
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, onLoaded)
if holder then
holder:Hide()
end
end
