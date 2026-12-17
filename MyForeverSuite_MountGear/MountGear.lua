local _, ns = ...
local pairs, select, type, tonumber, format = pairs, select, type, tonumber, string.format
local IsMounted, CursorHasItem, GetCursorInfo = IsMounted, CursorHasItem, GetCursorInfo
local PickupInventoryItem, IsInventoryItemLocked = PickupInventoryItem, IsInventoryItemLocked
local C_Container, C_Item = C_Container, C_Item
local L = ns.L
local module = ns.NewModule("MountGear", L.MOUNTGEAR_DESC, {
enabled = false,
trinket = true,
trinketSlot = "14",
trinketNoUse = true,
gloves = true,
boots = true,
instances = false,
chat = true,
worn = {},
})
module.perCharacter = { worn = true }
module.title = L.MOUNTGEAR_TITLE
module.category = "automation"
module.added = "1.10.0"
module.notice = { text = L.MOUNTGEAR_NOTICE, description = L.MOUNTGEAR_NOTICE_DESC }
module.options = {
{ key = "trinket", name = L.MOUNTGEAR_TRINKET, description = L.MOUNTGEAR_TRINKET_DESC },
{
key = "trinketSlot", name = L.MOUNTGEAR_TRINKET_SLOT, description = L.MOUNTGEAR_TRINKET_SLOT_DESC,
requires = "trinket",
choices = {
{ "13", L.MOUNTGEAR_TRINKET_UPPER },
{ "14", L.MOUNTGEAR_TRINKET_LOWER },
},
},
{
key = "trinketNoUse", name = L.MOUNTGEAR_TRINKET_NO_USE, description = L.MOUNTGEAR_TRINKET_NO_USE_DESC,
requires = "trinket",
},
{ key = "gloves", name = L.MOUNTGEAR_GLOVES, description = L.MOUNTGEAR_GLOVES_DESC },
{ key = "boots", name = L.MOUNTGEAR_BOOTS, description = L.MOUNTGEAR_BOOTS_DESC },
{ key = "instances", name = L.MOUNTGEAR_INSTANCES, description = L.MOUNTGEAR_INSTANCES_DESC },
ns.ChatOption(L.MOUNTGEAR_CHAT_DESC),
}
local TRINKETS = ns.GameData.New("mountSpeedTrinkets", ns.Data.mountSpeedTrinkets,
{ kind = "item", label = "Mount Speed Gear trinkets" })
local ENCHANTS = ns.GameData.New("mountSpeedEnchants", ns.Data.mountSpeedEnchants,
{ label = "Mount Speed Gear enchants" })
local HANDS, FEET, TRINKET1, TRINKET2 = 10, 8, 13, 14
local RETRY = 0.5
function module:IsAvailable()
return IsMounted and PickupInventoryItem and C_Container and C_Container.PickupContainerItem
and C_Item and C_Item.GetItemInfoInstant and true or false
end
local function fields(link)
local body = ns.IsText(link, true) and link:match("item:([^|]+)")
if not body then
return nil
end
local out = {}
for value in (body .. ":"):gmatch("([^:]*):") do
out[#out + 1] = value
end
return out
end
local itemKey = ns.Equipment.ItemKey
local function isMountGear(link, slot)
local parts = fields(link)
if not parts then
return false
end
if slot == TRINKET1 or slot == TRINKET2 then
return TRINKETS:Get(tonumber(parts[1])) == true
end
local enchant = tonumber(parts[2])
local equipLoc = enchant and select(4, C_Item.GetItemInfoInstant(link))
local wanted = enchant and ENCHANTS:Get(enchant)
return wanted ~= nil and wanted == equipLoc and (slot == HANDS and equipLoc == "INVTYPE_HAND"
or slot == FEET and equipLoc == "INVTYPE_FEET")
end
local function findInBags(test)
return ns.Bags.Each(function(bag, slot, info)
local link = info and info.hyperlink
if ns.IsText(link, true) and test(link) then
if info.isBound == false then
return nil
end
return bag, slot, link, ns.IsTrueOrSecret(info.isLocked)
end
end)
end
local swap = ns.Equipment.Swap
local retry = ns.Frames.Timer(module)
local MAX_TRIES = 10
local tries = 0
local afterCombat = false
local update
local function putOn(slot)
local worn = ns.Equipment.Worn(slot)
if worn and isMountGear(worn, slot) then
return false
end
local other = slot == TRINKET1 and TRINKET2 or slot == TRINKET2 and TRINKET1 or nil
local otherWorn = other and ns.Equipment.Worn(other)
if otherWorn and isMountGear(otherWorn, other) then
return false
end
local bag, bagSlot, link, locked = findInBags(function(candidate)
return isMountGear(candidate, slot)
end)
if not bag then
return false
elseif locked or ns.IsTrueOrSecret(IsInventoryItemLocked(slot)) then
return true
end
if not swap(bag, bagSlot, slot) then
return false
end
module.db.worn[slot] = { put = itemKey(link), back = worn and itemKey(worn) or false, link = worn }
return false
end
local function takeOff(slot)
local record = module.db.worn[slot]
if type(record) ~= "table" then
module.db.worn[slot] = nil
return false
end
local worn = ns.Equipment.Worn(slot)
if not worn or itemKey(worn) ~= record.put then
module.db.worn[slot] = nil
return false
end
if ns.IsTrueOrSecret(IsInventoryItemLocked(slot)) then
return true
end
if record.back == false then
local done = ns.Equipment.Unequip(slot)
if done == "full" then
module.db.worn[slot] = nil
module:Print(format(L.MOUNTGEAR_BAGS_FULL, worn))
elseif done then
module.db.worn[slot] = nil
end
return false
end
local bag, bagSlot, _, locked = findInBags(function(candidate)
return itemKey(candidate) == record.back
end)
if not bag then
module.db.worn[slot] = nil
module:Print(format(L.MOUNTGEAR_MISSING, ns.IsText(record.link, true) and record.link or record.back))
return false
elseif locked then
return true
end
if swap(bag, bagSlot, slot) then
module.db.worn[slot] = nil
end
return false
end
local function mounted()
if not ns.IsTrue(IsMounted()) then
return false
end
return module.db.instances or not ns.Instances.Here()
end
local function ownTrinket(db, slot)
local worn = ns.Equipment.Worn(slot)
local record = db.worn[slot]
if type(record) == "table" and worn and itemKey(worn) == record.put then
return record.back ~= false and record.link or nil
end
return worn
end
local function trinketCost(link)
if not link then
return 0
end
return ns.Equipment.HasUse(link) == false and 1 or 2
end
local function trinketSlot(db)
local chosen = tonumber(db.trinketSlot) == TRINKET1 and TRINKET1 or TRINKET2
if not db.trinketNoUse then
return chosen
end
local other = chosen == TRINKET1 and TRINKET2 or TRINKET1
if trinketCost(ownTrinket(db, other)) < trinketCost(ownTrinket(db, chosen)) then
return other
end
return chosen
end
local function slots(db)
local out = {}
if db.trinket then
out[trinketSlot(db)] = true
end
if db.gloves then
out[HANDS] = true
end
if db.boots then
out[FEET] = true
end
return out
end
update = function()
local busy = ns.Units.PlayerBusy()
if busy == "combat" then
if not afterCombat then
afterCombat = true
ns.AfterCombat(function()
afterCombat = false
if module.enabled then
tries = 0
update()
end
end)
end
return
elseif busy == "casting" or CursorHasItem() or GetCursorInfo() then
retry:Start(RETRY, update)
return
elseif busy then
return
end
local db = module.db
local wanted = mounted() and slots(db) or {}
local again = false
for slot in pairs(db.worn) do
local number = tonumber(slot)
if number and not wanted[number] then
again = takeOff(number) or again
elseif not number then
db.worn[slot] = nil
end
end
for slot in pairs(wanted) do
if not db.worn[slot] then
again = putOn(slot) or again
end
end
if again and tries < MAX_TRIES then
tries = tries + 1
retry:Start(RETRY, update)
end
end
local queue = ns.Frames.Coalesce(function()
tries = 0
update()
end, 0.1, module)
function module:OnEnable()
self:On("PLAYER_MOUNT_DISPLAY_CHANGED", queue)
self:On("PLAYER_ENTERING_WORLD", queue)
self:On("PLAYER_CONTROL_GAINED", queue)
self:On("PLAYER_ALIVE", queue)
self:On("PLAYER_UNGHOST", queue)
queue()
end
function module:OnDisable()
retry:Cancel()
if ns.Units.PlayerBusy() or CursorHasItem() then
return
end
for slot in pairs(self.db.worn) do
local number = tonumber(slot)
if number then
takeOff(number)
end
end
end
function module:OnOptionChanged()
queue()
end
