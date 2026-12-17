local _, ns = ...
local L = ns.L
local module = ns.NewModule("ItemTooltips", L.ITEMTOOLTIPS_DESC, {
enabled = false,
mode = "both",
align = "right",
})
module.title = L.ITEMTOOLTIPS_TITLE
module.category = "items"
module.presets = { developer = { options = { hideJunk = true, questsDone = false } } }
ns.Migrate(1, function(db)
local saved = db.modules or {}
local sell, count, auction = saved.SellPrice, saved.ItemCount, saved.AuctionPrices
if not (sell or count or auction) then
return
end
local db = saved.ItemTooltips or {}
saved.ItemTooltips = db
db.enabled = false
for _, name in ipairs({ "AuctionPrices", "ItemCount", "SellPrice" }) do
local old = saved[name]
if old then
ns.MoveSettings(old, db, { "mode", "align" })
db.enabled = db.enabled or old.enabled ~= false
end
end
if sell then
ns.MoveSettings(sell, db, { sellPrice = "enabled", sellPriceColor = "color" })
end
if count then
ns.MoveSettings(count, db, { itemCount = "enabled", "bank", "labels", "banks" })
end
if auction then
ns.MoveSettings(auction, db, { auction = "enabled", auctionColor = "color", "scanAge",
"scanAgeColor", "scanAgeRedHours", "crafting", "scanOnOpen", "chat", "vendor", "houses" })
end
saved.SellPrice, saved.ItemCount, saved.AuctionPrices = nil, nil, nil
end)
module.internal = {}
module.internal.COLORS = {
{ "gray", L.PRICE_COLOR_GRAY },
{ "white", L.PRICE_COLOR_WHITE },
{ "gold", L.PRICE_COLOR_GOLD },
}
module.options = {
{
key = "mode", name = L.PRICE_MODE, description = L.PRICE_MODE_DESC,
section = L.ITEMTOOLTIPS_SECTION_GENERAL,
choices = { { "stack", L.PRICE_MODE_STACK }, { "one", L.PRICE_MODE_ONE }, { "both", L.PRICE_MODE_BOTH } },
},
{
key = "align", name = L.PRICE_ALIGN, description = L.PRICE_ALIGN_DESC,
section = L.ITEMTOOLTIPS_SECTION_GENERAL,
choices = { { "right", L.PRICE_ALIGN_RIGHT }, { "inline", L.PRICE_ALIGN_INLINE } },
},
}
