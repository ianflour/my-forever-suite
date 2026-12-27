local _, ns = ...
local _G, wipe = _G, wipe
local C_Item, UnitLevel = C_Item, UnitLevel
local L = ns.L
local ItemButtons = ns.ItemButtons
-- Required Levels: the level a character needs to use an item, on the item's icon.
-- Red while your character is too low; with "only when too low" off, the rest show in gray.
local module = ns.NewModule("RequiredLevels", L.REQUIREDLEVELS_DESC, {
enabled = false,
corner = "BOTTOMLEFT",
padding = 1,
size = 14,
outline = "default",
smooth = false,
onlyTooLow = true,
bags = true,
bank = true,
merchant = true,
auction = true,
loot = true,
})
module.title = L.REQUIREDLEVELS_TITLE
module.category = "items"
module.added = "1.11.0"
local function sameCorner(db, other)
return db.corner == other.corner
end
module.options = {
ItemButtons.CornerOption(L.REQUIREDLEVELS_CORNER_DESC, nil, {
conflicts = {
{ module = "ItemLevels", key = "corner", text = L.REQUIREDLEVELS_CONFLICT_ITEMLEVELS, when = sameCorner },
{ module = "UpgradeArrows", key = "corner", text = L.ICONMARK_CONFLICT_ARROW, when = sameCorner },
{ module = "AppearanceIcons", key = "corner", text = L.ITEMLEVELS_CONFLICT_APPEARANCE, when = sameCorner },
{ module = "DisenchantIcons", key = "corner", text = L.ITEMLEVELS_CONFLICT_DISENCHANT, when = sameCorner },
},
}),
ItemButtons.PaddingOption(),
ItemButtons.SizeOption(L.ITEMLEVELS_SIZE, L.REQUIREDLEVELS_SIZE_DESC),
ns.Fonts.OutlineOption("outline"),
ns.Fonts.SmoothOption("smooth"),
{ key = "onlyTooLow", name = L.REQUIREDLEVELS_ONLY_TOO_LOW, description = L.REQUIREDLEVELS_ONLY_TOO_LOW_DESC },
ItemButtons.PlaceOption("bags", L.REQUIREDLEVELS_BAGS_DESC),
ItemButtons.PlaceOption("bank", L.REQUIREDLEVELS_BANK_DESC),
ItemButtons.PlaceOption("merchant", L.REQUIREDLEVELS_MERCHANT_DESC),
ItemButtons.PlaceOption("auction", L.REQUIREDLEVELS_AUCTION_DESC),
ItemButtons.PlaceOption("loot", L.REQUIREDLEVELS_LOOT_DESC),
}
local SMALL_ICON = 30
local SMALLEST = 8
local TOO_LOW = { 1, 0.25, 0.25 }
local USABLE = { 0.75, 0.75, 0.75 }
local waiting = {}
local function myLevel()
local level = UnitLevel("player")
return ns.IsNumber(level) and level or nil
end
-- The level needed to use the item, or nil (no requirement, or not known yet).
local function required(link)
local name, _, _, _, minLevel = C_Item.GetItemInfo(link)
if name == nil then
local itemID = C_Item.GetItemInfoInstant(link)
if itemID then
waiting[itemID] = true
end
return nil
end
if ns.IsNumber(minLevel) and minLevel > 1 then
return minLevel
end
end
local marks = ItemButtons.Overlays(function(icon)
local text = icon:GetParent():CreateFontString(nil, "OVERLAY", "NumberFontNormal")
text:SetDrawLayer("OVERLAY", 7)
return text
end)
-- The level to show on an item and whether it is too high; nil when nothing shows. The walker passes
-- false for an empty slot or a place that is off (merchant buyback, merchant place off).
local function levelFor(link)
local need = type(link) == "string" and required(link) or nil
local mine = myLevel()
local tooLow = need ~= nil and mine ~= nil and need > mine
if need and module.db.onlyTooLow and not tooLow then
need = nil
end
return need, tooLow
end
module.internal = { levelFor = levelFor }
local walk = ItemButtons.Walk(module, function(icon, link)
local need, tooLow = levelFor(link)
local text = marks:Set(icon, need)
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
local color = tooLow and TOO_LOW or USABLE
text:SetTextColor(color[1], color[2], color[3])
text:SetText(need)
ItemButtons.PlaceInCorner(text, icon, module.db.corner, module.db.padding)
end)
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
self:On("PLAYER_LEVEL_UP", refreshSoon)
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
