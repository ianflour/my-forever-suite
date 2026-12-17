local _, ns = ...
local ipairs, type, tostring, sort, concat = ipairs, type, tostring, table.sort, table.concat
local GetTime = GetTime
local C_CVar, C_VoiceChat = C_CVar, C_VoiceChat
local RestartSoundSystem = Sound_GameSystem_RestartSoundSystem
local L = ns.L
local CVAR = "Sound_OutputDriverIndex"
local SYSTEM_DEFAULT = "0"
local DEVICES_EVENT = "VOICE_CHAT_OUTPUT_DEVICES_UPDATED"
local SETTLE = 1
local COOLDOWN, WARMUP = 5, 15
local module = ns.NewModule("KeepAudioSynced", L.KEEPAUDIOSYNCED_DESC, {
enabled = false,
})
module.title = L.KEEPAUDIOSYNCED_TITLE
module.category = "system"
module.added = "1.10.0"
function module:IsAvailable()
return RestartSoundSystem ~= nil and C_VoiceChat ~= nil and C_VoiceChat.GetAvailableOutputDevices ~= nil
and ns.HasEvent(DEVICES_EVENT) and C_CVar.GetCVar(CVAR) ~= nil
end
local function onSystemDefault()
return C_CVar.GetCVar(CVAR) == SYSTEM_DEFAULT
end
module.notice = {
text = L.KEEPAUDIOSYNCED_NOT_DEFAULT,
description = L.KEEPAUDIOSYNCED_NOT_DEFAULT_DESC,
button = L.KEEPAUDIOSYNCED_USE_DEFAULT,
fn = function()
ns.CVars.Apply(CVAR, SYSTEM_DEFAULT)
end,
shown = function()
return module.db.enabled and C_CVar.GetCVar(CVAR) ~= nil and not onSystemDefault()
end,
}
local function deviceList()
local devices = C_VoiceChat.GetAvailableOutputDevices()
if type(devices) ~= "table" then
return nil
end
local parts = {}
for _, device in ipairs(devices) do
if type(device) == "table" then
parts[#parts + 1] = tostring(device.deviceID) .. (device.isSystemDefault and "*" or "")
end
end
sort(parts)
return concat(parts, "\n")
end
local last
local enabledAt, restartedAt = 0, nil
local busy = { cinematic = false, movie = false, loading = false }
local pending = false
local function isBusy()
return busy.cinematic or busy.movie or busy.loading
end
local function doRestart()
if isBusy() then
pending = true
return
end
pending = false
if not onSystemDefault() then
return
end
restartedAt = GetTime()
RestartSoundSystem()
end
local settled = ns.Frames.Coalesce(function()
local now = deviceList()
if now then
local before = last
last = now
if before ~= nil and before ~= now then
doRestart()
end
elseif GetTime() - enabledAt > WARMUP
and (restartedAt == nil or GetTime() - restartedAt > COOLDOWN) then
doRestart()
end
end, SETTLE, module)
local function setBusy(kind, on)
busy[kind] = on
if not on and pending then
doRestart()
end
end
function module:OnEnable()
last = deviceList()
enabledAt, restartedAt, pending = GetTime(), nil, false
self:On(DEVICES_EVENT, settled)
self:On("CINEMATIC_START", function() setBusy("cinematic", true) end)
self:On("CINEMATIC_STOP", function() setBusy("cinematic", false) end)
self:On("PLAY_MOVIE", function() setBusy("movie", true) end)
self:On("STOP_MOVIE", function() setBusy("movie", false) end)
self:On("LOADING_SCREEN_ENABLED", function() setBusy("loading", true) end)
self:On("LOADING_SCREEN_DISABLED", function() setBusy("loading", false) end)
self:On("CVAR_UPDATE", function(_, name)
if name == CVAR and ns.RefreshSetting then
ns.RefreshSetting(module.name)
end
end)
end
function module:OnDisable()
last, pending = nil, false
busy.cinematic, busy.movie, busy.loading = false, false, false
end
