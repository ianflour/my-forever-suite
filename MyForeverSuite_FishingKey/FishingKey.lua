local _, ns = ...
local pairs, ipairs, type, tonumber, tostring, select, next, format, _G =
pairs, ipairs, type, tonumber, tostring, select, next, string.format, _G
local CreateFrame, InCombatLockdown, GetBindingKey, GetBindingText =
CreateFrame, InCombatLockdown, GetBindingKey, GetBindingText
local SetOverrideBinding, SetOverrideBindingClick, ClearOverrideBindings =
SetOverrideBinding, SetOverrideBindingClick, ClearOverrideBindings
local CursorHasItem, GetCursorInfo, IsInventoryItemLocked = CursorHasItem, GetCursorInfo, IsInventoryItemLocked
local C_Spell, C_Item, C_CVar, GameTooltip = C_Spell, C_Item, C_CVar, GameTooltip
local L = ns.L
local Equipment = ns.Equipment
local module = ns.NewModule("FishingKey", L.FISHINGKEY_DESC, {
enabled = false,
key = "SPACE",
gear = true,
interact = true,
louderBobber = ns.FishingSound.LOUDER,
musicVolume = ns.FishingSound.MUSIC_VOLUME,
button = false,
scale = 100,
x = 0,
y = -200,
chat = true,
saved = {},
worn = {},
})
module.perCharacter = { worn = true }
module.title = L.FISHINGKEY_TITLE
module.category = "automation"
module.presets = { developer = { options = { button = true } } }
module.added = "1.10.0"
ns.CVars.Track(module)
local BUTTON = "MyForeverSuiteFishingButton"
local BINDING = "CLICK " .. BUTTON .. ":RightButton"
BINDING_HEADER_MYFOREVERSUITE = ns.title
_G["BINDING_NAME_" .. BINDING] = L.FISHINGKEY_BINDING
local KEYS = {
{ "SPACE", L.FISHINGKEY_KEY_SPACE },
{ "BUTTON3", L.FISHINGKEY_KEY_BUTTON3 },
{ "BUTTON4", L.FISHINGKEY_KEY_BUTTON4 },
{ "BUTTON5", L.FISHINGKEY_KEY_BUTTON5 },
}
local function keyName(key)
for _, choice in ipairs(KEYS) do
if choice[1] == key then
return choice[2]
end
end
end
local function isModeKey(key)
for _, bound in ipairs({ GetBindingKey(BINDING) }) do
if bound == key then
return true
end
end
return false
end
module.notice = {
{
text = L.FISHINGKEY_NO_KEY, description = L.FISHINGKEY_NO_KEY_DESC,
button = L.FISHINGKEY_BIND, fn = ns.Keys.OpenBindings,
shown = function()
return module.db.enabled and not module.db.button and not GetBindingKey(BINDING)
end,
},
{
text = L.FISHINGKEY_SAME_KEY, description = L.FISHINGKEY_SAME_KEY_DESC,
button = L.FISHINGKEY_BIND, fn = ns.Keys.OpenBindings,
shown = function() return module.db.enabled and isModeKey(module.db.key) end,
},
{ text = L.FISHINGKEY_COMBAT, description = L.FISHINGKEY_COMBAT_DESC },
}
local louderOption, volumeOption = ns.FishingSound.Options()
module.options = {
{ key = "key", name = L.FISHINGKEY_KEY, description = L.FISHINGKEY_KEY_DESC, choices = KEYS },
{ key = "gear", name = L.FISHINGKEY_GEAR, description = L.FISHINGKEY_GEAR_DESC },
{ key = "interact", name = L.FISHINGKEY_INTERACT, description = L.FISHINGKEY_INTERACT_DESC },
louderOption,
volumeOption,
{ key = "button", name = L.FISHINGKEY_BUTTON, description = L.FISHINGKEY_BUTTON_DESC },
ns.ChatOption(L.FISHINGKEY_CHAT_DESC),
}
local FISHING = ns.Data.Spell("FISHING")
local GEAR = ns.GameData.New("fishingGear", ns.Data.fishingGear, { kind = "item", label = "Fishing Key gear" })
local MAINHAND, OFFHAND = 16, 17
local INTERACT = "softTargetInteract"
local INTERACT_ON = "3"
local PAD, KBM, ANY = 1, 2, 3
local REACH, REACH_YARDS = "SoftTargetInteractRange", 30
local RETRY = 0.5
local MAX_TRIES = 12
local LOGIN_DELAY = 2
local ICON = "Interface\\Icons\\Trade_Fishing"
local BUTTON_SIZE = 45
local ART_SIZE_X, ART_SIZE_Y = 46, 45
local MASK_SIZE = 64
local ART_MASK = "UI-HUD-ActionBar-IconFrame-Mask"
local ART_FRAME = "UI-HUD-ActionBar-IconFrame"
local ART_DOWN = "UI-HUD-ActionBar-IconFrame-Down"
local ART_GLOW = "UI-HUD-ActionBar-IconFrame-Mouseover"
local button
local owner
local toggle
local mode = false
local fishing = false
local fighting = false
local want
local tries = 0
local waiting = false
local editing = false
local retry = ns.Frames.Timer()
local step, setMode
local function poleWorn()
return Equipment.WeaponSubclass(MAINHAND) == Equipment.FISHING_POLE
end
local function locked(slot)
return ns.IsTrueOrSecret(IsInventoryItemLocked(slot))
end
local function isFishing(spellID)
if not spellID or not ns.IsReadable(spellID) then
return false
end
local name = C_Spell.GetSpellName(spellID)
return name ~= nil and name == C_Spell.GetSpellName(FISHING)
end
local function interactOn()
local value = tonumber(C_CVar.GetCVar(INTERACT) or "")
if not value then
return true
end
return value == ANY or value == (ns.Gamepad.On() and PAD or KBM)
end
local function holdSettings()
local db = module.db
local saved = db.saved
local on = module.enabled and mode
if on and db.interact then
if not interactOn() then
ns.CVars.Set(saved, INTERACT, INTERACT_ON)
local reach = tonumber(C_CVar.GetCVar(REACH) or "")
if reach and reach < REACH_YARDS then
ns.CVars.Set(saved, REACH, tostring(REACH_YARDS))
end
end
else
ns.CVars.Restore(saved, INTERACT)
ns.CVars.Restore(saved, REACH)
end
ns.FishingSound.Hold(module, on and db.louderBobber)
end
local function updateKeys()
ns.AfterCombat(function()
if not owner then
return
end
ClearOverrideBindings(owner)
local key = module.db.key
if not (module.enabled and mode) or fighting or not keyName(key) or isModeKey(key) then
return
end
if fishing then
SetOverrideBinding(owner, true, key, "INTERACTTARGET")
else
SetOverrideBindingClick(owner, true, key, BUTTON, "LeftButton")
end
end)
end
local function casts(mouseButton)
return module.enabled and mode and mouseButton == "LeftButton" and poleWorn()
end
local function updateButton()
ns.AfterCombat(function()
if button then
button:SetAttribute("spell", C_Spell.GetSpellName(FISHING))
button:SetAttribute("*type1", casts("LeftButton") and "spell" or nil)
end
end)
end
local function start(kind)
want = kind
tries = 0
step()
end
local function preClick(self, mouseButton, down)
if not module.enabled then
return
end
if not InCombatLockdown() then
self:SetAttribute("*type1", casts(mouseButton) and "spell" or nil)
end
if not down then
return
end
if mouseButton == "RightButton" then
setMode(not mode)
elseif mouseButton == "LeftButton" and mode and not poleWorn() then
start("fish")
end
end
local function wouldBind(info, link)
if info.isBound ~= false then
return false
end
local bindType = select(14, C_Item.GetItemInfo(link))
return bindType ~= 0
end
local function findPole()
local best, bestLevel, unbound
ns.Bags.Each(function(bag, slot, info)
local link = info and info.hyperlink
if not ns.IsText(link, true) then
return
end
local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
if classID ~= Equipment.WEAPON or subclassID ~= Equipment.FISHING_POLE then
return
end
if wouldBind(info, link) then
unbound = unbound or link
return
end
local level = Equipment.ItemLevel(link) or 0
if not best or level > bestLevel then
best = { bag = bag, slot = slot, link = link, locked = ns.IsTrueOrSecret(info.isLocked) }
bestLevel = level
end
end)
return best, unbound
end
local function isGear(link)
local itemID = C_Item.GetItemInfoInstant(link)
return itemID ~= nil and GEAR:Get(itemID) == true
end
local function remember(slot, put, worn)
module.db.worn[slot] = { put = put, back = worn and Equipment.ItemKey(worn) or false, link = worn }
end
local function putOn()
local db = module.db
if not poleWorn() then
local pole, unbound = findPole()
if not pole then
module:Print(unbound and format(L.FISHINGKEY_UNBOUND, unbound) or L.FISHINGKEY_NO_POLE)
return "stop"
end
local off = Equipment.Worn(OFFHAND)
if off then
if locked(OFFHAND) then
return "wait"
end
local done = Equipment.Unequip(OFFHAND)
if done == "full" then
module:Print(format(L.FISHINGKEY_BAGS_FULL, off))
return "stop"
elseif done then
db.worn[OFFHAND] = { put = false, back = Equipment.ItemKey(off), link = off }
end
return "wait"
end
if pole.locked or locked(MAINHAND) then
return "wait"
end
local worn = Equipment.Worn(MAINHAND)
if not Equipment.Swap(pole.bag, pole.slot, MAINHAND) then
return "stop"
end
remember(MAINHAND, Equipment.ItemKey(pole.link), worn)
return "wait"
end
if not db.gear then
return "done"
end
local moved, filled = false, {}
ns.Bags.Each(function(bag, slot, info)
local link = info and info.hyperlink
if not (ns.IsText(link, true) and isGear(link)) or wouldBind(info, link) then
return
end
local slots = Equipment.Slots(select(4, C_Item.GetItemInfoInstant(link)))
local invSlot = slots and slots[1]
local worn = invSlot and Equipment.Worn(invSlot)
if not invSlot or filled[invSlot] or (worn and isGear(worn)) then
return
end
filled[invSlot] = true
if ns.IsTrueOrSecret(info.isLocked) or locked(invSlot) then
moved = true
elseif Equipment.Swap(bag, slot, invSlot) then
remember(invSlot, Equipment.ItemKey(link), worn)
moved = true
end
end)
return moved and "wait" or "done"
end
local function putBack(slot)
local db = module.db
local record = db.worn[slot]
if type(record) ~= "table" then
db.worn[slot] = nil
return false
end
if locked(slot) then
return true
end
local worn = Equipment.Worn(slot)
if (worn and Equipment.ItemKey(worn) or false) ~= record.put then
db.worn[slot] = nil
return false
end
if record.back == false then
local done = Equipment.Unequip(slot)
if done == "full" then
db.worn[slot] = nil
module:Print(format(L.FISHINGKEY_BAGS_FULL, worn))
elseif done then
db.worn[slot] = nil
end
return done == true
end
local bag, bagSlot, itemLocked = ns.Bags.Each(function(b, s, info)
if info and Equipment.ItemKey(info.hyperlink) == record.back then
return b, s, ns.IsTrueOrSecret(info.isLocked)
end
end)
if not bag then
db.worn[slot] = nil
module:Print(format(L.FISHINGKEY_MISSING, ns.IsText(record.link, true) and record.link or record.back))
return false
elseif itemLocked then
return true
end
if Equipment.Swap(bag, bagSlot, slot) then
db.worn[slot] = nil
end
return true
end
local function putAllBack()
local db = module.db
if db.worn[MAINHAND] then
return putBack(MAINHAND) and "wait" or (next(db.worn) and "wait" or "done")
end
if db.worn[OFFHAND] then
if locked(MAINHAND) then
return "wait"
end
return putBack(OFFHAND) and "wait" or (next(db.worn) and "wait" or "done")
end
local moved = false
for slot in pairs(db.worn) do
local number = tonumber(slot)
if number then
moved = putBack(number) or moved
else
db.worn[slot] = nil
end
end
return (moved or next(db.worn)) and "wait" or "done"
end
local function finish()
local was = want
want = nil
tries = 0
retry:Cancel()
if was == "fish" and mode and not poleWorn() then
setMode(false)
end
end
step = function()
if not want then
return
end
if want == "fish" and not (module.enabled and mode) then
want = nil
return
end
local busy = ns.Units.PlayerBusy()
if busy == "combat" then
if not waiting then
waiting = true
ns.AfterCombat(function()
waiting = false
tries = 0
step()
end)
end
return
elseif busy == "dead" or busy == "taxi" then
return finish()
end
local result
if CursorHasItem() or GetCursorInfo() or (busy == "casting" and not (want == "normal" and fishing)) then
result = "wait"
elseif want == "fish" then
result = putOn()
else
result = putAllBack()
end
if result == "wait" and tries < MAX_TRIES then
tries = tries + 1
retry:Start(RETRY, step)
else
finish()
end
end
local function bindingText()
local key = GetBindingKey(BINDING)
if not key then
return ""
end
local short = ns.Providers.Get("shortKeybinds") and ns.Keys.Short(key)
return short or GetBindingText(key, nil, true)
end
local function drawToggle()
if not toggle then
return
end
toggle.icon:SetTexture(C_Spell.GetSpellTexture(FISHING) or ICON)
toggle:SetChecked(mode)
toggle.HotKey:SetText(bindingText())
toggle:SetShown(editing or (module.enabled and module.db.button))
end
local function onEnter(self)
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
GameTooltip:SetText(L.FISHINGKEY_BINDING)
GameTooltip:AddDoubleLine(L.FISHINGKEY_TOOLTIP_KEY, keyName(module.db.key) or "", 1, 1, 1, 1, 1, 1)
local green = _G.GREEN_FONT_COLOR
GameTooltip:AddLine(mode and L.FISHINGKEY_HINT_OFF or L.FISHINGKEY_HINT_ON, green.r, green.g, green.b)
GameTooltip:Show()
end
local function onLeave()
GameTooltip:Hide()
end
local function place()
if not toggle then
return
end
toggle:SetScale(module.db.scale / 100)
ns.EditMode.Place(toggle, module.db.x, module.db.y)
end
local function placeArt(texture)
texture:ClearAllPoints()
texture:SetPoint("TOPLEFT")
texture:SetSize(ART_SIZE_X, ART_SIZE_Y)
texture:SetDrawLayer("OVERLAY")
end
local function drawActionArt()
local mask = toggle:CreateMaskTexture()
mask:SetAtlas(ART_MASK)
mask:SetSize(MASK_SIZE, MASK_SIZE)
mask:SetPoint("CENTER", toggle.icon, "CENTER", 0, 0)
toggle.icon:AddMaskTexture(mask)
toggle:SetNormalAtlas(ART_FRAME)
placeArt(toggle:GetNormalTexture())
if ns.Frames.HasAtlas(ART_DOWN) then
toggle:SetPushedAtlas(ART_DOWN)
placeArt(toggle:GetPushedTexture())
end
toggle:SetHighlightAtlas(ART_GLOW, "ADD")
placeArt(toggle:GetHighlightTexture())
local checked = toggle:CreateTexture(nil, "OVERLAY")
checked:SetAtlas(ART_GLOW)
checked:SetBlendMode("ADD")
toggle:SetCheckedTexture(checked)
placeArt(checked)
end
local function drawSquareArt()
toggle:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
local checked = toggle:CreateTexture(nil, "OVERLAY")
checked:SetTexture("Interface\\Buttons\\CheckButtonHilight")
checked:SetBlendMode("ADD")
checked:SetAllPoints()
toggle:SetCheckedTexture(checked)
end
local function buildToggle()
toggle = CreateFrame("CheckButton", nil, UIParent)
toggle:SetSize(BUTTON_SIZE, BUTTON_SIZE)
toggle:SetFrameStrata("MEDIUM")
toggle:RegisterForClicks("LeftButtonUp")
toggle.icon = toggle:CreateTexture(nil, "BACKGROUND")
toggle.icon:SetAllPoints()
local has = ns.Frames.HasAtlas
if has(ART_MASK) and has(ART_FRAME) and has(ART_GLOW) then
drawActionArt()
else
drawSquareArt()
end
local text = CreateFrame("Frame", nil, toggle)
text:SetAllPoints()
toggle.HotKey = text:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
toggle.HotKey:SetPoint("TOPRIGHT", -4, -5)
toggle.HotKey:SetSize(BUTTON_SIZE - 8, 10)
toggle.HotKey:SetJustifyH("RIGHT")
toggle.HotKey:SetWordWrap(false)
toggle:SetScript("OnClick", function(self)
setMode(not mode)
if self:IsMouseOver() then
onEnter(self)
end
end)
toggle:SetScript("OnEnter", onEnter)
toggle:SetScript("OnLeave", onLeave)
toggle:Hide()
end
local function onEditMode(active)
editing = active and true or false
drawToggle()
end
local function updateToggle()
if module.enabled and module.db.button then
if not toggle then
buildToggle()
end
place()
ns.EditMode.RegisterModule(module, toggle, L.FISHINGKEY_BINDING, place, onEditMode)
elseif toggle then
ns.EditMode.Unregister(toggle)
editing = false
end
drawToggle()
end
setMode = function(on, quiet)
if on == mode then
return
end
mode = on
updateKeys()
updateButton()
holdSettings()
drawToggle()
if not quiet then
module:Print(on and format(L.FISHINGKEY_ON, keyName(module.db.key) or "") or L.FISHINGKEY_OFF)
end
start(on and "fish" or "normal")
end
local function onEquipment(_, slot)
if slot == MAINHAND then
updateButton()
end
end
local function onChannelStart(_, unit, _, spellID)
if unit == "player" and isFishing(spellID) then
fishing = true
updateKeys()
end
end
local function onChannelStop(_, unit)
if unit == "player" and fishing then
fishing = false
updateKeys()
end
end
local function onCombatStart()
fighting = true
updateKeys()
end
local function onCombatEnd()
fighting = false
updateKeys()
end
function module:OnEnable()
if not button then
button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
button:RegisterForClicks("AnyDown", "AnyUp")
button:SetScript("PreClick", preClick)
owner = CreateFrame("Frame")
ns.AfterCombat(function()
button:SetAttribute("useOnKeyDown", true)
end)
end
mode, fishing, fighting = false, false, InCombatLockdown() and true or false
self:On("PLAYER_EQUIPMENT_CHANGED", onEquipment)
self:On("UNIT_SPELLCAST_CHANNEL_START", onChannelStart)
self:On("UNIT_SPELLCAST_CHANNEL_STOP", onChannelStop)
self:On("PLAYER_REGEN_DISABLED", onCombatStart)
self:On("PLAYER_REGEN_ENABLED", onCombatEnd)
self:On("UPDATE_BINDINGS", drawToggle)
ns.CVars.RestoreAll(self.db.saved)
if next(self.db.worn) ~= nil then
want, tries = "normal", 0
retry:Start(LOGIN_DELAY, step)
end
updateButton()
updateKeys()
updateToggle()
end
function module:OnDisable()
setMode(false, true)
fishing = false
updateKeys()
updateButton()
ns.CVars.RestoreAll(self.db.saved)
updateToggle()
end
function module:OnOptionChanged(key)
if key == "key" then
updateKeys()
drawToggle()
elseif key == "interact" or key == "louderBobber" or key == "musicVolume" then
holdSettings()
elseif key == "button" then
updateToggle()
end
end
ns.Providers.OnChanged("shortKeybinds", function()
if module.enabled then
drawToggle()
end
end)
