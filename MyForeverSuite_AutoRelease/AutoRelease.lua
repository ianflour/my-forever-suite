local _, ns = ...
local UnitIsDead, UnitIsGhost = UnitIsDead, UnitIsGhost
local UnitHasIncomingResurrection, HasNoReleaseAura = UnitHasIncomingResurrection, HasNoReleaseAura
local RepopMe, C_DeathInfo = RepopMe, C_DeathInfo
local L = ns.L
local module = ns.NewModule("AutoRelease", L.AUTORELEASE_DESC, {
enabled = false,
delay = 0,
skipKey = "none",
chat = true,
})
module.title = L.AUTORELEASE_TITLE
module.presets = { developer = { enabled = true } }
module.category = "automation"
module.quickToggle = "world"
module.options = {
{
key = "delay",
name = L.AUTORELEASE_DELAY,
description = L.AUTORELEASE_DELAY_DESC,
min = 0, max = 10, step = 1,
format = function(seconds)
if seconds == 0 then
return L.AUTORELEASE_NOW
end
return ns.Text.Seconds(seconds)
end,
},
ns.Keys.Option("skipKey", L.SKIP_KEY, L.AUTORELEASE_KEY_DESC),
ns.ChatOption(L.AUTORELEASE_CHAT_DESC),
}
module.options[2].added = "0.9.0"
local MIN_WAIT = 0.5
local timer = ns.Frames.Timer(module)
local offered = false
local function cancel()
timer:Cancel()
end
local function inBattleground()
return ns.Instances.Here() == "pvp"
end
local function canSelfResurrect()
if not (C_DeathInfo and C_DeathInfo.GetSelfResurrectOptions) then
return false
end
local options = C_DeathInfo.GetSelfResurrectOptions()
return options ~= nil and #options > 0
end
local function resurrectionComing()
if offered then
return true
end
if not UnitHasIncomingResurrection then
return false
end
local incoming = UnitHasIncomingResurrection("player")
return ns.IsReadable(incoming) and incoming == true
end
local function release()
if not (UnitIsDead("player") and not UnitIsGhost("player") and inBattleground()) then
return
end
if HasNoReleaseAura and HasNoReleaseAura() then
return
end
if ns.Keys.IsDown(module.db.skipKey) then
return
end
if canSelfResurrect() then
module:Print(L.AUTORELEASE_SELF_RES)
return
end
if resurrectionComing() then
module:Print(L.AUTORELEASE_RES_OFFER)
return
end
RepopMe()
module:Print(L.AUTORELEASE_RELEASED)
end
local function onDead()
cancel()
offered = false
if not inBattleground() then
return
end
local delay = module.db.delay
timer:Start(delay > MIN_WAIT and delay or MIN_WAIT, release)
end
local function onResurrectRequest()
offered = true
end
local function onAlive()
cancel()
offered = false
end
function module:OnEnable()
self:On("PLAYER_DEAD", onDead)
self:On("RESURRECT_REQUEST", onResurrectRequest)
self:On("PLAYER_ALIVE", onAlive)
self:On("PLAYER_UNGHOST", onAlive)
end
