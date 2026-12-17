local _, ns = ...
local _G, ipairs, type, pcall, select, format = _G, ipairs, type, pcall, select, string.format
local GetInventoryItemLink, UnitLevel = GetInventoryItemLink, UnitLevel
local CanDualWield, GetInventoryItemID = CanDualWield, GetInventoryItemID
local CursorHasItem, ClearCursor, PickupInventoryItem = CursorHasItem, ClearCursor, PickupInventoryItem
local IsInventoryItemLocked, concat = IsInventoryItemLocked, table.concat
local C_Item, C_PlayerInfo, Enum = C_Item, C_PlayerInfo, Enum
local C_Container, C_PaperDollInfo = C_Container, C_PaperDollInfo
local Equipment = {
WEAPON = 2,
ARMOR = 4,
FISHING_POLE = 20,
}
ns.Equipment = Equipment
local SLOTS = {
INVTYPE_HEAD = { 1 },
INVTYPE_NECK = { 2 },
INVTYPE_SHOULDER = { 3 },
INVTYPE_CHEST = { 5 },
INVTYPE_ROBE = { 5 },
INVTYPE_WAIST = { 6 },
INVTYPE_LEGS = { 7 },
INVTYPE_FEET = { 8 },
INVTYPE_WRIST = { 9 },
INVTYPE_HAND = { 10 },
INVTYPE_FINGER = { 11, 12 },
INVTYPE_TRINKET = { 13, 14 },
INVTYPE_CLOAK = { 15 },
INVTYPE_WEAPON = { 16, 17 },
INVTYPE_2HWEAPON = { 16 },
INVTYPE_WEAPONMAINHAND = { 16 },
INVTYPE_WEAPONOFFHAND = { 17 },
INVTYPE_SHIELD = { 17 },
INVTYPE_HOLDABLE = { 17 },
INVTYPE_RANGED = { 18 },
INVTYPE_RANGEDRIGHT = { 18 },
INVTYPE_THROWN = { 18 },
INVTYPE_RELIC = { 18 },
}
function Equipment.Slots(invType)
return invType and SLOTS[invType] or nil
end
local NO_LEVEL = { INVTYPE_BODY = true, INVTYPE_TABARD = true }
function Equipment.ItemLevel(link)
if not (ns.IsText(link, true) and C_Item.GetItemInfoInstant) then
return false
end
local _, _, _, equipLoc, _, classID = C_Item.GetItemInfoInstant(link)
if not (classID == Equipment.WEAPON or classID == Equipment.ARMOR)
or not ns.IsText(equipLoc, true) or NO_LEVEL[equipLoc] then
return false
end
local _, _, quality, itemLevel = C_Item.GetItemInfo(link)
if not quality then
return nil
end
local level = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link) or itemLevel
if not (ns.IsNumber(level) and level > 0) then
return false
end
return level, quality
end
function Equipment.Worn(slot)
local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
return ns.IsText(link, true) and link or nil
end
function Equipment.LinkKey(link)
local key = type(link) == "string" and link:match("item:[^|]+")
if not key then
return link
end
return (key:gsub(":+$", ""))
end
function Equipment.ItemKey(link)
local body = ns.IsText(link, true) and link:match("item:([^|]+)")
if not body then
return nil
end
local key, count = {}, 0
for value in (body .. ":"):gmatch("([^:]*):") do
count = count + 1
if count > 7 then
break
end
key[count] = value == "" and "0" or value
end
for i = count + 1, 7 do
key[i] = "0"
end
return concat(key, ":")
end
function Equipment.Swap(bag, bagSlot, invSlot)
C_Container.PickupContainerItem(bag, bagSlot)
if not CursorHasItem() then
return false
end
local fits = not C_PaperDollInfo or not C_PaperDollInfo.CursorCanGoInSlot
or ns.IsTrue(C_PaperDollInfo.CursorCanGoInSlot(invSlot))
if not fits or ns.IsTrueOrSecret(IsInventoryItemLocked(invSlot)) then
ClearCursor()
return false
end
PickupInventoryItem(invSlot)
if CursorHasItem() then
ClearCursor()
end
return true
end
function Equipment.Unequip(invSlot)
local bag, bagSlot = ns.Bags.FreeSlot()
if not bag then
return "full"
end
PickupInventoryItem(invSlot)
if not CursorHasItem() then
return false
end
C_Container.PickupContainerItem(bag, bagSlot)
if CursorHasItem() then
ClearCursor()
return false
end
return true
end
function Equipment.IsWorn(link)
local key = Equipment.LinkKey(link)
for slot = 1, 19 do
local worn = Equipment.Worn(slot)
if worn and Equipment.LinkKey(worn) == key then
return true
end
end
return false
end
function Equipment.IsWornGUID(guid)
if not (ns.IsText(guid, true) and C_Item and C_Item.GetItemLocation) then
return false
end
local ok, location = pcall(C_Item.GetItemLocation, guid)
return ok and type(location) == "table" and location.IsEquipmentSlot
and ns.IsTrue(location:IsEquipmentSlot()) or false
end
function Equipment.WornType(slot)
local link = Equipment.Worn(slot)
local equipLoc
if link then
equipLoc = select(4, C_Item.GetItemInfoInstant(link))
end
return ns.IsText(equipLoc, true) and equipLoc or nil
end
function Equipment.WeaponSubclass(slot)
local itemID = GetInventoryItemID and GetInventoryItemID("player", slot)
if not (itemID and C_Item.GetItemInfoInstant) then
return nil
end
local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
if classID ~= Equipment.WEAPON then
return nil
end
return subclassID
end
function Equipment.CanDualWield()
return ns.IsTrue(CanDualWield and CanDualWield())
end
local function usableButForLevel(link, minLevel)
local ItemButtons = ns.ItemButtons
local lines = ItemButtons.TooltipLines(link)
if not lines then
return false
end
local levelText = _G.ITEM_MIN_LEVEL and format(_G.ITEM_MIN_LEVEL, minLevel)
for i = 2, #lines do
local line = lines[i]
local text = ns.IsReadable(line) and line.leftText
if not (levelText and ns.IsText(text) and text == levelText) and ItemButtons.IsRedLine(line) then
return false
end
end
return true
end
function Equipment.CanUse(link, minLevel, ahead)
local tooLow = false
if minLevel and minLevel > 0 then
local level = UnitLevel and UnitLevel("player")
if ns.IsNumber(level) then
if level + (ahead or 0) < minLevel then
return false
end
tooLow = level < minLevel
end
end
if C_PlayerInfo and C_PlayerInfo.CanUseItem and C_Item and C_Item.GetItemInfoInstant then
local itemID = C_Item.GetItemInfoInstant(link)
if itemID then
local ok, usable = pcall(C_PlayerInfo.CanUseItem, itemID)
if ok and ns.IsReadable(usable) and usable == false then
return tooLow and usableButForLevel(link, minLevel)
end
end
end
return true
end
function Equipment.HasUse(link)
if not ns.IsText(link, true) then
return false
end
local use = _G.ITEM_SPELL_TRIGGER_ONUSE
local lines = use and ns.ItemButtons.TooltipLines(link)
if lines then
for i = 2, #lines do
local line = lines[i]
local text = ns.IsReadable(line) and line.leftText
if ns.IsText(text) and text:sub(1, #use) == use then
return true
end
end
return false
end
if C_Item and C_Item.GetItemSpell and C_Item.GetItemSpell(link) ~= nil then
return true
end
return nil
end
local function linkOf(guid)
if not (ns.IsText(guid, true) and C_Item and C_Item.GetItemLinkByGUID) then
return nil
end
local ok, link = pcall(C_Item.GetItemLinkByGUID, guid)
return ok and ns.IsText(link, true) and link or nil
end
local function comparedLink(entry)
return type(entry) == "table" and ns.IsReadable(entry) and linkOf(entry.guid) or nil
end
local function clientRivals(link)
local api = _G.C_TooltipComparison
if not (api and api.GetItemComparisonInfo) then
return nil
end
local ok, info = pcall(api.GetItemComparisonInfo, { hyperlink = link })
if not (ok and type(info) == "table" and ns.IsReadable(info)) then
return nil
end
local method = ns.IsReadable(info.method) and info.method or 0
local both = Enum and Enum.TooltipComparisonMethod and Enum.TooltipComparisonMethod.WithBothHands or 1
local first = comparedLink(info.item)
local extra = ns.IsReadable(info.additionalItems) and type(info.additionalItems) == "table"
and info.additionalItems or {}
if method == both then
local pair = {}
pair[#pair + 1] = first
for _, entry in ipairs(extra) do
pair[#pair + 1] = comparedLink(entry)
end
return { pair }
end
local methods = Enum and Enum.TooltipComparisonMethod
local bagMain = methods and methods.WithBagMainHandItem or 2
local bagOff = methods and methods.WithBagOffHandItem or 3
if method == bagMain or method == bagOff then
local partners = {}
for _, entry in ipairs(extra) do
local partner = type(entry) == "table" and ns.IsReadable(entry)
and (linkOf(entry.guid) or ns.IsText(entry.hyperlink, true) and entry.hyperlink) or nil
partners[#partners + 1] = partner
end
return { { first } }, partners
end
local alternatives = { { first } }
for _, entry in ipairs(extra) do
alternatives[#alternatives + 1] = { comparedLink(entry) }
end
return alternatives
end
local function ruleSlots(invType)
local slots = SLOTS[invType]
if not slots then
return {}
end
if invType == "INVTYPE_2HWEAPON" then
return { { 16, 17 } }
elseif invType == "INVTYPE_WEAPON" then
local off = Equipment.WornType(17)
local offIsWeapon = off == nil or off == "INVTYPE_WEAPON" or off == "INVTYPE_WEAPONOFFHAND"
if Equipment.CanDualWield() and offIsWeapon
and Equipment.WornType(16) ~= "INVTYPE_2HWEAPON" then
return { { 16 }, { 17 } }
end
return { { 16 } }
elseif slots[1] == 17 and Equipment.WornType(16) == "INVTYPE_2HWEAPON" then
return { { 16 } }
elseif #slots == 2 then
return { { slots[1] }, { slots[2] } }
end
return { { slots[1] } }
end
function Equipment.RuleRivals(invType, worn)
local alternatives = {}
for _, slots in ipairs(ruleSlots(invType)) do
local links = {}
for _, slot in ipairs(slots) do
links[#links + 1] = worn(slot)
end
alternatives[#alternatives + 1] = links
end
return alternatives
end
function Equipment.Rivals(link, invType)
local alternatives, partners = clientRivals(link)
if not alternatives then
return Equipment.RuleRivals(invType, Equipment.Worn)
end
if partners then
return alternatives, partners
end
for _, slots in ipairs(ruleSlots(invType)) do
if #slots == 1 and not Equipment.Worn(slots[1]) then
alternatives[#alternatives + 1] = {}
end
end
return alternatives
end
