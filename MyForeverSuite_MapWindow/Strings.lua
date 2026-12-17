local _, ns = ...
-- English texts only this module uses; they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.MAPWINDOW_SECTION_WORLD = "World Map"
L.MAPWINDOW_SECTION_COORDS = "Coordinates"
L.MAPWINDOW_SECTION_BATTLE = "Battlefield Map"
L.MAPWINDOW_SCALE = "Scale"
L.MAPWINDOW_SCALE_DESC = "How big the World Map window is. Movable Windows can move it."
L.MAPWINDOW_FADE = "Fade While Moving"
L.MAPWINDOW_FADE_DESC = "Let the World Map turn see-through while you move. Turn it off to keep the map solid."
L.MAPWINDOW_BLACKOUT = "No Dark Backdrop"
L.MAPWINDOW_BLACKOUT_DESC = "Don't darken the screen behind the World Map, and let clicks reach the world around it."
L.MAPWINDOW_FOLLOW = "Follow Zone Changes"
L.MAPWINDOW_FOLLOW_DESC = "While the map is open, switch it to the zone you enter."
L.MAPWINDOW_ARROW = "Player Arrow Size"
L.MAPWINDOW_ARROW_DESC = "How big your own arrow is on the World Map."
L.MAPWINDOW_GROUP = "Group Icon Size"
L.MAPWINDOW_GROUP_DESC = "How big your party and raid members' icons are on the World Map."
L.MAPWINDOW_PLAYER_COORDS = "Player Coordinates"
L.MAPWINDOW_PLAYER_COORDS_DESC = "Show where you stand on the World Map, in map coordinates."
L.MAPWINDOW_CURSOR_COORDS = "Cursor Coordinates"
L.MAPWINDOW_CURSOR_COORDS_DESC = "Show the map coordinates under the mouse on the World Map."
L.MAPWINDOW_BATTLE_SCALE_DESC = "How big the battlefield map is. Movable Windows can move it."
L.MAPWINDOW_OPACITY = "Opacity"
L.MAPWINDOW_OPACITY_DESC = "How solid the battlefield map is. Lower lets the world show through."
L.MAPWINDOW_BATTLE_ARROW_DESC = "How big your own arrow is on the battlefield map."
L.MAPWINDOW_BATTLE_GROUP_DESC = "How big your party and raid members' icons are on the battlefield map."
