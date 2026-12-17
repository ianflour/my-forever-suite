local _, ns = ...
local SELL_PRICE = SELL_PRICE
local L = ns.L
local ItemTooltip = ns.ItemTooltip
local itemTooltips = ns.modules.ItemTooltips
local module = itemTooltips:NewPart({
key = "sellPrice", name = L.ITEMTOOLTIPS_SELLPRICE, description = L.SELLPRICE_DESC,
section = L.SELLPRICE_TITLE,
}, {
sellPriceColor = "white",
})
module:AddOptions({
{
key = "sellPriceColor", name = L.PRICE_COLOR, description = L.PRICE_COLOR_DESC,
choices = itemTooltips.internal.COLORS,
},
})
local function unitPrice(data, lineData)
return ns.Prices.Vendor(data.id) or lineData.price
end
local function drawSellPrice(tooltip, data, lineData)
if not module.enabled or not ItemTooltip.ItemID(data) then
return false
end
local price = unitPrice(data, lineData)
if not price or price <= 0 then
return false
end
local db = module.db
ItemTooltip.AddPrice(tooltip, data, SELL_PRICE, price, db.mode, db.align, db.sellPriceColor)
return true
end
function module:OnEnable()
ItemTooltip.ReplaceSellPrice(drawSellPrice, module)
ItemTooltip.RedrawOnShift(self, true)
end
function module:OnDisable()
ItemTooltip.RedrawOnShift(self, false)
end
