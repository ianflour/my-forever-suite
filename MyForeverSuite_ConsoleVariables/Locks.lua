local _, ns = ...
local pairs, next, format, tostring = pairs, next, string.format, tostring
local strlower, GetTime = string.lower, GetTime
local L = ns.L
local module = ns.modules.ConsoleVariables
local internal = module.internal
local FIGHT_LIMIT, FIGHT_SECONDS = 5, 10
local stuck = {}
local pending = {}
local fights = {}
local function locks()
return module.db.locks
end
function internal.IsLocked(key)
return locks()[key] ~= nil
end
function internal.LockedValue(key)
local lock = locks()[key]
return lock and lock.value
end
function internal.IsStuck(key)
return stuck[key] == true
end
local onCVarUpdate
local function listen()
if not ns.HasEvent("CVAR_UPDATE") then
return
end
if module.enabled and next(locks()) then
module:On("CVAR_UPDATE", onCVarUpdate)
else
module:Off("CVAR_UPDATE", onCVarUpdate)
end
end
local function giveUp(key, message)
stuck[key] = true
module:Print(message)
end
local function countFight(key, lock)
local now = GetTime()
local fight = fights[key]
if not fight or now - fight.since > FIGHT_SECONDS then
fight = { since = now, count = 0 }
fights[key] = fight
end
fight.count = fight.count + 1
if fight.count >= FIGHT_LIMIT then
giveUp(key, format(L.CONSOLEVARIABLES_LOCK_FIGHT, lock.name))
end
end
local function hold(key, changed)
local lock = locks()[key]
if not lock or stuck[key] or pending[key] then
return
end
pending[key] = true
ns.AfterCombat(function()
if not module.enabled or locks()[key] ~= lock then
pending[key] = nil
return
end
ns.CVars.Hold(lock.name, lock.value, function(result, now)
pending[key] = nil
if locks()[key] ~= lock then
return
end
if result == "missing" then
locks()[key] = nil
listen()
elseif result == "refused" or result == "kept" then
giveUp(key, format(L.CONSOLEVARIABLES_LOCK_FAILED, lock.name, lock.value, tostring(now)))
elseif result == "set" and changed then
countFight(key, lock)
end
end)
end)
end
local function holdAll(changed)
for key in pairs(locks()) do
hold(key, changed)
end
end
onCVarUpdate = function()
holdAll(true)
end
local function onEnteringWorld()
holdAll(false)
end
function internal.Lock(name, value)
local key = strlower(name)
locks()[key] = { name = name, value = value }
stuck[key], pending[key], fights[key] = nil, nil, nil
listen()
end
function internal.Unlock(key)
locks()[key] = nil
stuck[key], pending[key], fights[key] = nil, nil, nil
listen()
end
function internal.PauseLock(key)
if locks()[key] then
pending[key] = true
end
end
local SPARKLE = "outlineModeShowLootEffectWhenDisabled"
local function seedSparkle()
if ns.db.suiteSparkleLock then
return
end
ns.db.suiteSparkleLock = true
if C_CVar and C_CVar.GetCVar(SPARKLE) ~= nil and not locks()[strlower(SPARKLE)] then
internal.Lock(SPARKLE, "1")
end
end
local FROM_CVARS = {
autoLootDefault = "1", enableFloatingCombatText = "1", floatingCombatTextReactives = "1",
floatingCombatTextCombatHealing = "1", ResampleAlwaysSharpen = "1", nameplateMotion = "1",
showTargetCastbar = "1",
}
local function seedCVARs()
if ns.db.suiteCVARsLocks then
return
end
ns.db.suiteCVARsLocks = true
for name, value in pairs(FROM_CVARS) do
if C_CVar and C_CVar.GetCVar(name) ~= nil and not locks()[strlower(name)] then
internal.Lock(name, value)
end
end
end
function module:OnEnable()
seedSparkle()
seedCVARs()
stuck, fights = {}, {}
self:On("PLAYER_ENTERING_WORLD", onEnteringWorld)
listen()
holdAll(false)
end
