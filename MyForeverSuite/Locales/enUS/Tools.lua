local _, ns = ...
local L = ns.NewLocale("enUS")
if not L then
return
end
L.CONSOLEVARIABLES_TITLE = "Console Variables"
L.CONSOLEVARIABLES_DESC ="Browse the game's console variables (CVars) on a page in Settings, "
.. "change them, lock the ones you want kept, even those the game puts back at every login, and "
.. "save them all to put back later."
L.CONSOLEVARIABLES_CATEGORY_NAMEPLATES = "Nameplates"
L.CONSOLEVARIABLES_POP_ZOOM = "Max Camera Distance"
L.CONSOLEVARIABLES_POP_DEATH = "Death Effect"
L.CONSOLEVARIABLES_POP_ROTATE = "Rotate Minimap"
L.CONSOLEVARIABLES_POP_FARCLIP = "View Distance"
L.CONTROLLERMODE_TITLE = "Controller Mode"
L.CONTROLLERMODE_DESC = "Keep one setup for the controller interface and one for keyboard and mouse: a "
.. "My Forever Suite profile, an Edit Mode layout, and a set of addons each. Logging in on the other "
.. "interface switches to its setup."
L.CONTROLLERMODE_ADDONS = "AddOns"
L.PROFILER_SOURCE_PLATE_ADDED = "Nameplate added"
L.PROFILER_SOURCE_PLATE_REMOVED = "Nameplate removed"
L.PROFILER_SOURCE_PLATE_CAST = "Nameplate cast bar"
