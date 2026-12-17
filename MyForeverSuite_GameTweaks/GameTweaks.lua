local _, ns = ...
local ipairs, pairs, pcall, tostring = ipairs, pairs, pcall, tostring
local GetTime = GetTime
local L = ns.L
local module = ns.NewModule("GameTweaks", L.GAMETWEAKS_DESC, {
enabled = false,
screenEffects = false,
screenGlow = false,
weather = false,
cameraZoom = true,
fastLoot = true,
combatPlates = false,
easyDestroy = false,
bindConfirm = false,
lowLevelRaid = false,
saved = {},
})
module.title = L.GAMETWEAKS_TITLE
module.category = "system"
module.added = "1.12.0"
local function hasCVar(name)
return function()
return C_CVar and C_CVar.GetCVar(name) ~= nil
end
end
local LOOK, PLAY = L.GAMETWEAKS_SECTION_LOOK, L.GAMETWEAKS_SECTION_PLAY
module.options = {
{ key = "screenEffects", name = L.GAMETWEAKS_SCREEN_EFFECTS, description = L.GAMETWEAKS_SCREEN_EFFECTS_DESC,
section = LOOK, available = hasCVar("ffxDeath") },
{ key = "screenGlow", name = L.GAMETWEAKS_SCREEN_GLOW, description = L.GAMETWEAKS_SCREEN_GLOW_DESC,
section = LOOK, available = hasCVar("ffxGlow") },
{ key = "weather", name = L.GAMETWEAKS_WEATHER, description = L.GAMETWEAKS_WEATHER_DESC, section = LOOK,
available = hasCVar("weatherDensity") },
{ key = "cameraZoom", name = L.GAMETWEAKS_CAMERA, description = L.GAMETWEAKS_CAMERA_DESC, section = LOOK,
available = hasCVar("cameraDistanceMaxZoomFactor") },
{ key = "fastLoot", name = L.GAMETWEAKS_FAST_LOOT, description = L.GAMETWEAKS_FAST_LOOT_DESC, section = PLAY },
{ key = "combatPlates", name = L.GAMETWEAKS_COMBAT_PLATES, description = L.GAMETWEAKS_COMBAT_PLATES_DESC,
section = PLAY, available = hasCVar("nameplateShowEnemies") },
{ key = "easyDestroy", name = L.GAMETWEAKS_EASY_DESTROY, description = L.GAMETWEAKS_EASY_DESTROY_DESC,
section = PLAY },
{ key = "bindConfirm", name = L.GAMETWEAKS_BIND_CONFIRM, description = L.GAMETWEAKS_BIND_CONFIRM_DESC,
section = PLAY },
{ key = "lowLevelRaid", name = L.GAMETWEAKS_LOW_RAID, description = L.GAMETWEAKS_LOW_RAID_DESC,
section = PLAY, available = function()
return SetAllowLowLevelRaid ~= nil
end, needs = L.SETTINGS_NEEDS_CLIENT },
}
-- CVars this module changes, keyed by option. The player's own value is kept in
-- saved and put back when the option or the module is turned off.
local CVARS = {
screenEffects = { ffxDeath = "0", ffxNether = "0" },
screenGlow = { ffxGlow = "0" },
weather = { weatherDensity = "0" },
cameraZoom = { cameraDistanceMaxZoomFactor = "4" },
}
module.CVARS = CVARS
local function getCVar(name)
return C_CVar and C_CVar.GetCVar(name)
end
local function setCVar(name, value)
if C_CVar and C_CVar.GetCVar(name) ~= nil then
pcall(C_CVar.SetCVar, name, tostring(value))
end
end
local function on(key)
return module.enabled and module.db[key] and true or false
end
local function applyCVars()
local saved = module.db.saved
for key, cvars in pairs(CVARS) do
for name, value in pairs(cvars) do
local current = getCVar(name)
if current ~= nil then
if on(key) then
if saved[name] == nil then
saved[name] = current
end
setCVar(name, value)
elseif saved[name] ~= nil then
setCVar(name, saved[name])
saved[name] = nil
end
end
end
end
end
-- Enemy nameplates only in combat ---------------------------------------------
local function showPlates(show)
if not on("combatPlates") then
return
end
setCVar("nameplateShowEnemies", show and "1" or "0")
end
local function applyPlates()
local saved = module.db.saved
if on("combatPlates") then
if saved.nameplateShowEnemies == nil then
saved.nameplateShowEnemies = getCVar("nameplateShowEnemies")
end
if not InCombatLockdown() then
setCVar("nameplateShowEnemies", "0")
end
elseif saved.nameplateShowEnemies ~= nil then
if not InCombatLockdown() then
setCVar("nameplateShowEnemies", saved.nameplateShowEnemies)
saved.nameplateShowEnemies = nil
end
end
end
-- Faster auto loot ----------------------------------------------------------------
local lastLoot = 0
local function autoLooting()
local default = C_CVar and C_CVar.GetCVarBool and C_CVar.GetCVarBool("autoLootDefault")
local toggled = IsModifiedClick and IsModifiedClick("AUTOLOOTTOGGLE")
return (default and true or false) ~= (toggled and true or false)
end
local function onLootReady()
if not module.db.fastLoot or not autoLooting() then
return
end
local now = GetTime()
if now - lastLoot < 0.3 then
return
end
lastLoot = now
for slot = GetNumLootItems(), 1, -1 do
LootSlot(slot)
end
end
-- Popups ----------------------------------------------------------------------------
local function onDeleteConfirm()
if not module.db.easyDestroy or not StaticPopup_FindVisible then
return
end
local word = DELETE_ITEM_CONFIRM_STRING
for _, which in ipairs({ "DELETE_GOOD_ITEM", "DELETE_GOOD_QUEST_ITEM" }) do
local popup = StaticPopup_FindVisible(which)
local box = popup and (popup.editBox or popup.EditBox)
if box and ns.IsText(word) then
box:SetText(word)
return
end
end
end
local function onLootBind(_, slot)
if module.db.bindConfirm and ns.IsNumber(slot) and ConfirmLootSlot then
ConfirmLootSlot(slot)
ns.ClosePopup("LOOT_BIND")
end
end
local function onRollConfirm(_, rollID, rollType)
if module.db.bindConfirm and ns.IsNumber(rollID) and ConfirmLootRoll then
ConfirmLootRoll(rollID, rollType)
ns.ClosePopup("CONFIRM_LOOT_ROLL")
end
end
-- Low-level raids ---------------------------------------------------------------------
local function applyRaid()
if not SetAllowLowLevelRaid then
return
end
local want = on("lowLevelRaid")
local saved = module.db.saved
if want then
if saved.lowLevelRaid == nil then
saved.lowLevelRaid = GetAllowLowLevelRaid and GetAllowLowLevelRaid() and true or false
end
SetAllowLowLevelRaid(true)
elseif saved.lowLevelRaid ~= nil then
SetAllowLowLevelRaid(saved.lowLevelRaid)
saved.lowLevelRaid = nil
end
end
local function apply()
applyCVars()
applyPlates()
applyRaid()
end
module.apply = apply
function module:OnEnable()
self:On("LOOT_READY", onLootReady)
self:On("DELETE_ITEM_CONFIRM", onDeleteConfirm)
self:On("LOOT_BIND_CONFIRM", onLootBind)
self:On("CONFIRM_LOOT_ROLL", onRollConfirm)
self:On("PLAYER_REGEN_DISABLED", function()
showPlates(true)
end)
self:On("PLAYER_REGEN_ENABLED", function()
showPlates(false)
if not on("combatPlates") and module.db.saved.nameplateShowEnemies ~= nil then
applyPlates()
end
end)
apply()
end
module.OnDisable = apply
module.OnOptionChanged = apply
