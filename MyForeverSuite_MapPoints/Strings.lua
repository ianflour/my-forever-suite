local _, ns = ...
-- English texts only this module uses; they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.MAPPOINTS_PINS = "Show on World Map"
L.MAPPOINTS_PINS_DESC = "Show the icons on the World Map. The map's filter menu has the same switch."
L.MAPPOINTS_SECTION_SHOW = "Show"
L.MAPPOINTS_DUNGEONS = "Dungeon Entrances"
L.MAPPOINTS_DUNGEONS_DESC = "Where each dungeon's entrance is, with its level range. Needs QuestieDB."
L.MAPPOINTS_RAIDS = "Raid Entrances"
L.MAPPOINTS_RAIDS_DESC = "Where each raid's entrance is. Needs QuestieDB."
L.MAPPOINTS_FLIGHTS = "Flight Masters"
L.MAPPOINTS_FLIGHTS_DESC = "Every flight master the game knows of on the map."
L.MAPPOINTS_SPIRITS = "Spirit Healers"
L.MAPPOINTS_SPIRITS_DESC = "Where you can come back to life after dying."
L.MAPPOINTS_TRANSPORTS = "Boats, Zeppelins and Trams"
L.MAPPOINTS_TRANSPORTS_DESC = "The piers and towers of every transport, and where each one goes."
L.MAPPOINTS_OPPOSING = "Other Faction Too"
L.MAPPOINTS_OPPOSING_DESC = "Also show the other faction's flight masters, transports and spirit healers."
L.MAPPOINTS_TO = "%s to %s"
L.MAPPOINTS_BOAT = "Boat"
L.MAPPOINTS_ZEPPELIN = "Zeppelin"
L.MAPPOINTS_AIRSHIP = "Airship"
L.MAPPOINTS_TRAM = "Tram"
