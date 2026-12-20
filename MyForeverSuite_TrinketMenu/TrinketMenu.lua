local _, ns = ...
local ipairs, pairs, type, format, max = ipairs, pairs, type, string.format, math.max
local CreateFrame, UIParent, GameTooltip, InCombatLockdown = CreateFrame, UIParent, GameTooltip, InCombatLockdown
local L = ns.L
-- Two buttons with your trinkets: click to use one, hover to pick another from your bags. A
-- trinket picked in combat (or while dead or casting) is queued and put on as soon as it can be.
-- Optionally, out of combat, a used on-use trinket is swapped for one in your bags that's ready.
local module = ns.NewModule("TrinketMenu", L.TRINKETMENU_DESC, {
enabled = false,
menu = "hover",
rotate = false,
tooltips = true,
vertical = false,
x = 0,
y = -200,
scale = 100,
})
module.title = L.TRINKETMENU_TITLE
module.category = "character"
module.added = "1.12.0"
module.options = {
{ key = "menu", name = L.TRINKETMENU_MENU, description = L.TRINKETMENU_MENU_DESC, choices = {
{ "hover", L.TRINKETMENU_MENU_HOVER }, { "shift", L.TRINKETMENU_MENU_SHIFT }, { "never", L.TRINKETMENU_MENU_NEVER },
} },
{ key = "rotate", name = L.TRINKETMENU_ROTATE, description = L.TRINKETMENU_ROTATE_DESC },
{ key = "tooltips", name = L.TRINKETMENU_TOOLTIPS, description = L.TRINKETMENU_TOOLTIPS_DESC },
{ key = "vertical", name = L.TRINKETMENU_VERTICAL, description = L.TRINKETMENU_VERTICAL_DESC },
}
local SLOTS = { 13, 14 }
local SIZE, GAP = 36, 4
local ROTATE_AFTER = 30

