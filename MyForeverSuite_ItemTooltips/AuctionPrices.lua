local _, ns = ...
local pairs, format, time = pairs, string.format, time
local GetTime = GetTime
local GetRealmName, UnitFactionGroup = GetRealmName, UnitFactionGroup
local C_Item, Enum = C_Item, Enum
local L = ns.L
local ItemTooltip = ns.ItemTooltip
local itemTooltips = ns.modules.ItemTooltips
local module = itemTooltips:NewPart({
key = "auction", name = L.ITEMTOOLTIPS_AUCTION, description = L.AUCTIONPRICES_DESC,
section = L.AUCTIONPRICES_TITLE,
}, {
auction = true,
auctionColor = "gold",
hideJunk = false,
scanAge = "right",
scanAgeColor = "age",
scanAgeRedHours = 12,
scanOnOpen = true,
scanInterval = 15,
scanButton = false,
auctionator = false,
chat = true,
houses = {},
})
local auction = { part = module }
itemTooltips.internal.auction = auction
local unpackPrice = ns.Prices.Unpack
ns.Migrate(4, function(db)
local houses = db.data and db.data.ItemTooltips and db.data.ItemTooltips.houses
for _, house in pairs(houses or {}) do
ns.Prices.PackHouse(house)
end
end)
module:AddOptions({
{
key = "auctionColor", name = L.PRICE_COLOR, description = L.PRICE_COLOR_DESC,
choices = itemTooltips.internal.COLORS,
},
{ key = "hideJunk", name = L.AUCTIONPRICES_JUNK, description = L.AUCTIONPRICES_JUNK_DESC, added = "1.0.1" },
{
key = "scanAge", name = L.AUCTIONPRICES_SCAN_AGE, description = L.AUCTIONPRICES_SCAN_AGE_DESC,
changed = "1.10.0",
choices = {
{ "right", L.PRICE_ALIGN_RIGHT },
{ "inline", L.PRICE_ALIGN_INLINE },
{ "price", L.AUCTIONPRICES_SCAN_AGE_PRICE },
{ "off", L.AUCTIONPRICES_SCAN_AGE_OFF },
},
},
{
key = "scanAgeColor", name = L.AUCTIONPRICES_SCAN_AGE_COLOR,
description = L.AUCTIONPRICES_SCAN_AGE_COLOR_DESC, requires = "scanAge",
choices = {
{ "age", L.AUCTIONPRICES_SCAN_AGE_COLOR_AGE },
{ "gray", L.PRICE_COLOR_GRAY },
{ "white", L.PRICE_COLOR_WHITE },
{ "gold", L.PRICE_COLOR_GOLD },
},
},
{
key = "scanAgeRedHours", name = L.AUCTIONPRICES_SCAN_AGE_RED,
description = L.AUCTIONPRICES_SCAN_AGE_RED_DESC, requires = "scanAge",
shown = function(db) return db.scanAgeColor == "age" end,
min = 1, max = 48, step = 1, format = ns.Text.Hours,
},
{ key = "scanOnOpen", name = L.AUCTIONPRICES_SCAN_ON_OPEN, description = L.AUCTIONPRICES_SCAN_ON_OPEN_DESC },
{
key = "scanInterval", name = L.AUCTIONPRICES_SCAN_INTERVAL,
description = L.AUCTIONPRICES_SCAN_INTERVAL_DESC, requires = "scanOnOpen", added = "1.7.0",
min = 15, max = 120, step = 15, format = ns.Text.Minutes,
},
{
key = "scanButton", name = L.AUCTIONPRICES_SCAN_BUTTON_OPTION,
description = L.AUCTIONPRICES_SCAN_BUTTON_DESC, added = "1.7.0",
},
{
key = "auctionator", name = L.AUCTIONPRICES_AUCTIONATOR, description = L.AUCTIONPRICES_AUCTIONATOR_DESC,
available = ns.Prices.AuctionatorLoaded, added = "1.0.0-beta.1",
needs = L.SETTINGS_NEEDS_ADDON:format("Auctionator"),
},
ns.ChatOption(L.AUCTIONPRICES_CHAT_DESC),
})
local houseData
local function house()
if houseData then
return houseData
end
local faction = UnitFactionGroup("player")
local key = format("%s-%s", GetRealmName(), faction or "")
local data = module.db.houses[key]
if not (data and data.items) then
data = { scannedAt = 0, items = {} }
module.db.houses[key] = data
end
if faction then
houseData = data
end
return data
end
auction.House = house
local function resetPrices()
local data = house()
data.items = {}
data.scannedAt = 0
ns.Prices.Changed()
ns.Print(L.AUCTIONPRICES_RESET_DONE)
end
local RESET_POPUP = "AUCTIONPRICES_RESET"
local function confirmReset()
ns.Confirm(RESET_POPUP, L.AUCTIONPRICES_RESET_CONFIRM, resetPrices)
end
ns.AddCommand("resetprices", "", L.AUCTIONPRICES_RESET_COMMAND, confirmReset, "ItemTooltips")
itemTooltips.actions = {
{
name = L.AUCTIONPRICES_RESET,
button = L.AUCTIONPRICES_RESET_BUTTON,
description = L.AUCTIONPRICES_RESET_DESC,
fn = resetPrices,
confirm = L.AUCTIONPRICES_RESET_CONFIRM,
key = RESET_POPUP,
},
}
local function ageColor(seconds)
local db = module.db
if db.scanAgeColor ~= "age" then
return db.scanAgeColor
end
local t = seconds / (db.scanAgeRedHours * 3600)
t = t > 1 and 1 or t
if t < 0.5 then
return { t * 2, 1, 0 }
end
return { 1, (1 - t) * 2, 0 }
end
local nameIDs = {}
local named = {}
local tries = {}
local nextLook = 0
local LOADING_AGAIN = 0.5
local LOOK_AGAIN = 60
local GIVE_UP = 5
function auction.NameSoon()
nextLook = 0
end
local function itemByName(name)
local id = nameIDs[name]
if id or not C_Item.GetItemNameByID then
return id
end
local now = GetTime()
if now < nextLook then
return nil
end
local loading = false
for itemID in pairs(house().items) do
if not named[itemID] then
local itemName = C_Item.GetItemNameByID(itemID)
if itemName then
named[itemID] = true
nameIDs[itemName] = itemID
else
tries[itemID] = (tries[itemID] or 0) + 1
if tries[itemID] >= GIVE_UP then
named[itemID] = true
else
loading = true
end
end
end
end
nextLook = now + (loading and LOADING_AGAIN or LOOK_AGAIN)
return nameIDs[name]
end
local priceSource = {
price = function(itemID)
return unpackPrice(house().items[itemID])
end,
itemByName = itemByName,
inline = function()
return module.db.align == "inline"
end,
auctionator = function()
return module.db.auctionator
end,
ageColor = ageColor,
learn = function(itemID, copper)
local items = house().items
if not items[itemID] then
auction.NameSoon()
end
items[itemID] = ns.Prices.Pack(copper, time())
end,
}
local auctionPrice = ns.Prices.Auction
local function tooltipItem(data)
local itemID = module.enabled and ItemTooltip.ItemID(data)
if itemID and module.db.hideJunk and C_Item.GetItemQualityByID
and C_Item.GetItemQualityByID(itemID) == Enum.ItemQuality.Poor then
return nil
end
return itemID
end
local function addAuctionPrice(tooltip, data)
local itemID = tooltipItem(data)
if not itemID then
return
end
local price, seenAt = auctionPrice(itemID)
if not price then
return
end
local db = module.db
local note
if db.scanAge == "price" and seenAt then
local age = time() - seenAt
note = ItemTooltip.ColorText(ns.Prices.AgeText(age), ageColor(age))
end
ItemTooltip.AddPrice(tooltip, data, L.AUCTIONPRICES_LINE, price, db.mode, db.align, db.auctionColor, note)
end
local function addScanAge(tooltip, data)
local itemID = tooltipItem(data)
if not itemID then
return
end
local price, seenAt = auctionPrice(itemID)
local db = module.db
if price and (db.scanAge == "right" or db.scanAge == "inline") and seenAt then
local age = time() - seenAt
ItemTooltip.AddInfo(tooltip, L.AUCTIONPRICES_SCAN_AGE_LINE, ns.Prices.AgeText(age), db.scanAge, ageColor(age))
end
end
function module:OnEnable()
ns.Prices.SetSource(priceSource)
auction.EnableScan()
ItemTooltip.OnPrices(addAuctionPrice, module)
ItemTooltip.OnPriceNotes(addScanAge, module)
ItemTooltip.RedrawOnShift(self, true)
end
function module:OnDisable()
ItemTooltip.RedrawOnShift(self, false)
ns.Prices.SetSource(nil)
auction.DisableScan()
end
function module:OnOptionChanged(key)
if key == "auctionator" then
ns.Prices.Changed()
auction.StopScan()
elseif key == "scanButton" then
auction.UpdateScanButton()
end
end
