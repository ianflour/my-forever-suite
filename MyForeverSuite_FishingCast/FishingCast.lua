local _, ns = ...
local GetTime, InCombatLockdown, CreateFrame = GetTime, InCombatLockdown, CreateFrame
local SetOverrideBindingSpell, ClearOverrideBindings = SetOverrideBindingSpell, ClearOverrideBindings
local UnitExists, GetUnitSpeed = UnitExists, GetUnitSpeed
local C_Spell, WorldFrame = C_Spell, WorldFrame
local GetMouseFoci, UnitChannelInfo = GetMouseFoci, UnitChannelInfo
local select = select
local L = ns.L
local FishingSound = ns.FishingSound
local module = ns.NewModule("FishingCast", L.FISHINGCAST_DESC, {
enabled = false,
speed = 400,
combatWarning = true,
louderBobber = FishingSound.LOUDER,
musicVolume = FishingSound.MUSIC_VOLUME,
saved = {},
})
module.title = L.FISHINGCAST_TITLE
module.category = "automation"
module.notice = ns.Gamepad.LimitedNotice()
module.quickToggle = "gathering"
module.presets = { developer = { enabled = true } }
ns.CVars.Track(module)
local louderOption, volumeOption = FishingSound.Options("1.10.0")
module.options = {
{
key = "speed",
name = L.FISHINGCAST_SPEED,
description = L.FISHINGCAST_SPEED_DESC,
min = 200, max = 600, step = 50, format = function(ms) return L.FISHINGCAST_MS:format(ms) end,
},
{ key = "combatWarning", name = L.FISHINGCAST_COMBAT, description = L.FISHINGCAST_COMBAT_DESC },
louderOption,
volumeOption,
}
local MAINHAND = 16
local FISHING = ns.Data.Spell("FISHING")
local button
local lastClick = 0
local armed = false
local function poleEquipped()
return ns.Equipment.WeaponSubclass(MAINHAND) == ns.Equipment.FISHING_POLE
end
local function overWorld()
if not GetMouseFoci then
return false
end
local foci = GetMouseFoci()
return not foci or foci[1] == nil or foci[1] == WorldFrame
end
local function disarm()
if armed and button and not InCombatLockdown() then
ClearOverrideBindings(button)
armed = false
end
end
local function arm()
local name = C_Spell.GetSpellName(FISHING)
if name then
SetOverrideBindingSpell(button, true, "BUTTON2", name)
armed = true
end
end
local function onMouseDown(_, buttonName)
if InCombatLockdown() then
return
end
if armed then
lastClick = 0
return
end
if buttonName ~= "RightButton" then
lastClick = 0
return
end
local speed = GetUnitSpeed("player")
if not overWorld() or UnitExists("mouseover") or not ns.IsNumber(speed) or speed > 0
or ns.Units.PlayerCasting() or not poleEquipped() then
lastClick = 0
return
end
lastClick = GetTime()
end
local disarmTimer = ns.Frames.Timer(module)
local function onMouseUp(_, buttonName)
if InCombatLockdown() or armed or buttonName ~= "RightButton" or lastClick == 0 then
return
end
local window = module.db.speed / 1000
if GetTime() - lastClick >= window then
lastClick = 0
return
end
arm()
disarmTimer:Start(window, function()
lastClick = 0
disarm()
end)
end
local function onCastStart(_, unit)
if unit == "player" then
disarm()
end
end
local RESTORE_DELAY = 5
local restoreTimer = ns.Frames.Timer(module)
local holding = false
local function isFishing(spellID)
if not spellID or not ns.IsReadable(spellID) then
return false
end
local name = C_Spell.GetSpellName(spellID)
return name ~= nil and name == C_Spell.GetSpellName(FISHING)
end
local function restoreSound()
restoreTimer:Cancel()
holding = false
FishingSound.Hold(module, false)
end
local function louder()
restoreTimer:Cancel()
holding = true
FishingSound.Hold(module, true)
end
local function onChannelStart(_, unit, _, spellID)
if unit == "player" and module.db.louderBobber and isFishing(spellID) then
louder()
end
end
local function onChannelStop(_, unit)
if unit == "player" and holding then
restoreTimer:Start(RESTORE_DELAY, restoreSound)
end
end
function module:OnOptionChanged(key)
if key == "louderBobber" then
if self.db.louderBobber and UnitChannelInfo("player") then
onChannelStart(nil, "player", nil, select(8, UnitChannelInfo("player")))
elseif not self.db.louderBobber then
restoreSound()
end
elseif key == "musicVolume" and holding then
FishingSound.Hold(module, true)
end
end
function module:OnEnable()
restoreSound()
ns.CVars.RestoreAll(self.db.saved)
-- Your casts only: not every nameplate's and party member's.
self:OnUnit("UNIT_SPELLCAST_CHANNEL_START", { "player" }, onChannelStart)
self:OnUnit("UNIT_SPELLCAST_CHANNEL_STOP", { "player" }, onChannelStop)
if not button then
button = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
end
lastClick = 0
self:On("GLOBAL_MOUSE_DOWN", onMouseDown)
self:On("GLOBAL_MOUSE_UP", onMouseUp)
self:OnUnit("UNIT_SPELLCAST_CHANNEL_START", { "player" }, onCastStart)
self:OnUnit("UNIT_SPELLCAST_START", { "player" }, onCastStart)
self:On("PLAYER_REGEN_DISABLED", function()
if armed then
ns.AfterCombat(disarm)
end
lastClick = 0
if module.db.combatWarning and poleEquipped() then
ns.Frames.ErrorMessage(L.FISHINGCAST_COMBAT_TEXT)
end
end)
end
function module:OnDisable()
if armed then
ns.AfterCombat(disarm)
end
restoreSound()
end
