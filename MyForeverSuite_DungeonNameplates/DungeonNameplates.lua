local _, ns = ...
local ipairs = ipairs
local C_CVar = C_CVar
local L = ns.L
local CVars = ns.CVars
local CVAR = "nameplateSimplifiedTypes"
local module = ns.NewModule("DungeonNameplates", L.DUNGEONNAMEPLATES_DESC, {
enabled = false,
friendlyPlayers = true,
friendlyNpcs = true,
minions = false,
minorEnemies = false,
battlegrounds = false,
saved = {},
})
module.title = L.DUNGEONNAMEPLATES_TITLE
module.category = "units"
module.added = "1.6.0"
local kinds = Enum and Enum.NamePlateSimplifiedType or {}
local KINDS = {
{ key = "friendlyPlayers", bit = kinds.FriendlyPlayer, name = _G.UNIT_NAMEPLATES_SIMPLIFIED_FRIENDLY_PLAYERS
or L.DUNGEONNAMEPLATES_FRIENDLY_PLAYERS, description = L.DUNGEONNAMEPLATES_FRIENDLY_PLAYERS_DESC,
conflicts = { {
module = "PlayerNameplates", key = "instanceNames", text = L.DUNGEONNAMEPLATES_NAMES_ONLY,
when = function(db, other) return db.friendlyPlayers and other.instanceNames end,
} } },
{ key = "friendlyNpcs", bit = kinds.FriendlyNpc, name = _G.UNIT_NAMEPLATES_SIMPLIFIED_FRIENDLY_NPCS
or L.DUNGEONNAMEPLATES_FRIENDLY_NPCS, description = L.DUNGEONNAMEPLATES_FRIENDLY_NPCS_DESC },
{ key = "minions", bit = kinds.Minion, name = _G.UNIT_NAMEPLATES_SIMPLIFIED_MINIONS
or L.DUNGEONNAMEPLATES_MINIONS, description = L.DUNGEONNAMEPLATES_MINIONS_DESC },
{ key = "minorEnemies", bit = kinds.MinusMob, name = _G.UNIT_NAMEPLATES_SIMPLIFIED_MINUS_MOBS
or L.DUNGEONNAMEPLATES_MINOR_ENEMIES, description = L.DUNGEONNAMEPLATES_MINOR_ENEMIES_DESC },
}
module.options = {}
for _, kind in ipairs(KINDS) do
if kind.bit then
module.options[#module.options + 1] = { key = kind.key, name = kind.name, description = kind.description,
conflicts = kind.conflicts }
end
end
module.options[#module.options + 1] = {
key = "battlegrounds", name = L.DUNGEONNAMEPLATES_BATTLEGROUNDS, description = L.DUNGEONNAMEPLATES_BATTLEGROUNDS_DESC,
}
module.notice = {
text = L.DUNGEONNAMEPLATES_NOTICE,
description = L.DUNGEONNAMEPLATES_NOTICE_DESC,
}
CVars.Track(module)
function module:IsAvailable()
return C_CVar ~= nil and C_CVar.SetCVarBitfield ~= nil and C_CVar.GetCVar(CVAR) ~= nil
and kinds.FriendlyPlayer ~= nil
end
local function inside()
local kind = ns.Instances.Here()
return kind == "party" or kind == "raid"
or (module.db.battlegrounds and (kind == "pvp" or kind == "arena")) or false
end
local function apply()
ns.AfterCombat(function()
if not module.enabled then
return
end
local saved = module.db.saved
if not inside() then
CVars.Restore(saved, CVAR)
return
end
if saved[CVAR] == nil then
saved[CVAR] = C_CVar.GetCVar(CVAR)
else
C_CVar.SetCVar(CVAR, saved[CVAR])
end
for _, kind in ipairs(KINDS) do
if kind.bit and module.db[kind.key] then
C_CVar.SetCVarBitfield(CVAR, kind.bit, true)
end
end
end)
end
function module:OnEnable()
self:On("PLAYER_ENTERING_WORLD", apply)
apply()
end
function module:OnDisable()
CVars.Restore(module.db.saved, CVAR)
end
function module:OnOptionChanged()
apply()
end
