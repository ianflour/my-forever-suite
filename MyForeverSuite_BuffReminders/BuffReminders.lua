local _, ns = ...
local ipairs, pairs, format, floor = ipairs, pairs, string.format, math.floor
local CreateFrame, UIParent, GetTime, UnitClass, InCombatLockdown, GameTooltip =
CreateFrame, UIParent, GetTime, UnitClass, InCombatLockdown, GameTooltip
local L = ns.L
local module = ns.NewModule("BuffReminders", L.BUFFREMINDERS_DESC, {
enabled = false,
classBuffs = true,
weapons = true,
pet = true,
talents = true,
warn = 60,
size = 36,
scale = 100,
x = 0,
y = 120,
})
module.title = L.BUFFREMINDERS_TITLE
module.category = "character"
module.options = {
{ key = "classBuffs", name = L.BUFFREMINDERS_CLASS, description = L.BUFFREMINDERS_CLASS_DESC },
{ key = "weapons", name = L.BUFFREMINDERS_WEAPONS, description = L.BUFFREMINDERS_WEAPONS_DESC },
{ key = "pet", name = L.BUFFREMINDERS_PET, description = L.BUFFREMINDERS_PET_DESC },
{ key = "talents", name = L.BUFFREMINDERS_TALENTS, description = L.BUFFREMINDERS_TALENTS_DESC },
{
key = "warn", name = L.BUFFREMINDERS_WARN, description = L.BUFFREMINDERS_WARN_DESC,
min = 0, max = 300, step = 15, format = ns.Text.Seconds,
},
{
key = "size", name = L.BUFFREMINDERS_SIZE, description = L.BUFFREMINDERS_SIZE_DESC,
min = 20, max = 64, step = 2, format = "%d", editMode = true,
},
}
local FAMILIES = {
WARRIOR = { { 6673 } },
MAGE = { { 1459, 23028 }, { 168, 7302, 6117 } },
PRIEST = { { 1243, 21562 }, { 588 } },
DRUID = { { 1126, 21849 } },
PALADIN = {
{ 19740, 19742, 20217, 1038, 19977, 20911, 25782, 25894, 25898, 25895, 25890, 25899 },
{ 465, 7294, 19746, 19876, 19888, 19891, 20218 },
},
WARLOCK = { { 687, 706 } },
SHAMAN = { { 324 } },
HUNTER = { { 13165, 13163, 5118, 13159, 20043, 13161 }, { 19506 } },
}
local IMBUES = {
SHAMAN = { 8017, 8024, 8033, 8232 },
ROGUE = { 2842 },
}
local FEED_PET = 6991
local TALENT_ICON = "Interface/Icons/INV_Misc_Book_09"
local POISON_ICON = 132273
local CHECK = 5
local class
local known = {}
local function spellName(id)
local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
return ns.IsText(name, true) and name or nil
end
local function spellIcon(id)
return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id) or 134400
end
local function rebuildKnown()
wipe(known)
local ranks = ns.Spellbook.Available() and ns.Spellbook.Ranks() or {}
for _, family in ipairs(FAMILIES[class] or {}) do
for _, id in ipairs(family) do
local name = spellName(id)
if (name and ranks[name]) or ns.Spellbook.IsKnown(id) then
known[family] = id
break
end
end
end
end
local function buffs()
if not ns.AurasReadable() then
return nil
end
local now, list = GetTime(), {}
ns.EachAura("player", "HELPFUL", function(aura)
local name, expires = aura.name, aura.expirationTime
if ns.IsText(name, true) then
local left = (ns.IsNumber(expires) and expires > 0) and (expires - now) or math.huge
if not list[name] or left > list[name] then
list[name] = left
end
end
end)
return list
end
local function wanted()
local list = {}
local db = module.db
local have = buffs()
if not have then
return nil
end
if db.classBuffs then
for family, id in pairs(known) do
local best
for _, other in ipairs(family) do
local name = spellName(other)
local left = name and have[name]
if left and (not best or left > best) then
best = left
end
end
if not best then
list[#list + 1] = { icon = spellIcon(id), tip = format(L.BUFFREMINDERS_MISSING, spellName(id) or "") }
elseif best < db.warn then
list[#list + 1] = { icon = spellIcon(id), text = floor(best + 0.5),
tip = format(L.BUFFREMINDERS_ENDING, spellName(id) or "") }
end
end
end
if db.weapons and IMBUES[class] then
local can = false
for _, id in ipairs(IMBUES[class]) do
if ns.Spellbook.IsKnown(id) then
can = true
break
end
end
if can and GetWeaponEnchantInfo and GetInventoryItemID("player", 16) then
local hasMain, mainLeft, _, _, hasOff, offLeft = GetWeaponEnchantInfo()
local offWeapon = class == "ROGUE" and GetInventoryItemID("player", 17)
if ns.IsReadable(hasMain) and not hasMain or (offWeapon and ns.IsReadable(hasOff) and not hasOff) then
list[#list + 1] = { icon = class == "ROGUE" and POISON_ICON or spellIcon(IMBUES[class][1]),
tip = L.BUFFREMINDERS_NO_IMBUE }
else
local left = math.min(ns.IsNumber(mainLeft) and mainLeft or math.huge,
offWeapon and ns.IsNumber(offLeft) and offLeft or math.huge) / 1000
if left < db.warn then
list[#list + 1] = { icon = class == "ROGUE" and POISON_ICON or spellIcon(IMBUES[class][1]),
text = floor(left + 0.5), tip = L.BUFFREMINDERS_IMBUE_ENDING }
end
end
end
end
local petHappiness = _G.C_PetInfo and _G.C_PetInfo.GetPetHappiness or _G.GetPetHappiness
if db.pet and class == "HUNTER" and petHappiness and UnitExists("pet") then
local happiness = petHappiness()
if ns.IsNumber(happiness) and happiness < 3 then
list[#list + 1] = { icon = spellIcon(FEED_PET), tip = L.BUFFREMINDERS_FEED }
end
end
if db.talents then
local points = ns.Talents and ns.Talents.Unspent and ns.Talents.Unspent()
or UnitCharacterPoints and UnitCharacterPoints("player")
or GetUnspentTalentPoints and GetUnspentTalentPoints()
if ns.IsNumber(points) and points > 0 then
list[#list + 1] = { icon = TALENT_ICON, text = points, tip = format(L.BUFFREMINDERS_TALENT_POINTS, points) }
end
end
return list
end
local frame, sampling
local icons = {}
local function onIconEnter(icon)
GameTooltip:SetOwner(icon, "ANCHOR_TOP")
GameTooltip:SetText(icon.tip or "", 1, 1, 1, 1, true)
GameTooltip:Show()
end
local function iconAt(i)
local icon = icons[i]
if not icon then
icon = CreateFrame("Frame", nil, frame)
icon.texture = icon:CreateTexture(nil, "ARTWORK")
icon.texture:SetAllPoints()
icon.texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
icon.text = icon:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
icon.text:SetPoint("BOTTOM", 0, 2)
icon:SetScript("OnEnter", onIconEnter)
icon:SetScript("OnLeave", GameTooltip_Hide)
icons[i] = icon
end
return icon
end
local function draw(list)
local size = module.db.size
for i, entry in ipairs(list) do
local icon = iconAt(i)
icon:SetSize(size, size)
icon:ClearAllPoints()
icon:SetPoint("LEFT", frame, "LEFT", (i - 1) * (size + 4), 0)
icon.texture:SetTexture(entry.icon)
icon.text:SetText(entry.text or "")
icon.tip = entry.tip
icon:EnableMouse(not sampling)
icon:Show()
end
for i = #list + 1, #icons do
icons[i]:Hide()
end
end
local function update()
if not frame then
return
end
if sampling then
draw({ { icon = spellIcon(1459) }, { icon = spellIcon(6673), text = 42 }, { icon = TALENT_ICON, text = 2 } })
frame:Show()
return
end
local list = module.enabled and not InCombatLockdown() and wanted()
if list and #list > 0 then
draw(list)
frame:Show()
else
frame:Hide()
end
end
local updateSoon = ns.Frames.Coalesce(update, 0.2, module)
local function place()
local db = module.db
frame:SetSize(db.size * 4, db.size)
frame:SetScale(db.scale / 100)
ns.EditMode.Place(frame, db.x, db.y)
update()
end
local function onEditMode(active)
sampling = active
update()
end
local function onSpells()
rebuildKnown()
updateSoon()
end
local ticker
function module:OnEnable()
class = select(2, UnitClass("player"))
if not frame then
frame = CreateFrame("Frame", nil, UIParent)
frame:SetFrameStrata("MEDIUM")
frame:Hide()
end
rebuildKnown()
place()
self:OnUnit("UNIT_AURA", { "player" }, updateSoon)
self:OnUnit("UNIT_INVENTORY_CHANGED", { "player" }, updateSoon)
self:On("PLAYER_REGEN_DISABLED", function()
if frame and not sampling then
frame:Hide()
end
end)
self:On("PLAYER_REGEN_ENABLED", updateSoon)
self:On("SPELLS_CHANGED", onSpells)
self:On("PLAYER_ENTERING_WORLD", onSpells)
for _, event in ipairs({ "UNIT_PET", "UNIT_HAPPINESS", "PET_UI_UPDATE", "CHARACTER_POINTS_CHANGED",
"PLAYER_TALENT_UPDATE" }) do
if ns.HasEvent(event) then
self:On(event, updateSoon)
end
end
ticker = ticker or C_Timer.NewTicker(CHECK, function()
if module.enabled then
updateSoon()
end
end)
ns.EditMode.RegisterModule(self, frame, L.BUFFREMINDERS_TITLE, place, onEditMode)
end
function module:OnDisable()
if ticker then
ticker:Cancel()
ticker = nil
end
if frame then
ns.EditMode.Unregister(frame)
frame:Hide()
end
end
function module:OnOptionChanged(key)
if key == "size" then
place()
end
updateSoon()
end