local function api(name)
return _G[name]
end
local function itemInfo(item)
local GetItemInfoInstant = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or api("GetItemInfoInstant")
if not (GetItemInfoInstant and item) then
return nil
end
local id, _, _, equipLoc, icon = GetItemInfoInstant(item)
return id, equipLoc, icon
end
-- An item's use spell, if it has one.
local function useSpell(item)
local GetItemSpell = (_G.C_Item and _G.C_Item.GetItemSpell) or api("GetItemSpell")
return GetItemSpell and ns.IsText((GetItemSpell(item))) or false
end
-- The trinkets in your bags: { id, link, icon, bag, slot }, without repeats.
function module.BagTrinkets()
local list, seen = {}, {}
local C = _G.C_Container
if not (C and C.GetContainerNumSlots) then
return list
end
for bag = 0, _G.NUM_BAG_SLOTS or 4 do
for slot = 1, C.GetContainerNumSlots(bag) or 0 do
local info = C.GetContainerItemInfo(bag, slot)
local id = type(info) == "table" and info.itemID
if id and not seen[id] then
local _, equipLoc, icon = itemInfo(id)
if equipLoc == "INVTYPE_TRINKET" then
seen[id] = true
list[#list + 1] = { id = id, link = info.hyperlink, icon = info.iconFileID or icon, bag = bag, slot = slot }
end
end
end
end
table.sort(list, function(a, b)
return a.id < b.id
end)
return list
end
-- Seconds left on a cooldown (0 when ready).
local function left(start, duration, enable)
if not (ns.IsNumber(start) and ns.IsNumber(duration)) or start == 0 or duration == 0 or enable == 0 then
return 0
end
return max(0, start + duration - GetTime())
end
local function slotCooldown(slot)
return left(GetInventoryItemCooldown("player", slot))
end
local function itemCooldown(id)
local get = (_G.C_Container and _G.C_Container.GetItemCooldown) or api("GetItemCooldown")
return get and left(get(id)) or 0
end

-- Queue: the trinket waiting for each slot.
local queued = {}
module.queued = queued
local function canEquip()
return not InCombatLockdown() and not ns.IsTrueOrSecret(UnitIsDeadOrGhost("player"))
and not ns.Units.PlayerCasting()
end
-- Where a trinket is: "worn" and its slot, or "bag" with bag and slot.
local function find(id)
for _, slot in ipairs(SLOTS) do
if GetInventoryItemID("player", slot) == id then
return "worn", slot
end
end
for _, t in ipairs(module.BagTrinkets()) do
if t.id == id then
return "bag", t.bag, t.slot
end
end
end
local function pickupBag(bag, slot)
local C = _G.C_Container
local pickup = (C and C.PickupContainerItem) or api("PickupContainerItem")
if pickup then
pickup(bag, slot)
return true
end
end
-- Puts a trinket on by moving it with the cursor, as the game client has no equip-by-name
-- function for addons. Whatever is still on the cursor afterwards goes back where it came from.
local function swap(id, slot)
local PickupInventoryItem, CursorHasItem = api("PickupInventoryItem"), api("CursorHasItem")
if not (PickupInventoryItem and CursorHasItem) or CursorHasItem() then
return false
end
local where, a, b = find(id)
if where == "worn" then
PickupInventoryItem(a)
PickupInventoryItem(slot)
if CursorHasItem() then
PickupInventoryItem(a)
end
elseif where == "bag" then
if not pickupBag(a, b) then
return false
end
PickupInventoryItem(slot)
if CursorHasItem() then
pickupBag(a, b)
end
else
return false
end
return true
end
local draw
local function equip(id, slot)
if GetInventoryItemID("player", slot) == id then
queued[slot] = nil
return true
end
if not canEquip() then
queued[slot] = id
return false
end
queued[slot] = nil
if not swap(id, slot) then
local equipByName = (_G.C_Item and _G.C_Item.EquipItemByName) or api("EquipItemByName")
if equipByName then
equipByName(id, slot)
end
end
return true
end
module.equip = equip
local function flush()
for _, slot in ipairs(SLOTS) do
if queued[slot] then
equip(queued[slot], slot)
end
end
if draw then
draw()
end
end
module.flush = flush
-- After a used on-use trinket: the ready on-use trinket from the bags to put on instead.
function module.Rotation(slot)
if not canEquip() or queued[slot] then
return nil
end
local worn = GetInventoryItemID("player", slot)
if not (worn and useSpell(worn)) or slotCooldown(slot) <= ROTATE_AFTER then
return nil
end
local other = GetInventoryItemID("player", slot == 13 and 14 or 13)
for _, t in ipairs(module.BagTrinkets()) do
if t.id ~= other and useSpell(t.id) and itemCooldown(t.id) == 0 then
return t.id
end
end
end
local function rotate()
if not module.db.rotate then
return
end
for _, slot in ipairs(SLOTS) do
local id = module.Rotation(slot)
if id then
equip(id, slot)
end
end
end

-- The buttons.
local bar, buttons, menu, menuButtons, menuSlot
local function showTooltip(owner, slot, id)
if not module.db.tooltips then
return
end
GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
if slot then
GameTooltip:SetInventoryItem("player", slot)
else
GameTooltip:SetItemByID(id)
end
GameTooltip:Show()
end
local function hideMenu()
if menu then
menu:Hide()
end
menuSlot = nil
end
local function overMenu()
return menu and menu:IsShown() and (menu:IsMouseOver() or (menuSlot and buttons[menuSlot]:IsMouseOver()))
end
local function newMenuButton(i)
local b = CreateFrame("Button", nil, menu)
b:SetSize(SIZE, SIZE)
b.icon = b:CreateTexture(nil, "ARTWORK")
b.icon:SetAllPoints()
b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
b.cooldown:SetAllPoints()
b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
b:SetScript("OnClick", function(self, mouse)
local slot = menuSlot or 13
if mouse == "RightButton" then
slot = slot == 13 and 14 or 13
end
if not equip(self.id, slot) then
module:Print(format(L.TRINKETMENU_QUEUED, self.link or "?"))
end
hideMenu()
draw()
end)
b:SetScript("OnEnter", function(self)
showTooltip(self, nil, self.id)
end)
b:SetScript("OnLeave", function()
GameTooltip:Hide()
end)
menuButtons[i] = b
return b
end
local function showMenu(i)
local list = module.BagTrinkets()
if #list == 0 then
hideMenu()
return
end
menuSlot = SLOTS[i]
local anchor = buttons[menuSlot]
local perRow = 4
for n, t in ipairs(list) do
local b = menuButtons[n] or newMenuButton(n)
b.id, b.link = t.id, t.link
b.icon:SetTexture(t.icon)
local get = _G.C_Container and _G.C_Container.GetItemCooldown
if get then
local start, duration, enable = get(t.id)
if ns.IsNumber(start) and ns.IsNumber(duration) and enable ~= 0 then
b.cooldown:SetCooldown(start, duration)
end
end
b:ClearAllPoints()
local col, row = (n - 1) % perRow, math.floor((n - 1) / perRow)
b:SetPoint("BOTTOMLEFT", menu, "BOTTOMLEFT", 6 + col * (SIZE + GAP), 6 + row * (SIZE + GAP))
b:Show()
end
for n = #list + 1, #menuButtons do
menuButtons[n]:Hide()
end
local cols = math.min(#list, perRow)
local rows = math.ceil(#list / perRow)
menu:SetSize(12 + cols * SIZE + (cols - 1) * GAP, 12 + rows * SIZE + (rows - 1) * GAP)
menu:ClearAllPoints()
menu:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", -6, 0)
menu:Show()
end
module.showMenu = showMenu
local function onEnter(self)
showTooltip(self, self.slot)
local mode = module.db.menu
if mode == "hover" or (mode == "shift" and IsShiftKeyDown()) then
showMenu(self.index)
end
end
local function newButton(i)
local slot = SLOTS[i]
local b = CreateFrame("Button", "MyForeverSuiteTrinket" .. i, bar, "SecureActionButtonTemplate")
b.slot, b.index = slot, i
b:SetSize(SIZE, SIZE)
b:RegisterForClicks("AnyUp", "AnyDown")
b:SetAttribute("type", "item")
b:SetAttribute("item", tostring(slot))
b.icon = b:CreateTexture(nil, "BORDER")
b.icon:SetAllPoints()
b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
b:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
b.cooldown:SetAllPoints()
b.queued = b:CreateTexture(nil, "OVERLAY")
b.queued:SetSize(SIZE / 2, SIZE / 2)
b.queued:SetPoint("BOTTOMRIGHT", 2, -2)
b:SetScript("OnEnter", onEnter)
b:SetScript("OnLeave", function()
GameTooltip:Hide()
end)
return b
end
draw = function()
if not buttons then
return
end
for _, slot in ipairs(SLOTS) do
local b = buttons[slot]
local icon = GetInventoryItemTexture("player", slot)
b.icon:SetTexture(icon or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket")
b.icon:SetDesaturated(icon == nil)
local start, duration, enable = GetInventoryItemCooldown("player", slot)
if ns.IsNumber(start) and ns.IsNumber(duration) and enable ~= 0 and duration > 0 then
b.cooldown:SetCooldown(start, duration)
else
b.cooldown:Clear()
end
local q = queued[slot]
if q then
local _, _, qIcon = itemInfo(q)
b.queued:SetTexture(qIcon)
b.queued:Show()
else
b.queued:Hide()
end
end
end
local function layout()
if not bar or InCombatLockdown() then
return
end
local first, second = buttons[13], buttons[14]
first:ClearAllPoints()
second:ClearAllPoints()
first:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
if module.db.vertical then
second:SetPoint("TOPLEFT", first, "BOTTOMLEFT", 0, -GAP)
bar:SetSize(SIZE, SIZE * 2 + GAP)
else
second:SetPoint("TOPLEFT", first, "TOPRIGHT", GAP, 0)
bar:SetSize(SIZE * 2 + GAP, SIZE)
end
bar:SetScale(module.db.scale / 100)
ns.EditMode.Place(bar, module.db.x, module.db.y)
end
local function build()
bar = CreateFrame("Frame", "MyForeverSuiteTrinketMenu", UIParent)
bar:SetFrameStrata("MEDIUM")
bar:SetPoint("CENTER", 0, -180)
buttons = {}
for i, slot in ipairs(SLOTS) do
buttons[slot] = newButton(i)
end
menu = CreateFrame("Frame", nil, UIParent)
menu:SetFrameStrata("DIALOG")
menu.box = ns.Frames.StyledBox(menu)
menu.box:SetAllPoints()
ns.Frames.StyleBox(menu.box, true, 90)
menu:Hide()
menuButtons = {}
-- The flyout stays while the mouse is on it or its button.
menu:SetScript("OnUpdate", function(self, elapsed)
self.wait = (self.wait or 0) + elapsed
if self.wait < 0.2 then
return
end
self.wait = 0
if not overMenu() then
hideMenu()
end
end)
end
module.draw = function()
draw()
end

function module:OnEnable()
self:On("PLAYER_EQUIPMENT_CHANGED", function()
draw()
end)
self:On("BAG_UPDATE_COOLDOWN", function()
draw()
end)
self:On("ACTIONBAR_UPDATE_COOLDOWN", function()
draw()
end)
self:On("PLAYER_REGEN_ENABLED", function()
C_Timer.After(0.2, function()
flush()
rotate()
end)
end)
self:On("PLAYER_UNGHOST", flush)
self:On("PLAYER_ALIVE", flush)
self:On("UNIT_SPELLCAST_STOP", function(_, unit)
if unit == "player" then
flush()
end
end)
self:On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit)
if unit == "player" and module.db.rotate then
C_Timer.After(1, rotate)
end
end)
ns.AfterCombat(function()
if not module.enabled then
return
end
if not bar then
build()
end
layout()
bar:Show()
ns.EditMode.RegisterModule(module, bar, L.TRINKETMENU_TITLE, layout)
draw()
end)
end
function module:OnDisable()
wipe(queued)
hideMenu()
ns.AfterCombat(function()
if bar and not module.enabled then
bar:Hide()
ns.EditMode.Unregister(bar)
end
end)
end
function module:OnOptionChanged(key)
if key == "vertical" then
ns.AfterCombat(layout)
end
end
