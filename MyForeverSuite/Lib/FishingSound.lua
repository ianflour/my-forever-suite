local _, ns = ...
local pairs, ipairs, next, tonumber, tostring, min = pairs, ipairs, next, tonumber, tostring, math.min
local C_CVar = C_CVar
local FishingSound = {}
ns.FishingSound = FishingSound
local SFX_ON, SFX_VOLUME, MUSIC = "Sound_EnableSFX", "Sound_SFXVolume", "Sound_MusicVolume"
local NAMES = { SFX_ON, SFX_VOLUME, MUSIC }
FishingSound.LOUDER = false
FishingSound.MUSIC_VOLUME = 10
local holders = {}
local keeper
function FishingSound.Options(added)
local L = ns.L
return {
key = "louderBobber", name = L.FISHINGSOUND_LOUDER, description = L.FISHINGSOUND_LOUDER_DESC,
slider = "musicVolume",
}, {
key = "musicVolume", name = L.FISHINGSOUND_MUSIC, description = L.FISHINGSOUND_MUSIC_DESC,
requires = "louderBobber", min = 0, max = 50, step = 5, format = "%d%%", added = added,
}
end
local function quietest()
local quiet
for module in pairs(holders) do
local volume = tonumber(module.db.musicVolume) or FishingSound.MUSIC_VOLUME
quiet = quiet and min(quiet, volume) or volume
end
return (quiet or FishingSound.MUSIC_VOLUME) / 100
end
local function handOver()
local from = keeper.db.saved
keeper = next(holders)
for _, name in ipairs(NAMES) do
local value = from[name]
if value ~= nil then
from[name] = nil
if keeper then
if keeper.db.saved[name] == nil then
keeper.db.saved[name] = value
end
else
C_CVar.SetCVar(name, value)
end
end
end
end
local function apply()
if keeper and not holders[keeper] then
handOver()
end
keeper = keeper or next(holders)
if not keeper then
return
end
local saved = keeper.db.saved
ns.CVars.Set(saved, SFX_ON, "1")
ns.CVars.Set(saved, SFX_VOLUME, "1")
local own = tonumber(saved[MUSIC] or C_CVar.GetCVar(MUSIC) or "")
local quiet = quietest()
if own and own > quiet then
ns.CVars.Set(saved, MUSIC, tostring(quiet))
else
ns.CVars.Restore(saved, MUSIC)
end
end
function FishingSound.Hold(module, on)
ns.AfterCombat(function()
holders[module] = on and true or nil
apply()
end)
end
