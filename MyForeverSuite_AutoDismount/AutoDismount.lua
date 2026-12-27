local _, ns = ...
local _G, ipairs, pairs, type = _G, ipairs, pairs, type
local IsMounted, Dismount, UnitOnTaxi = IsMounted, Dismount, UnitOnTaxi
local IsFlying, InCombatLockdown, C_ChatInfo, DoEmote = IsFlying, InCombatLockdown, C_ChatInfo, DoEmote
local L = ns.L
local module = ns.NewModule("AutoDismount", L.AUTODISMOUNT_DESC, {
enabled = false,
dismount = true,
stand = true,
unshift = false,
saved = {},
})
module.title = L.AUTODISMOUNT_TITLE
module.category = "automation"
module.quickToggle = "world"
module.options = {
{ key = "dismount", name = L.AUTODISMOUNT_DISMOUNT, description = L.AUTODISMOUNT_DISMOUNT_DESC },
{ key = "stand", name = L.AUTODISMOUNT_STAND, description = L.AUTODISMOUNT_STAND_DESC },
{ key = "unshift", name = L.AUTODISMOUNT_UNSHIFT, description = L.AUTODISMOUNT_UNSHIFT_DESC },
}
local cvars = ns.CVars.Bind(module, {
dismount = "autoDismount",
stand = "autoStand",
unshift = "autoUnshift",
})
local ERRORS = {
dismount = {
"SPELL_FAILED_NOT_MOUNTED",
"ERR_NOT_WHILE_MOUNTED",
"ERR_TAXIPLAYERALREADYMOUNTED",
"ERR_ATTACK_MOUNTED",
},
stand = {
"SPELL_FAILED_NOT_STANDING",
"ERR_LOOT_NOTSTANDING",
"ERR_CANTATTACK_NOTSTANDING",
},
}
local actions
local function buildActions()
actions = {}
for action, names in pairs(ERRORS) do
for _, name in ipairs(names) do
local text = _G[name]
if type(text) == "string" then
actions[text] = action
end
end
end
end
local function stand()
if C_ChatInfo and C_ChatInfo.PerformEmote then
C_ChatInfo.PerformEmote("STAND", nil, true)
elseif DoEmote then
DoEmote("STAND")
end
end
local function onError(_, _, message)
if not ns.IsReadable(message) or type(message) ~= "string" or InCombatLockdown() then
return
end
local action = actions[message]
if not action or not module.db[action] then
return
end
if action == "dismount" then
if IsMounted() and not ns.IsTrueOrSecret(UnitOnTaxi("player")) and not (IsFlying and IsFlying()) then
Dismount()
end
else
stand()
end
end
function module:OnEnable()
if not actions then
buildActions()
end
cvars.ApplyAll()
self:On("UI_ERROR_MESSAGE", onError)
end
function module:OnDisable()
cvars.Restore()
end
function module:OnOptionChanged(key)
cvars.Apply(key)
end
