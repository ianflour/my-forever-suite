local _, ns = ...
local _G, type, pcall = _G, type, pcall
-- ElvUI and EllesmereUI hide some of the game's frames and show their own in their place. Modules
-- that anchor to one of those frames ask here for the frame that is really on screen. With
-- neither running, every answer is the game's own frame.
local UICompat = {}
ns.UICompat = UICompat
local function loaded(name)
local C = _G.C_AddOns
if not (C and C.IsAddOnLoaded) then
return false
end
local ok, on = pcall(C.IsAddOnLoaded, name)
return ok and on == true
end
UICompat.Loaded = loaded
-- ElvUI's engine table, once its settings are there.
function UICompat.ElvUI()
local elv = loaded("ElvUI") and _G.ElvUI
local E = type(elv) == "table" and elv[1]
if type(E) == "table" and type(E.private) == "table" then
return E
end
end
-- Whether a switch in ElvUI's per-character settings is on ("unitframe.enable").
function UICompat.ElvOn(path)
local E = UICompat.ElvUI()
local node = E and E.private
for key in path:gmatch("[^.]+") do
if type(node) ~= "table" then
return false
end
node = node[key]
end
return node == true
end
local function global(name)
local frame = _G[name]
return type(frame) == "table" and type(frame.GetObjectType) == "function" and frame or nil
end
local UNITS = {
player = { blizzard = "PlayerFrame", elv = "ElvUF_Player", eui = "EllesmereUIUnitFrames_Player" },
target = { blizzard = "TargetFrame", elv = "ElvUF_Target", eui = "EllesmereUIUnitFrames_Target" },
focus = { blizzard = "FocusFrame", elv = "ElvUF_Focus", eui = "EllesmereUIUnitFrames_Focus" },
}
-- Both UIs hide a unit frame by moving it into a hidden parent of their own.
local function parked(frame)
local parent = frame and frame.GetParent and frame:GetParent()
return parent ~= nil and parent ~= _G.UIParent
end
-- The frame of ElvUI or EllesmereUI that stands in for the game's player, target or focus
-- frame, or nil while the game's own one is in use.
function UICompat.Replacement(unit)
local names = UNITS[unit]
if not names then
return nil
end
if UICompat.ElvOn("unitframe.enable") and UICompat.ElvOn("unitframe.disabledBlizzardFrames." .. unit) then
local frame = global(names.elv)
if frame then
return frame
end
end
if loaded("EllesmereUIUnitFrames") and parked(global(names.blizzard)) then
return global(names.eui)
end
end
-- The unit frame on screen: the replacement if there is one, else the game's own.
function UICompat.UnitFrame(unit)
local names = UNITS[unit]
return UICompat.Replacement(unit) or (names and _G[names.blizzard]) or nil
end
-- The loot window: ElvUI's own while its loot window is on.
function UICompat.LootFrame()
if UICompat.ElvOn("general.loot") then
local frame = global("ElvLootFrame")
if frame then
return frame
end
end
return _G.LootFrame
end
-- ElvUI's smaller world map sets the map's scale itself.
function UICompat.OwnsWorldMapScale()
local E = UICompat.ElvUI()
local general = E and type(E.global) == "table" and E.global.general
return UICompat.ElvOn("general.worldMap") and type(general) == "table" and general.smallerWorldMap == true
end
