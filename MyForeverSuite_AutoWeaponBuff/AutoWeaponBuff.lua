local _, ns = ...
local C_Item, C_Container, C_PaperDollInfo = C_Item, C_Container, C_PaperDollInfo
local GetInventoryItemID, GetWeaponEnchantInfo, GetTime = GetInventoryItemID, GetWeaponEnchantInfo, GetTime
local GetActionInfo, InCombatLockdown = GetActionInfo, InCombatLockdown
local pairs, select, setmetatable, tostring, type = pairs, select, setmetatable, tostring, type
local floor = math.floor
local L = ns.L
local module = ns.NewModule("AutoWeaponBuff", L.AUTOWEAPONBUFF_DESC, {
enabled = false,
warnNoFit = true,
printSteps = false,
})
module.title = L.AUTOWEAPONBUFF_TITLE
module.category = "automation"
module.presets = { developer = { enabled = true } }
module.added = "0.8.0"
module.notice = {
{ text = L.AUTOWEAPONBUFF_NOTICE, description = L.AUTOWEAPONBUFF_NOTICE_DESC },
ns.Gamepad.LimitedNotice(),
}
module.options = {
{
key = "warnNoFit",
name = L.AUTOWEAPONBUFF_WARN,
description = L.AUTOWEAPONBUFF_WARN_DESC,
added = "0.8.2",
},
{
key = "printSteps",
name = L.AUTOWEAPONBUFF_PRINT,
description = L.AUTOWEAPONBUFF_PRINT_DESC,
debug = true,
section = L.DEBUG_SECTION_LOGGING,
},
}
local MAINHAND, OFFHAND = 16, 17
local WEAPON, FISHING_POLE = ns.Equipment.WEAPON, ns.Equipment.FISHING_POLE
local BUFFS = ns.GameData.New("weaponBuffs", ns.TableData and ns.TableData.weaponBuffs or {},
{ kind = "item", label = "Auto Weapon Buff items" })
local NAMED = { sharp = 33219, blunt = 9264, melee = 173555, pole = 1048576 }
function module:IsAvailable()
return ns.BagClicks.IsAvailable() and C_Item and C_Item.GetItemInfoInstant and GetInventoryItemID
and true or false
end
local weaponSubclass = ns.Equipment.WeaponSubclass
local function fits(entry, slot)
local subclassID = weaponSubclass(slot)
if not subclassID then
return false
elseif not entry then
return nil
end
local mask = entry
if type(entry) == "table" then
if entry[subclassID] then
return slot == MAINHAND or subclassID ~= FISHING_POLE
end
mask = entry.kind
end
mask = NAMED[mask] or mask
if type(mask) ~= "number" then
return nil
elseif subclassID == FISHING_POLE and slot ~= MAINHAND then
return false
end
return floor(mask / 2 ^ subclassID) % 2 == 1
end
local function buffLeft(slot)
local left
if C_Item.GetWeaponEnchantInfo then
local enchants = C_Item.GetWeaponEnchantInfo(slot - MAINHAND)
for _, enchant in pairs(enchants or {}) do
if ns.IsTrueOrSecret(enchant.hasEnchant) then
local timeLeft = enchant.timeLeft or 0
if not ns.IsReadable(timeLeft) then
return 0
end
if not left or timeLeft < left then
left = timeLeft
end
end
end
elseif C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
local info = C_PaperDollInfo.GetTemporaryEnchantmentInfo(slot)
left = info and (info.remainingTimeMs or 0)
elseif GetWeaponEnchantInfo then
local hasMain, mainLeft, _, _, hasOff, offLeft = GetWeaponEnchantInfo()
if slot == MAINHAND then
left = hasMain and (mainLeft or 0) or nil
else
left = hasOff and (offLeft or 0) or nil
end
end
if left ~= nil and not ns.IsReadable(left) then
return 0
end
return left
end
local function pickSlot(entry)
local main, off = fits(entry, MAINHAND), fits(entry, OFFHAND)
if main and off then
local mainLeft, offLeft = buffLeft(MAINHAND), buffLeft(OFFHAND)
if mainLeft and (not offLeft or offLeft < mainLeft) then
return OFFHAND
end
return MAINHAND
end
return main and MAINHAND or off and OFFHAND or nil
end
local function noneFits(entry)
return fits(entry, MAINHAND) == false and fits(entry, OFFHAND) == false
end
local function describe(entry)
if type(entry) == "table" then
return entry.kind or "learned"
end
return entry
end
local function warnNoFit(bag, slot)
local itemID = C_Container.GetContainerItemID(bag, slot)
local name = itemID and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
ns.Frames.ErrorMessage(name and L.AUTOWEAPONBUFF_WARN_TEXT:format(name) or L.AUTOWEAPONBUFF_WARN_TEXT_ANY)
end
local function match(itemID)
local entry = BUFFS:Get(itemID)
if entry and (fits(entry, MAINHAND) or fits(entry, OFFHAND) or module.db.warnNoFit and noneFits(entry)) then
return entry
end
end
local function click(overlay, entry, bag, slot, down)
local target = pickSlot(entry)
local warn = not target and module.db.warnNoFit and noneFits(entry)
if target then
overlay:SetAttribute("type2", "item")
overlay:SetAttribute("item", bag .. " " .. slot)
end
overlay:SetAttribute("target-slot", target)
if warn and not down then
warnNoFit(bag, slot)
end
if not down and module.db.printSteps then
ns.Print(L.AUTOWEAPONBUFF_PRINT_LINE:format(tostring(C_Container.GetContainerItemLink(bag, slot)),
describe(entry), tostring(target)))
end
return target ~= nil or warn
end
local overlays = ns.BagClicks.New(module, match, click)
local function buffID(slot)
local id
if C_Item.GetWeaponEnchantInfo then
for _, enchant in pairs(C_Item.GetWeaponEnchantInfo(slot - MAINHAND) or {}) do
if ns.IsTrue(enchant.hasEnchant) then
id = enchant.enchantID
break
end
end
elseif GetWeaponEnchantInfo then
id = select(slot == MAINHAND and 4 or 8, GetWeaponEnchantInfo())
end
return ns.IsReadable(id) and id or nil
end
local function snapshot(slot)
return { left = buffLeft(slot), id = buffID(slot) }
end
local function refreshed(before, now)
if now.left == nil then
return false
elseif before.left == nil then
return true
elseif now.id and before.id and now.id ~= before.id then
return true
end
return now.left > before.left
end
local pending
local function remember(itemID)
if not itemID or not C_Item.GetItemSpell then
return
end
local _, spellID = C_Item.GetItemSpell(itemID)
if not spellID or not ns.IsReadable(spellID) then
return
end
pending = { itemID = itemID, spellID = spellID, time = GetTime(),
[MAINHAND] = snapshot(MAINHAND), [OFFHAND] = snapshot(OFFHAND) }
end
local function onUse(bag, slot)
remember(C_Container.GetContainerItemID(bag, slot))
end
local function onUseAction(action)
if not (action and ns.IsReadable(action) and GetActionInfo) then
return
end
local kind, itemID = GetActionInfo(action)
if ns.IsReadable(kind) and kind == "item" and ns.IsReadable(itemID) then
remember(itemID)
end
end
local function learn(used)
for slot = MAINHAND, OFFHAND do
local subclassID = weaponSubclass(slot)
if subclassID and refreshed(used[slot], snapshot(slot)) then
local entry = BUFFS:Get(used.itemID)
if fits(entry, slot) then
return
end
local learned = { kind = type(entry) ~= "table" and entry or nil }
if type(entry) == "table" then
for key, value in pairs(entry) do
learned[key] = value
end
end
learned[subclassID] = true
BUFFS:Learn(used.itemID, learned)
overlays:Refresh()
if module.db.printSteps then
local weapon = C_Item.GetItemSubClassInfo and C_Item.GetItemSubClassInfo(WEAPON, subclassID)
ns.Print(L.AUTOWEAPONBUFF_LEARNED_LINE:format(
tostring(C_Item.GetItemNameByID and C_Item.GetItemNameByID(used.itemID) or used.itemID),
tostring(weapon or subclassID)))
end
return
end
end
end
local learnTimer = ns.Frames.Timer(module)
local function onCast(_, unit, _, spellID)
if not (pending and ns.IsReadable(unit) and ns.IsReadable(spellID)) or unit ~= "player"
or spellID ~= pending.spellID then
return
end
local used = pending
pending = nil
if GetTime() - used.time > 60 then
return
end
learnTimer:Start(1, function()
learn(used)
end)
end
local targeted = setmetatable({}, { __mode = "k" })
local function setTarget(button, slot)
if targeted[button] ~= slot and not InCombatLockdown() then
button:SetAttribute("target-slot", slot)
targeted[button] = slot
end
end
local function actionTarget(button)
local kind, itemID = ns.ActionButtons.Content(button)
local entry = kind == "item" and BUFFS:Get(itemID)
if not entry then
return nil
end
return pickSlot(entry), entry, itemID
end
local function updateButton(button)
setTarget(button, module.enabled and actionTarget(button) or nil)
end
local updateBars = ns.Frames.Coalesce(function()
ns.ActionButtons.Each(updateButton, true)
end, nil, module)
local function clearBars()
for button in pairs(targeted) do
setTarget(button, nil)
end
end
local function onActionPreClick(button, _, down)
if InCombatLockdown() then
return
end
updateButton(button)
if not down and module.db.printSteps then
local target, entry, itemID = actionTarget(button)
if entry then
ns.Print(L.AUTOWEAPONBUFF_PRINT_LINE:format(
tostring(C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID) or itemID),
describe(entry), tostring(target)))
end
end
end
local function onInventoryChanged(_, unit)
if unit == "player" then
updateBars()
end
end
local BAR_EVENTS = { "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
"UPDATE_SHAPESHIFT_FORM", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_REGEN_ENABLED" }
function module:OnEnable()
overlays:Enable()
self:On("PLAYER_EQUIPMENT_CHANGED", overlays.refresh)
self:Hook(C_Container, "UseContainerItem", onUse)
self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onCast)
if GetActionInfo then
ns.ActionButtons.Each(function(button)
self:HookScript(button, "PreClick", onActionPreClick)
end, true)
ns.ActionButtons.Watch(self, updateBars)
for _, event in pairs(BAR_EVENTS) do
if ns.HasEvent(event) then
self:On(event, updateBars)
end
end
self:On("UNIT_INVENTORY_CHANGED", onInventoryChanged)
self:On("PLAYER_REGEN_DISABLED", clearBars)
self:Hook("UseAction", onUseAction)
updateBars()
end
end
function module:OnOptionChanged(key)
if key == "warnNoFit" then
overlays:Refresh()
end
end
function module:OnDisable()
overlays:Disable()
ns.AfterCombat(function()
if not module.enabled then
clearBars()
end
end)
end
