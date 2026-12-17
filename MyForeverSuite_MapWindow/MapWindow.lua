local _, ns = ...
local pcall, type = pcall, type
local C_Map, C_CVar, InCombatLockdown = C_Map, C_CVar, InCombatLockdown
local L = ns.L
local WorldMap = ns.WorldMap
local module = ns.NewModule("MapWindow", L.MAPWINDOW_DESC, {
enabled = false,
scale = 100,
noBlackout = true,
followZone = true,
arrow = 100,
group = 100,
battleScale = 100,
battleOpacity = 100,
battleArrow = 100,
battleGroup = 100,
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
module.options = {
percent("scale", L.MAPWINDOW_SCALE, L.MAPWINDOW_SCALE_DESC, WORLD, 50, 150),
{ key = "mapFade", name = L.MAPWINDOW_FADE, description = L.MAPWINDOW_FADE_DESC, section = WORLD,
cvar = "mapFade", available = hasCVar("mapFade") },
{ key = "noBlackout", name = L.MAPWINDOW_BLACKOUT, description = L.MAPWINDOW_BLACKOUT_DESC, section = WORLD },
{ key = "followZone", name = L.MAPWINDOW_FOLLOW, description = L.MAPWINDOW_FOLLOW_DESC, section = WORLD },
percent("arrow", L.MAPWINDOW_ARROW, L.MAPWINDOW_ARROW_DESC, WORLD),
percent("group", L.MAPWINDOW_GROUP, L.MAPWINDOW_GROUP_DESC, WORLD),
{ key = "playerCoords", name = L.MAPWINDOW_PLAYER_COORDS, description = L.MAPWINDOW_PLAYER_COORDS_DESC,
section = COORDS, cvar = WorldMap.COORDS_CVARS[1], available = hasCVar(WorldMap.COORDS_CVARS[1]) },
{ key = "cursorCoords", name = L.MAPWINDOW_CURSOR_COORDS, description = L.MAPWINDOW_CURSOR_COORDS_DESC,
section = COORDS, cvar = WorldMap.COORDS_CVARS[2], available = hasCVar(WorldMap.COORDS_CVARS[2]) },
percent("battleScale", L.MAPWINDOW_SCALE, L.MAPWINDOW_BATTLE_SCALE_DESC, BATTLE, 50, 200),
percent("battleOpacity", L.MAPWINDOW_OPACITY, L.MAPWINDOW_OPACITY_DESC, BATTLE, 10, 100),
percent("battleArrow", L.MAPWINDOW_ARROW, L.MAPWINDOW_BATTLE_ARROW_DESC, BATTLE),
percent("battleGroup", L.MAPWINDOW_GROUP, L.MAPWINDOW_BATTLE_GROUP_DESC, BATTLE),
}
-- Blizzard's own sizes for the player arrow and group dots, on each map.
local SIZES = {
world = { player = 27, party = 11, raid = 8.25 },
battle = { player = 24, party = 8, raid = 8 },
}
local GROUP_TEMPLATE = "GroupMembersPinTemplate"
local function sizePins(map, sizes, arrow, group)
if not (map and map.EnumeratePinsByTemplate) then
return
end
for pin in map:EnumeratePinsByTemplate(GROUP_TEMPLATE) do
if pin.SetPinSize then
pcall(pin.SetPinSize, pin, "player", sizes.player * arrow / 100)
pcall(pin.SetPinSize, pin, "party", sizes.party * group / 100)
pcall(pin.SetPinSize, pin, "raid", sizes.raid * group / 100)
end
end
end
local function battleMap()
return ns.AddOns.IsLoaded("Blizzard_BattlefieldMap") and _G.BattlefieldMapFrame or nil
end
local saved = {}
local function remember(frame, key, value)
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
if on or saved.scale then
remember(map, "scale", map:GetScale())
map:SetScale(on and db.scale / 100 or saved.scale)
end
local blackout = map.BlackoutFrame
if blackout then
remember(blackout, "blackout", blackout:GetAlpha())
local hide = on and db.noBlackout
blackout:SetAlpha(hide and 0 or saved.blackout)
if blackout.EnableMouse then
blackout:EnableMouse(not hide)
end
end
sizePins(map, SIZES.world, on and db.arrow or 100, on and db.group or 100)
end
local function applyBattle()
local map = battleMap()
if not map or InCombatLockdown() then
return
end
local db, on = module.db, module.enabled
remember(map, "battleScale", map:GetScale())
map:SetScale(on and db.battleScale / 100 or saved.battleScale)
local options = _G.BattlefieldMapOptions
if type(options) == "table" and (on or saved.battleOpacity) then
remember(map, "battleOpacity", options.opacity)
options.opacity = on and 1 - db.battleOpacity / 100 or saved.battleOpacity
if map.RefreshAlpha then
pcall(map.RefreshAlpha, map)
end
end
sizePins(map, SIZES.battle, on and db.battleArrow or 100, on and db.battleGroup or 100)
end
local function apply()
applyWorld()
applyBattle()
end
local function followZone()
local map = WorldMap.Get()
if not (module.db.followZone and map and map:IsShown()) or InCombatLockdown() then
return
end
local here = C_Map.GetBestMapForUnit("player")
if here and map:GetMapID() ~= here then
map:SetMapID(here)
end
end
module:OnWhile("followZone", {
ZONE_CHANGED_NEW_AREA = followZone,
ZONE_CHANGED = followZone,
ZONE_CHANGED_INDOORS = followZone,
})
local function onAcquire(map, template)
if template == GROUP_TEMPLATE and module.enabled then
sizePins(map, SIZES.world, module.db.arrow, module.db.group)
end
end
local function hookWorld(map)
module:HookScript(map, "OnShow", applyWorld)
ns.MapPins.OnAcquire(onAcquire)
applyWorld()
end
local function hookBattle()
local map = battleMap()
if not map then
return
end
module:HookScript(map, "OnShow", applyBattle)
module:Hook(map, "AcquirePin", function(self, template)
if template == GROUP_TEMPLATE then
sizePins(self, SIZES.battle, module.db.battleArrow, module.db.battleGroup)
end
end)
applyBattle()
end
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
