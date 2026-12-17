local _, ns = ...
local ipairs, pairs, format, time, floor = ipairs, pairs, string.format, time, math.floor
local C_AuctionHouse, GetTime = C_AuctionHouse, GetTime
local CreateFrame, pcall = CreateFrame, pcall
local wipe = wipe
local L = ns.L
local auction = ns.modules.ItemTooltips.internal.auction
local module = auction.part
local house = auction.House
local packPrice, unpackPrice = ns.Prices.Pack, ns.Prices.Unpack
local SCAN_ATLAS = "UI-RefreshButton"
local indicator
local hideTimer = ns.Frames.Timer(module)
local function titleLevel(parent)
local title = parent.TitleContainer
return (title or parent):GetFrameLevel() + (title and 1 or 500)
end
local scanButton
local startScan
local function onButtonEnter(self)
local GameTooltip = _G.GameTooltip
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.AUCTIONPRICES_SCAN_BUTTON)
local scannedAt = house().scannedAt
local text = scannedAt > 0 and format(L.AUCTIONPRICES_AGE, floor((time() - scannedAt) / 60))
or L.AUCTIONPRICES_SCAN_BUTTON_NEVER
GameTooltip:AddLine(text, 1, 1, 1)
GameTooltip:Show()
end
local function onButtonLeave()
_G.GameTooltip:Hide()
end
local function getScanButton()
local parent = _G.AuctionHouseFrame
if not scanButton and parent and ns.Frames.HasAtlas(SCAN_ATLAS) then
scanButton = CreateFrame("Button", nil, parent)
scanButton:SetSize(16, 16)
scanButton:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -30, -3)
scanButton:SetFrameLevel(titleLevel(parent))
scanButton:SetNormalAtlas(SCAN_ATLAS)
scanButton:SetHighlightAtlas(SCAN_ATLAS, "ADD")
scanButton:SetScript("OnClick", function()
startScan()
end)
scanButton:SetScript("OnEnter", onButtonEnter)
scanButton:SetScript("OnLeave", onButtonLeave)
end
return scanButton
end
local function updateScanButton()
local button = module.db.scanButton and not ns.Prices.UsingAuctionator() and getScanButton()
if button then
button:Show()
elseif scanButton then
scanButton:Hide()
end
if indicator then
indicator:SetPoint("TOPRIGHT", indicator:GetParent(), "TOPRIGHT", button and -50 or -30, -1)
end
end
auction.UpdateScanButton = updateScanButton
local function getIndicator()
local parent = _G.AuctionHouseFrame
if not parent then
return nil
end
if not indicator then
indicator = CreateFrame("Frame", nil, parent)
indicator:SetSize(1, 20)
local button = scanButton and scanButton:IsShown()
indicator:SetPoint("TOPRIGHT", parent, "TOPRIGHT", button and -50 or -30, -1)
indicator:SetFrameLevel(titleLevel(parent))
indicator.text = indicator:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
indicator.text:SetPoint("RIGHT")
local ok, spinner = pcall(CreateFrame, "Frame", nil, indicator, "LoadingSpinnerTemplate")
if ok and spinner then
spinner:SetSize(20, 20)
spinner:SetPoint("RIGHT", indicator.text, "LEFT", -2, 0)
indicator.spinner = spinner
end
end
return indicator
end
local function showIndicator(text, busy, stay)
local frame = getIndicator()
if not frame then
if not busy and not stay then
module:Print(text)
end
return
end
hideTimer:Cancel()
frame.text:SetText(text)
if frame.spinner then
frame.spinner:SetShown(busy)
end
frame:Show()
if not busy and not stay then
hideTimer:Start(4, function()
frame:Hide()
end)
end
end
local function hideIndicator()
hideTimer:Cancel()
if indicator then
indicator:Hide()
end
end
local scanning = false
local seen, seenCount
local listed = {}
local function addResults(results)
local items = house().items
local now = time()
local changed = false
for _, result in ipairs(results or {}) do
local itemID = result.itemKey and result.itemKey.itemID
local price = result.minPrice
if itemID and result.totalQuantity and result.totalQuantity > 0 and price
and price > 0 then
local old = unpackPrice(items[itemID])
if listed[itemID] and old then
if price < old then
items[itemID] = packPrice(price, now)
changed = true
end
else
if not old then
auction.NameSoon()
end
listed[itemID] = true
items[itemID] = packPrice(price, now)
changed = true
end
if scanning and not seen[itemID] then
seen[itemID] = true
seenCount = seenCount + 1
end
end
end
if changed then
ns.Prices.Changed()
end
end
local open = false
local YIELD = 2
local sent = false
local waiting
local ownQuery = false
local lastQuery = 0
local blockTimer = ns.Frames.Timer(module)
local onThrottleReady
local STALL = 8
local RETRIES = 2
local stallTimer = ns.Frames.Timer(module)
local retries = 0
local answered = false
local function stopScan()
scanning, sent, waiting = false, false, nil
seen, seenCount = nil, nil
retries, answered = 0, false
module:Off("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", onThrottleReady)
blockTimer:Cancel()
stallTimer:Cancel()
end
local function finishScan(text)
local count = seenCount
house().scannedAt = time()
stopScan()
showIndicator(format(text, count), false)
end
local function selling()
local frame, modes = _G.AuctionHouseFrame, _G.AuctionHouseFrameDisplayMode
if not (frame and modes and frame.GetDisplayMode) then
return false
end
local mode = frame:GetDisplayMode()
local sellFrame = (mode == modes.ItemSell and frame.ItemSellFrame)
or (mode == modes.CommoditiesSell and frame.CommoditiesSellFrame)
return sellFrame and sellFrame.GetItem and sellFrame:GetItem() ~= nil or false
end
local step
local function onStall()
if not scanning or (waiting ~= "server" and waiting ~= "throttle") then
return
end
retries = retries + 1
if retries > RETRIES then
finishScan(L.AUCTIONPRICES_NO_ANSWER)
return
end
if waiting == "server" and not answered then
sent = false
end
module:Off("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", onThrottleReady)
waiting = nil
step()
end
local function onBlockTimer()
if waiting == "blocked" then
step()
end
end
function step()
if not scanning then
return
end
local sell = selling()
local wait = lastQuery + YIELD - GetTime()
if sell or wait > 0 then
waiting = "blocked"
stallTimer:Cancel()
if sell then
showIndicator(format(L.AUCTIONPRICES_PAUSED, seenCount), false, true)
end
if not blockTimer:IsPending() then
blockTimer:Start(sell and 1 or wait, onBlockTimer)
end
return
end
showIndicator(format(L.AUCTIONPRICES_SCANNING, seenCount), true)
local ready = C_AuctionHouse.IsThrottledMessageSystemReady
if ready and not ready() then
if waiting ~= "throttle" then
waiting = "throttle"
module:On("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", onThrottleReady)
stallTimer:Start(STALL, onStall)
end
return
end
waiting = "server"
if not sent then
sent, ownQuery, answered = true, true, false
C_AuctionHouse.SendBrowseQuery({
searchString = "", sorts = {}, filters = {}, itemClassFilters = {},
})
ownQuery = false
stallTimer:Start(STALL, onStall)
elseif not C_AuctionHouse.HasFullBrowseResults() then
C_AuctionHouse.RequestMoreBrowseResults()
stallTimer:Start(STALL, onStall)
else
finishScan(L.AUCTIONPRICES_SCANNED)
end
end
function onThrottleReady()
module:Off("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", onThrottleReady)
if waiting == "throttle" then
step()
end
end
local function onResults()
if scanning and sent and waiting == "server" then
retries, answered = 0, true
stallTimer:Cancel()
step()
end
end
local function onResultsUpdated()
wipe(listed)
addResults(C_AuctionHouse.GetBrowseResults())
onResults()
end
local function onResultsAdded(_, added)
addResults(added)
onResults()
end
local function onBlizzardQuery()
if scanning then
lastQuery = GetTime()
end
end
local function onOtherSearch()
if scanning and not ownQuery then
local count = seenCount
stopScan()
showIndicator(format(L.AUCTIONPRICES_STOPPED, count), false)
end
end
local SEARCHES = { "SendBrowseQuery", "SearchForFavorites", "SearchForItemKeys" }
local QUERIES = {
"SendSearchQuery", "SendSellSearchQuery", "RequestMoreItemSearchResults",
"RequestMoreCommoditySearchResults", "RefreshItemSearchResults",
"RefreshCommoditySearchResults", "QueryOwnedAuctions", "QueryBids", "PostItem",
"PostCommodity", "PlaceBid", "CancelAuction", "StartCommoditiesPurchase",
"ConfirmCommoditiesPurchase",
}
function startScan()
if scanning or not open or ns.Prices.UsingAuctionator() then
return
end
scanning, sent, waiting = true, false, nil
seen, seenCount = {}, 0
step()
end
local function afterShow()
if not open or scanning or ns.Prices.UsingAuctionator() then
return
end
local age = time() - house().scannedAt
if module.db.scanOnOpen and age >= module.db.scanInterval * 60 then
startScan()
elseif house().scannedAt > 0 then
showIndicator(format(L.AUCTIONPRICES_AGE, floor(age / 60)), false)
end
end
local showTimer = ns.Frames.Timer(module)
local function onShow()
open = true
updateScanButton()
showTimer:Start(0.5, afterShow)
end
local function scanCommand()
if not module.enabled then
ns.Print(L.AUCTIONPRICES_IS_OFF)
elseif ns.Prices.UsingAuctionator() then
ns.Print(L.AUCTIONPRICES_USING_AUCTIONATOR)
elseif not open then
ns.Print(L.AUCTIONPRICES_NOT_OPEN)
else
startScan()
end
end
ns.AddCommand("scan", "", L.AUCTIONPRICES_COMMAND, scanCommand, "ItemTooltips")
local function onClosed()
open = false
stopScan()
hideIndicator()
end
local events = {
AUCTION_HOUSE_SHOW = onShow,
AUCTION_HOUSE_CLOSED = onClosed,
AUCTION_HOUSE_BROWSE_RESULTS_UPDATED = onResultsUpdated,
AUCTION_HOUSE_BROWSE_RESULTS_ADDED = onResultsAdded,
}
function auction.EnableScan()
for event, fn in pairs(events) do
module:On(event, fn)
end
for _, name in ipairs(SEARCHES) do
module:Hook(C_AuctionHouse, name, onOtherSearch)
end
for _, name in ipairs(QUERIES) do
module:Hook(C_AuctionHouse, name, onBlizzardQuery)
end
local frame = _G.AuctionHouseFrame
open = frame and frame:IsShown() and true or false
updateScanButton()
end
function auction.StopScan()
stopScan()
hideIndicator()
updateScanButton()
end
function auction.DisableScan()
auction.StopScan()
open = false
if scanButton then
scanButton:Hide()
end
end
