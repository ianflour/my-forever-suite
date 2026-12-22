local _, ns = ...
-- Mute Sounds: turn off pet, mount and crafting sounds. Pets have a game setting; mounts and
-- crafting are muted file by file (MuteSoundFile), which lasts until logout, so it's applied
-- again at every login and undone when an option or the module is turned off.
local _G, ipairs, pcall = _G, ipairs, pcall
local L = ns.L
local module = ns.NewModule("MuteSounds", L.MUTESOUNDS_DESC, {
enabled = false,
pets = true,
mounts = true,
crafting = true,
saved = {},
})
module.title = L.MUTESOUNDS_TITLE
module.category = "system"
module.added = "1.27.0"
module.options = {
{ key = "pets", name = L.MUTESOUNDS_PETS, description = L.MUTESOUNDS_PETS_DESC },
{ key = "mounts", name = L.MUTESOUNDS_MOUNTS, description = L.MUTESOUNDS_MOUNTS_DESC },
{ key = "crafting", name = L.MUTESOUNDS_CRAFTING, description = L.MUTESOUNDS_CRAFTING_DESC },
}
module.internal = { muted = {} }
local internal = module.internal
local PET_CVAR = "Sound_EnablePetSounds"

function module:IsAvailable()
return _G.MuteSoundFile ~= nil and _G.UnmuteSoundFile ~= nil
end

local function setList(list, mute)
local fn = mute and _G.MuteSoundFile or _G.UnmuteSoundFile
if not (fn and list) then
return
end
for _, id in ipairs(list) do
pcall(fn, id)
end
end
-- key -> list; muted[key] remembers what this session muted, so it is only undone once.
local LISTS = { mounts = "MOUNT", crafting = "CRAFT" }
function internal.Apply()
local db = module.db
local on = module.enabled
for key, listName in pairs(LISTS) do
local want = on and db[key] and true or false
if want ~= (internal.muted[key] or false) then
setList(internal[listName], want)
internal.muted[key] = want
end
end
if on and db.pets then
ns.CVars.Set(db.saved, PET_CVAR, "0")
else
ns.CVars.Restore(db.saved, PET_CVAR)
end
end

function module:OnEnable()
internal.Apply()
end
function module:OnDisable()
internal.Apply()
end
function module:OnOptionChanged()
internal.Apply()
end
