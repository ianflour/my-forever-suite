local _, ns = ...
local type, bit, select = type, bit, select
local C_Container, C_Item = C_Container, C_Item
local Bags = {}
ns.Bags = Bags
Bags.LAST = 4
Bags.REAGENT = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag or 5
function Bags.Each(fn, reagent)
if not (C_Container and C_Container.GetContainerNumSlots) then
return nil
end
for bag = 0, reagent and Bags.REAGENT or Bags.LAST do
for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
local a, b, c, d = fn(bag, slot, C_Container.GetContainerItemInfo(bag, slot))
if a ~= nil then
return a, b, c, d
end
end
end
return nil
end
function Bags.FreeSlots()
local free = 0
for bag = 0, Bags.LAST do
local slots, family = C_Container.GetContainerNumFreeSlots(bag)
if type(slots) == "number" and (family == nil or family == 0) then
free = free + slots
end
end
return free
end
local function ordinary(bag)
local _, family = C_Container.GetContainerNumFreeSlots(bag)
return family == nil or family == 0
end
function Bags.FreeSlot()
local checked = {}
return Bags.Each(function(bag, slot, info)
if info ~= nil then
return nil
end
if checked[bag] == nil then
checked[bag] = ordinary(bag)
end
if checked[bag] then
return bag, slot
end
end)
end
local MISCELLANEOUS = Enum and Enum.ItemClass and Enum.ItemClass.Miscellaneous or 15
local JUNK = Enum and Enum.ItemMiscellaneousSubclass and Enum.ItemMiscellaneousSubclass.Junk or 0
local function commonJunk(bag, slot, info)
if info.isBound or info.hasLoot or info.isReadable or not info.itemID then
return false
end
if not (C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemSpell
and C_Container.GetContainerItemQuestInfo) then
return false
end
if C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(info.itemID) then
return false
end
local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(info.itemID)
if classID ~= MISCELLANEOUS or subclassID ~= JUNK then
return false
end
if equipLoc ~= nil and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" then
return false
end
if C_Item.GetItemSpell(info.itemID) ~= nil then
return false
end
local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
return not (quest and (quest.isQuestItem or quest.questID))
end
function Bags.IsJunk(bag, slot, info, common)
if not info or info.hasNoValue or info.isLocked or not info.hyperlink then
return false
end
local quality = Enum and Enum.ItemQuality
if info.quality == (quality and quality.Poor or 0) then
return true
end
return common == true and info.quality == (quality and quality.Common or 1)
and commonJunk(bag, slot, info)
end
function Bags.CheapestJunk(price, common, accept)
local best, bestBag, bestSlot, bestInfo
local skip = {}
Bags.Each(function(bag, slot, info)
if skip[bag] == nil then
skip[bag] = not ordinary(bag)
end
if skip[bag] or not info then
return
end
if not (accept and accept(bag, slot, info) or not accept and Bags.IsJunk(bag, slot, info, common)) then
return
end
local each = price(info.hyperlink)
if type(each) ~= "number" or each <= 0 then
return
end
local value = each * (info.stackCount or 1)
if not best or value < best then
best, bestBag, bestSlot, bestInfo = value, bag, slot, info
end
end)
if not best then
return nil
end
return bestBag, bestSlot, bestInfo, best
end
local function isReagent(itemID)
if not (C_Item and C_Item.GetItemInfo) then
return false
end
return select(17, C_Item.GetItemInfo(itemID)) == true
end
function Bags.Room(itemID, stackSize)
if not (C_Container and C_Container.GetContainerNumFreeSlots) then
return 0
end
local family = C_Item and C_Item.GetItemFamily and C_Item.GetItemFamily(itemID)
family = type(family) == "number" and family or 0
local room = 0
local function count(bag)
local slots = C_Container.GetContainerNumFreeSlots(bag)
room = room + (type(slots) == "number" and slots or 0) * stackSize
for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
local info = C_Container.GetContainerItemInfo(bag, slot)
if info and info.itemID == itemID and not info.isLocked and (info.stackCount or 0) < stackSize then
room = room + stackSize - (info.stackCount or 0)
end
end
end
for bag = 0, Bags.LAST do
local _, bagFamily = C_Container.GetContainerNumFreeSlots(bag)
if bagFamily == nil or bagFamily == 0 or (family ~= 0 and bit and bit.band(family, bagFamily) ~= 0) then
count(bag)
end
end
if isReagent(itemID) then
count(Bags.REAGENT)
end
return room
end
-- Whether Item Lock (while on) protects this item: selling and deleting helpers skip it.
function ns.ItemLocked(itemID)
local lock = ns.modules and ns.modules.ItemLock
return itemID and lock and lock.enabled and lock.db and lock.db.locked and lock.db.locked[itemID] and true or false
end
