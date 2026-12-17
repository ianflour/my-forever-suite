local _, ns = ...
local _G, wipe = _G, wipe
local C_Item = C_Item
local L = ns.L
local ItemButtons = ns.ItemButtons
local module = ns.NewModule("ItemLevels", L.ITEMLEVELS_DESC, {
enabled = false,
corner = "TOPLEFT",
padding = 1,
size = 14,
outline = "default",
smooth = false,
bags = true,
bank = true,
merchant = true,
auction = false,
loot = true,
overAddon = false,
})
module.title = L.ITEMLEVELS_TITLE
module.presets = { developer = { options = { corner = "BOTTOMLEFT" } } }
module.category = "items"
module.added = "1.10.0"
module.options = {
ItemButtons.CornerOption(L.ITEMLEVELS_CORNER_DESC, nil, {
conflicts = {
{
module = "UpgradeArrows", key = "corner", text = L.ICONMARK_CONFLICT_ARROW,
when = function(db, other)
return db.corner == other.corner
end,
},
{
module = "UpgradeArrows", key = "downCorner", text = L.ICONMARK_CONFLICT_DOWN,
when = function(db, other)
return other.downgrades and db.corner == other.downCorner and other.downCorner ~= other.corner
end,
},
{
module = "AppearanceIcons", key = "corner", text = L.ITEMLEVELS_CONFLICT_APPEARANCE,
when = function(db, other)
return db.corner == other.corner
end,
},
{
module = "DisenchantIcons", key = "corner", text = L.ITEMLEVELS_CONFLICT_DISENCHANT,
when = function(db, other)
return db.corner == other.corner
end,
},
},
}),
ItemButtons.PaddingOption(),
ItemButtons.SizeOption(L.ITEMLEVELS_SIZE, L.ITEMLEVELS_SIZE_DESC),
ns.Fonts.OutlineOption("outline"),
ns.Fonts.SmoothOption("smooth"),
ItemButtons.PlaceOption("bags", L.ITEMLEVELS_BAGS_DESC),
ItemButtons.PlaceOption("bank", L.ITEMLEVELS_BANK_DESC),
ItemButtons.PlaceOption("merchant", L.ITEMLEVELS_MERCHANT_DESC),
ItemButtons.PlaceOption("auction", L.ITEMLEVELS_AUCTION_DESC),
ItemButtons.PlaceOption("loot", L.ITEMLEVELS_LOOT_DESC),
{
key = "overAddon", name = L.ITEMLEVELS_OVER_ADDON, description = L.ITEMLEVELS_OVER_ADDON_DESC,
section = L.ICONMARK_SECTION_SHOW,
shown = function()
return ns.BagAddons.ShowsItemLevels()
end,
},
}
local SMALL_ICON = 30
local SMALLEST = 8
local waiting = {}
local marks = ItemButtons.Overlays(function(icon)
local text = icon:GetParent():CreateFontString(nil, "OVERLAY", "NumberFontNormal")
text:SetDrawLayer("OVERLAY", 7)
return text
end)
local walk = ItemButtons.Walk(module, function(icon, link)
local level, quality
if link then
level, quality = ns.Equipment.ItemLevel(link)
if level == nil then
local itemID = C_Item.GetItemInfoInstant(link)
if itemID then
waiting[itemID] = true
end
end
end
local text = marks:Set(icon, level)
if not text then
return
end
local width = icon:GetWidth()
local small = ns.IsNumber(width) and width > 0 and width < SMALL_ICON
local size = module.db.size
if small and size - 2 >= SMALLEST then
size = size - 2
end
ns.Fonts.Set(text, nil, size, module.db.outline, module.db.smooth)
local color = ns.Colors.Quality(quality)
text:SetTextColor(color.r, color.g, color.b)
text:SetText(level)
ItemButtons.PlaceInCorner(text, icon, module.db.corner, module.db.padding)
end, {
addonBags = function()
return module.db.overAddon or not ns.BagAddons.ShowsItemLevels()
end,
})
local function refresh()
walk:Refresh()
end
local refreshSoon = ns.Frames.Coalesce(function()
if module.enabled then
refresh()
end
end, 0.5, module)
local function onItemInfo(_, itemID)
local merchant = _G.MerchantFrame
if not ((itemID and waiting[itemID]) or (merchant and merchant:IsShown())) then
return
end
if itemID then
waiting[itemID] = nil
end
refreshSoon()
end
function module:OnEnable()
walk:Hook()
self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
refresh()
end
function module:OnDisable()
walk:Stop()
marks:HideAll()
wipe(waiting)
end
function module:OnOptionChanged()
if self.enabled then
refresh()
end
end
