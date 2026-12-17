local _, ns = ...
-- English texts only this module uses (the title and description are in the core).
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTLOGGUIDE_GIVER = "Given by"
L.QUESTLOGGUIDE_OBJECTIVES = "Where to do it"
L.QUESTLOGGUIDE_ENDER = "Turn in to"
L.QUESTLOGGUIDE_KILL = "Kill: "
L.QUESTLOGGUIDE_USE = "Use: "
L.QUESTLOGGUIDE_LOOT = "Loot %s from:"
L.QUESTLOGGUIDE_MORE = "   ...and %d more"
L.QUESTLOGGUIDE_ITEM_STARTS = "Starts from the item %s"
L.QUESTLOGGUIDE_SPOT = "Objective spot"
L.QUESTLOGGUIDE_CLICK = "Click: waypoint to %s"
L.QUESTLOGGUIDE_NO_WAYPOINT = "Can't set a waypoint on that map."
