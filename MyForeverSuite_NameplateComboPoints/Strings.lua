local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.NAMEPLATECOMBO_ICON = "Dot"
L.NAMEPLATECOMBO_ICON_DESC = "What each point looks like."
L.NAMEPLATECOMBO_ICON_CLASSIC = "Classic Point"
L.NAMEPLATECOMBO_ICON_ROGUE = "Rogue Point, Red"
L.NAMEPLATECOMBO_ICON_ROGUE_BLUE = "Rogue Point, Blue"
L.NAMEPLATECOMBO_POSITION = "Position"
L.NAMEPLATECOMBO_POSITION_DESC = "Where the dots sit on the nameplate."
L.NAMEPLATECOMBO_POSITION_ABOVE = "Above the Name"
L.NAMEPLATECOMBO_POSITION_BELOW = "Below the Health Bar"
L.NAMEPLATECOMBO_SIZE = "Size"
L.NAMEPLATECOMBO_SIZE_DESC = "How big the dots are."
L.NAMEPLATECOMBO_PREVIEW = "Preview Combo Points"
L.NAMEPLATECOMBO_PREVIEW_DESC = "Count made-up combo points up on your target's nameplate, one more each "
.. "second, to see where the dots sit. Works on any class: with Debug on at login the module is "
.. "there for all of them."
L.NAMEPLATECOMBO_PRINT = "Combo Points Read"
L.NAMEPLATECOMBO_PRINT_BUTTON = "Print"
L.NAMEPLATECOMBO_PRINT_DESC = "Print what the game gives for your combo points on your target, with "
.. "\"secret\" when an addon can't read the number, and whether the target has a nameplate."
L.NAMEPLATECOMBO_PRINT_LINE = "Combo points %s, most %d, target has a nameplate: %s"
