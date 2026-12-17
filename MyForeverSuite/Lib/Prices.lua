local _, ns = ...
local C_Item = C_Item
local floor, ceil, format, tonumber, type, pairs, ipairs = math.floor, math.ceil, string.format, tonumber, type,
pairs, ipairs
local pcall, time, select = pcall, time, select
local Prices = {}
ns.Prices = Prices
local EPOCH = 1700000000
function Prices.Pack(copper, seenAt)
return format("%.0f,%d", floor(copper + 0.5), floor((seenAt - EPOCH) / 60))
end
function Prices.Unpack(saved)
if type(saved) ~= "string" then
return nil
end
local copper, minutes = saved:match("^(%d+),(%-?%d+)$")
if not copper then
return nil
end
return tonumber(copper), EPOCH + tonumber(minutes) * 60
end
function Prices.PackHouse(house)
if type(house) ~= "table" then
return
end
local items = type(house.items) == "table" and house.items or {}
for itemID, item in pairs(items) do
if type(item) == "table" and type(item.price) == "number" and type(item.seenAt) == "number" then
items[itemID] = Prices.Pack(item.price, item.seenAt)
elseif type(item) ~= "string" then
items[itemID] = nil
end
end
local scannedAt = house.scannedAt
if type(house.prices) == "table" and type(scannedAt) == "number" and scannedAt > 0 then
for itemID, copper in pairs(house.prices) do
if items[itemID] == nil and type(copper) == "number" then
items[itemID] = Prices.Pack(copper, scannedAt)
end
end
end
house.prices = nil
house.items = items
house.scannedAt = house.scannedAt or 0
end
local CALLER = "My Forever Suite"
local DAY = 86400
local function auctionatorAPI()
local auctionator = _G.Auctionator
local api = type(auctionator) == "table" and type(auctionator.API) == "table" and auctionator.API.v1
if type(api) == "table" and type(api.GetAuctionPriceByItemID) == "function" then
return api
end
end
function Prices.AuctionatorLoaded()
return auctionatorAPI() ~= nil
end
local function auctionatorPrice(itemID)
local api = auctionatorAPI()
local ok, copper = pcall(api.GetAuctionPriceByItemID, CALLER, itemID)
if not (ok and type(copper) == "number" and copper > 0) then
return nil
end
local seenAt
if type(api.GetAuctionAgeByItemID) == "function" then
local found, days = pcall(api.GetAuctionAgeByItemID, CALLER, itemID)
if found and type(days) == "number" then
seenAt = time() - days * DAY
end
end
return copper, seenAt
end
local source
local listeners = {}
function Prices.OnChanged(fn)
listeners[#listeners + 1] = fn
end
function Prices.Changed()
for _, fn in ipairs(listeners) do
ns.Call(fn)
end
end
function Prices.SetSource(new)
if source == new then
return
end
source = new
Prices.Changed()
end
function Prices.Available()
return source ~= nil
end
function Prices.UsingAuctionator()
return source ~= nil and source.auctionator ~= nil and source.auctionator() and Prices.AuctionatorLoaded()
or false
end
function Prices.Auction(itemID)
if not source then
return nil
end
if Prices.UsingAuctionator() then
return auctionatorPrice(itemID)
end
return source.price(itemID)
end
function Prices.Learn(itemID, copper)
if source and source.learn and type(copper) == "number" and copper > 0 then
source.learn(itemID, copper)
Prices.Changed()
end
end
function Prices.LowestListing(results)
local lowest
for _, result in ipairs(results) do
local price = type(result) == "table" and (result.unitPrice or result.buyoutAmount)
if type(price) == "number" and price > 0 and (not lowest or price < lowest) then
lowest = price
end
end
return lowest
end
function Prices.Vendor(item)
if not (item and C_Item and C_Item.GetItemInfo) then
return nil
end
local price = select(11, C_Item.GetItemInfo(item))
return type(price) == "number" and price or nil
end
Prices.CUT = 0.05
Prices.POST_AGE = 86400
function Prices.AfterCut(copper)
return copper * (1 - Prices.CUT)
end
function Prices.PostPrice(auction, seenAt, vendor, now, copperAllowed, maxAge)
if not (type(auction) == "number" and auction > 0 and type(seenAt) == "number"
and type(vendor) == "number") then
return nil
end
if now - seenAt > (maxAge or Prices.POST_AGE) then
return nil
end
local price = floor(auction + 0.5)
if not copperAllowed then
price = ceil(price / 100) * 100
end
if Prices.AfterCut(price) <= vendor then
return nil
end
return price
end
function Prices.ItemByName(name)
local id = C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemInfoInstant(name)
if id then
return id
end
return source and source.itemByName(name) or nil
end
function Prices.Inline()
return source and source.inline() or false
end
function Prices.AgeText(seconds)
return ns.Text.Ago(seconds, Prices.UsingAuctionator())
end
function Prices.AgeColor(seconds)
return source and source.ageColor and source.ageColor(seconds) or "gray"
end
