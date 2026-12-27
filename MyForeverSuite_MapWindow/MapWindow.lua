local _, ns = ...
local C_CVar, InCombatLockdown = C_CVar, InCombatLockdown
local L = ns.L
local WorldMap = ns.WorldMap
local module = ns.NewModule("MapWindow", L.MAPWINDOW_DESC, {
enabled = false,
scale = 100,
noBlackout = true,
battleScale = 100,
battleOpacity = 100,
})
module.title = L.MAPWINDOW_TITLE
module.category = "map"
module.added = "1.12.0"
local WORLD, BATTLE, COORDS = L.MAPWINDOW_SECTION_WORLD, L.MAPWINDOW_SECTION_BATTLE, L.MAPWINDOW_SECTION_COORDS
local function percent(key, name, desc, section, low, high)
return { key = key, name = name, description = desc, section = section, min = low or 50, max = high or 200,
step = 5, format = "%d%%" }
end
local function hasCVar(name)
return function()
return C_CVar and C_CVar.GetCVar(name) ~= nil
end
end
-- No player arrow or group icon sizes: those live in the map pin's own Lua tables (SetPinSize), and
-- changing them from addon code tainted the map, which then blocked its pins when opened in combat.
module.options = {
percent("scale", L.MAPWINDOW_SCALE, L.MAPWINDOW_SCALE_DESC, WORLD, 50, 150),
{ key = "mapFade", name = L.MAPWINDOW_FADE, description = L.MAPWINDOW_FADE_DESC, section = WORLD,
cvar = "mapFade", available = hasCVar("mapFade") },
{ key = "noBlackout", name = L.MAPWINDOW_BLACKOUT, description = L.MAPWINDOW_BLACKOUT_DESC, section = WORLD },
{ key = "playerCoords", name = L.MAPWINDOW_PLAYER_COORDS, description = L.MAPWINDOW_PLAYER_COORDS_DESC,
section = COORDS, cvar = WorldMap.COORDS_CVARS[1], available = hasCVar(WorldMap.COORDS_CVARS[1]) },
{ key = "cursorCoords", name = L.MAPWINDOW_CURSOR_COORDS, description = L.MAPWINDOW_CURSOR_COORDS_DESC,
section = COORDS, cvar = WorldMap.COORDS_CVARS[2], available = hasCVar(WorldMap.COORDS_CVARS[2]) },
percent("battleScale", L.MAPWINDOW_SCALE, L.MAPWINDOW_BATTLE_SCALE_DESC, BATTLE, 50, 200),
percent("battleOpacity", L.MAPWINDOW_OPACITY, L.MAPWINDOW_OPACITY_DESC, BATTLE, 10, 100),
}
local function battleMap()
return ns.AddOns.IsLoaded("Blizzard_BattlefieldMap") and _G.BattlefieldMapFrame or nil
end
-- The game's own values, put back when the module or an option turns off. Only widget methods
-- (SetScale, SetAlpha) touch Blizzard frames: no fields, no saved tables, no mouse changes.
local saved = {}
local function remember(key, value)
if saved[key] == nil then
saved[key] = value
end
end
local function applyWorld()
local map = WorldMap.Get()
if not map or InCombatLockdown() then
return
end
local db, on = module.db, module.enabled
-- ElvUI's smaller world map sets the scale itself: leave it to ElvUI.
if (on or saved.scale) and not ns.UICompat.OwnsWorldMapScale() then
remember("scale", map:GetScale())
map:SetScale(on and db.scale / 100 or saved.scale)
end
-- Only made see-through: it still catches clicks, as turning its mouse off tainted the map.
local blackout = map.BlackoutFrame
if blackout and (on and db.noBlackout or saved.blackout) then
remember("blackout", blackout:GetAlpha())
blackout:SetAlpha(on and db.noBlackout and 0 or saved.blackout)
end
end
-- The frame's own alpha, on top of the game's opacity slider (BattlefieldMapOptions stays untouched).
local function applyBattleAlpha()
local map = battleMap()
if not map then
return
end
local db, on = module.db, module.enabled
if on or saved.battleAlpha then
remember("battleAlpha", map:GetAlpha())
map:SetAlpha(on and db.battleOpacity / 100 or saved.battleAlpha)
end
end
local function applyBattle()
local map = battleMap()
if not map then
return
end
applyBattleAlpha()
if InCombatLockdown() then
return
end
local db, on = module.db, module.enabled
if on or saved.battleScale then
remember("battleScale", map:GetScale())
map:SetScale(on and db.battleScale / 100 or saved.battleScale)
end
end
local function apply()
applyWorld()
applyBattle()
end
-- No "follow zone while open": SetMapID from addon code taints the map's stored map ID, and
-- the game then blocks its pins when you open the map in combat. It opens on your zone anyway.
local function hookWorld(map)
module:HookScript(map, "OnShow", applyWorld)
applyWorld()
end
local function hookBattle()
local map = battleMap()
if not map then
return
end
module:HookScript(map, "OnShow", applyBattle)
module:Hook(map, "RefreshAlpha", applyBattleAlpha)
applyBattle()
end
module.internal = { saved = saved, applyWorld = applyWorld, applyBattle = applyBattle, apply = apply }
function module:OnEnable()
WorldMap.WhenLoaded(hookWorld)
ns.AddOns.WhenLoaded("Blizzard_BattlefieldMap", hookBattle)
module:On("PLAYER_REGEN_ENABLED", apply)
end
function module:OnDisable()
WorldMap.Cancel(hookWorld)
ns.AddOns.Cancel("Blizzard_BattlefieldMap", hookBattle)
apply()
end
function module:OnOptionChanged()
apply()
end
