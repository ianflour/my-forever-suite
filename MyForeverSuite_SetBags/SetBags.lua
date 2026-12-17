local _, ns = ...
local format, ipairs, pairs = string.format, ipairs, pairs
local C_Container, C_EquipmentSet, InCombatLockdown = C_Container, C_EquipmentSet, InCombatLockdown
local L = ns.L
local module = ns.NewModule("SetBags", L.SETBAGS_DESC, {
enabled = false,
chat = true,
bags = {},
})
module.title = L.SETBAGS_TITLE
module.category = "items"
module.perCharacter = { bags = true }
module.options = {
ns.ChatOption(L.SETBAGS_CHAT_DESC),
}
local function sets()
local list = {}
if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs) then
return list
end
for _, id in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
local name = C_EquipmentSet.GetEquipmentSetInfo(id)
if ns.IsText(name, true) then
list[#list + 1] = { name = name, id = id }
end
end
return list
end
local function bagName(bag)
local name = C_Container.GetBagName and C_Container.GetBagName(bag)
return ns.IsText(name, true) and name or format(L.SETBAGS_BAG, bag)
end
local function wantedBags()
local wanted = {}
for _, set in ipairs(sets()) do
local bag = module.db.bags[set.name]
if bag then
for _, itemID in pairs(C_EquipmentSet.GetItemIDs(set.id) or {}) do
if type(itemID) == "number" and itemID > 0 and not wanted[itemID] then
wanted[itemID] = bag
end
end
end
end
return wanted
end
local function freeSlot(bag)
for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
if not C_Container.GetContainerItemID(bag, slot) then
return slot
end
end
end
local moved = 0
local function moveOne()
if not module.enabled or InCombatLockdown() or GetCursorInfo() then
return false
end
local wanted = wantedBags()
if not next(wanted) then
return false
end
for bag = 0, ns.Bags.LAST do
for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
local itemID = C_Container.GetContainerItemID(bag, slot)
local target = itemID and wanted[itemID]
if target and target ~= bag then
local info = C_Container.GetContainerItemInfo(bag, slot)
local free = freeSlot(target)
if free and not (info and info.isLocked) then
C_Container.PickupContainerItem(bag, slot)
C_Container.PickupContainerItem(target, free)
if GetCursorInfo() then
ClearCursor()
end
moved = moved + 1
return true
end
end
end
end
return false
end
local function sortSets()
if moveOne() then
return
end
if moved > 0 then
module:Print(format(L.SETBAGS_MOVED, moved))
moved = 0
end
end
local sortSoon = ns.Frames.Coalesce(sortSets, 0.3, module)
local function assign(name, bag)
module.db.bags[name] = bag
if bag then
module:Print(format(L.SETBAGS_ASSIGNED, name, bagName(bag)))
end
sortSoon()
end
local function addSetEntries(root, bag)
local list = sets()
if #list == 0 then
return
end
root:CreateTitle(L.SETBAGS_MENU_TITLE)
for _, set in ipairs(list) do
root:CreateCheckbox(set.name, function()
return module.db.bags[set.name] == bag
end, function()
assign(set.name, module.db.bags[set.name] ~= bag and bag or nil)
end)
end
end
local function openAssignMenu()
ns.Menus.Open(UIParent, function(_, root)
root:CreateTitle(L.SETBAGS_TITLE)
local list = sets()
if #list == 0 then
root:CreateButton(L.SETBAGS_NO_SETS, function() end)
return
end
for _, set in ipairs(list) do
local entry = root:CreateButton(set.name)
entry:CreateRadio(L.SETBAGS_NONE, function()
return module.db.bags[set.name] == nil
end, function()
assign(set.name, nil)
end)
for bag = 1, ns.Bags.LAST do
entry:CreateRadio(bagName(bag), function()
return module.db.bags[set.name] == bag
end, function()
assign(set.name, bag)
end)
end
end
end)
end
local function onBagMenu(owner, root)
if not module.enabled then
return
end
local frame = owner and (owner.GetBagID and owner or owner:GetParent())
local bag = frame and frame.GetBagID and frame:GetBagID()
if type(bag) == "number" and bag >= 1 and bag <= ns.Bags.LAST then
root:CreateDivider()
addSetEntries(root, bag)
end
end
local menuAdded
local function addToMenus()
if not menuAdded and Menu and Menu.ModifyMenu then
menuAdded = true
Menu.ModifyMenu("MENU_CONTAINER_FRAME", onBagMenu)
end
end
local function onSetsChanged()
local names = {}
for _, set in ipairs(sets()) do
names[set.name] = true
end
for name in pairs(module.db.bags) do
if not names[name] then
module.db.bags[name] = nil
end
end
sortSoon()
end
function module:IsAvailable()
return C_EquipmentSet ~= nil and C_EquipmentSet.GetEquipmentSetIDs ~= nil
end
function module:OnEnable()
addToMenus()
self:On("BAG_UPDATE_DELAYED", sortSoon)
self:On("PLAYER_REGEN_ENABLED", sortSoon)
self:On("EQUIPMENT_SETS_CHANGED", onSetsChanged)
if C_Container.SortBags then
self:Hook(C_Container, "SortBags", function()
C_Timer.After(1.5, sortSoon)
end)
end
sortSoon()
end
module.actions = {
{
name = L.SETBAGS_ASSIGN, button = L.SETBAGS_ASSIGN_BUTTON, description = L.SETBAGS_ASSIGN_DESC,
fn = openAssignMenu,
},
{
name = L.SETBAGS_SORT, button = L.SETBAGS_SORT_BUTTON, description = L.SETBAGS_SORT_DESC,
fn = sortSoon,
},
}
