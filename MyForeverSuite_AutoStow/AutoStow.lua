local _, ns = ...
local GetSheathState, ToggleSheath = GetSheathState, ToggleSheath
local UnitAffectingCombat, UnitIsDeadOrGhost = UnitAffectingCombat, UnitIsDeadOrGhost
local InCombatLockdown, GetTime = InCombatLockdown, GetTime
local format, tostring = string.format, tostring
local L = ns.L
local module = ns.NewModule("AutoStow", L.AUTOSTOW_DESC, {
enabled = false,
delay = 5,
outsideOnly = false,
logSheath = false,
})
module.title = L.AUTOSTOW_TITLE
module.category = "automation"
module.quickToggle = "world"
module.options = {
{
key = "delay",
name = L.AUTOSTOW_DELAY,
description = L.AUTOSTOW_DELAY_DESC,
min = 3, max = 30, step = 1, format = ns.Text.Seconds,
},
{
key = "outsideOnly",
name = L.AUTOSTOW_OUTSIDE_ONLY,
description = L.AUTOSTOW_OUTSIDE_ONLY_DESC,
},
{
key = "logSheath",
name = L.AUTOSTOW_LOG,
description = L.AUTOSTOW_LOG_DESC,
debug = true,
section = L.DEBUG_SECTION_LOGGING,
added = "1.0.0-beta.1",
},
}
local SHEATHED, RANGED = 1, 3
local LOOK = 0.5
local RETRY = 1
local POLL = 0.25
local WAIT = 2
local SETTLE = 1.25
local SETTLE_RANGED = 2.25
local AGAIN = 1.5
local RETRIES = 3
local TOGGLES = 5
local RANGED_STOWS = 3
local timer = ns.Frames.Timer(module)
local watcher
local drawnSince
local stuck
local stowing = false
local toggles, before, waitUntil
local retries = 0
local rangedLeft = 0
local lastLogged
local function log(text)
if module.db.logSheath then
ns.Print(format(L.AUTOSTOW_LOG_LINE, GetTime(), text))
end
end
local function blocked()
return UnitAffectingCombat("player") or ns.IsTrueOrSecret(UnitIsDeadOrGhost("player"))
end
local function inInstance()
return ns.Instances.Here() ~= nil
end
local function stopStow(state)
timer:Cancel()
stowing = false
drawnSince = nil
if state == RANGED then
rangedLeft = rangedLeft + 1
if rangedLeft < RANGED_STOWS then
state = nil
end
elseif state == nil and GetSheathState() == SHEATHED then
rangedLeft = 0
end
stuck = state
end
local step
local function afterToggle()
local state = GetSheathState()
if state == before and GetTime() < waitUntil then
timer:Start(POLL, afterToggle)
return
end
if state == before then
if retries >= RETRIES then
log(format(L.AUTOSTOW_LOG_NO_CHANGE, tostring(state)))
stopStow(state)
else
log(format(L.AUTOSTOW_LOG_AGAIN, tostring(state)))
retries = retries + 1
toggles = toggles - 1
timer:Start(AGAIN, step)
end
return
end
log(format(L.AUTOSTOW_LOG_TOGGLED, tostring(state)))
retries = 0
timer:Start(state == RANGED and SETTLE_RANGED or SETTLE, step)
end
function step()
local state = GetSheathState()
if blocked() or state == SHEATHED then
stopStow(nil)
return
end
if toggles >= TOGGLES then
log(format(L.AUTOSTOW_LOG_GAVE_UP, TOGGLES, tostring(state)))
stopStow(state)
return
end
if ns.Units.PlayerCasting() then
timer:Start(RETRY, step)
return
end
toggles, before, waitUntil = toggles + 1, state, GetTime() + WAIT
log(format(L.AUTOSTOW_LOG_TOGGLE, tostring(state)))
ToggleSheath()
timer:Start(POLL, afterToggle)
end
local function stow()
stowing, toggles, retries = true, 0, 0
step()
end
local function look()
local state = GetSheathState()
if state ~= lastLogged then
log(format(L.AUTOSTOW_LOG_STATE, tostring(state)))
lastLogged = state
end
if stuck and state ~= stuck then
stuck = nil
end
if state == SHEATHED or stuck or ns.IsTrueOrSecret(UnitIsDeadOrGhost("player")) then
drawnSince = nil
return
end
if stowing then
return
end
local now = GetTime()
if not drawnSince then
drawnSince = now
elseif now - drawnSince >= module.db.delay
and not (module.db.outsideOnly and inInstance()) then
stow()
end
end
local function startWatching()
drawnSince, stuck, lastLogged = nil, nil, nil
if not watcher then
watcher = ns.Frames.Watcher(module, LOOK, look)
end
watcher:Show()
end
local function stopWatching()
if watcher then
watcher:Hide()
end
if stowing then
stopStow(nil)
end
drawnSince = nil
end
local function onCombatEnd()
log(format(L.AUTOSTOW_LOG_COMBAT_END, tostring(GetSheathState())))
startWatching()
end
local function onCombatStart()
log(L.AUTOSTOW_LOG_COMBAT_START)
stopWatching()
end
local function onPlayerToggle()
log(format(L.AUTOSTOW_LOG_PLAYER, tostring(GetSheathState())))
if stowing then
stopStow(nil)
end
drawnSince, stuck = nil, nil
end
function module:OnEnable()
self:On("PLAYER_REGEN_ENABLED", onCombatEnd)
self:On("PLAYER_REGEN_DISABLED", onCombatStart)
self:Hook("ToggleSheath", onPlayerToggle)
if not InCombatLockdown() then
startWatching()
end
end
function module:OnDisable()
stopWatching()
end
