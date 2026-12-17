local _, ns = ...
local L = ns.L
local Sounds = {}
ns.Sounds = Sounds
local KITS = {
buzz = "UI_GARRISON_ARCHITECT_TABLE_BUILDING_PLACEMENT_ERROR",
denied = "LFG_DENIED",
horn = "UI_GARRISON_TOAST_INVASION_ALERT",
boss = "RAID_BOSS_EMOTE_WARNING",
raidwarning = "RAID_WARNING",
gm = "GM_CHAT_WARNING",
alarm = "ALARM_CLOCK_WARNING_3",
whisper = "TELL_MESSAGE",
readycheck = "READY_CHECK",
}
Sounds.CHOICES = {
{ "off", L.SOUND_OFF },
{ "buzz", L.SOUND_BUZZ },
{ "denied", L.SOUND_DENIED },
{ "horn", L.SOUND_HORN },
{ "boss", L.SOUND_BOSS },
{ "raidwarning", L.SOUND_RAIDWARNING },
{ "gm", L.SOUND_GM },
{ "alarm", L.SOUND_ALARM },
{ "whisper", L.SOUND_WHISPER },
{ "readycheck", L.SOUND_READYCHECK },
}
function Sounds.Sounds()
local list = {}
for i = 2, #Sounds.CHOICES do
list[#list + 1] = Sounds.CHOICES[i]
end
return list
end
function Sounds.Option(key, description, extra)
local option = { key = key, name = L.SOUND_NAME, description = description }
for field, value in pairs(extra or {}) do
option[field] = value
end
option.choices = option.requires and Sounds.Sounds() or Sounds.CHOICES
option.sound = true
return option
end
local VOLUME_DEFAULT = 100
function Sounds.AddVolumes(module)
local options = module.options
if type(options) ~= "table" then
return
end
local i = 1
while i <= #options do
local option = options[i]
if type(option) == "table" and option.sound and not option.volume then
local key = option.key .. "Volume"
option.volume = key
if module.defaults[key] == nil then
module.defaults[key] = VOLUME_DEFAULT
end
table.insert(options, i + 1, {
key = key, name = L.SOUND_VOLUME, description = L.SOUND_VOLUME_DESC,
min = 0, max = 100, step = 5, format = "%d%%", requires = option.key,
section = option.section, subsection = option.subsection, part = option.part,
shown = option.shown, available = option.available, needs = option.needs,
})
i = i + 1
end
i = i + 1
end
end
local CHANNEL, VOLUME_CVAR, ENABLE_CVAR = "Dialog", "Sound_DialogVolume", "Sound_EnableDialog"
local RESTORE_AFTER = 5
local saved
local restoreTimer
local function restore()
restoreTimer = nil
if saved then
SetCVar(VOLUME_CVAR, saved[1])
SetCVar(ENABLE_CVAR, saved[2])
saved = nil
end
end
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGOUT")
watcher:SetScript("OnEvent", restore)
function Sounds.Play(key, volume)
local kit = key and KITS[key]
local id = kit and SOUNDKIT and SOUNDKIT[kit]
if not (id and PlaySound) then
return
end
volume = tonumber(volume) or VOLUME_DEFAULT
if volume >= VOLUME_DEFAULT or not (GetCVar and SetCVar and C_Timer) then
PlaySound(id, "Master")
return
end
if volume <= 0 then
return
end
if not saved then
saved = { GetCVar(VOLUME_CVAR), GetCVar(ENABLE_CVAR) }
end
SetCVar(VOLUME_CVAR, volume / 100)
SetCVar(ENABLE_CVAR, 1)
PlaySound(id, CHANNEL)
if restoreTimer then
restoreTimer:Cancel()
end
restoreTimer = C_Timer.NewTimer(RESTORE_AFTER, restore)
end
function Sounds.PlayOption(module, key)
local db = module.db
if db then
Sounds.Play(db[key], db[key .. "Volume"])
end
end
