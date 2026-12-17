local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.CHATLINKTOOLTIPS_POSITION = "Position"
L.CHATLINKTOOLTIPS_POSITION_DESC = "Where the tooltip shows: at your mouse, or in the usual spot of "
.. "the game's tooltips."
L.CHATLINKTOOLTIPS_AT_CURSOR = "At the Cursor"
L.CHATLINKTOOLTIPS_AT_DEFAULT = "Usual Spot"
