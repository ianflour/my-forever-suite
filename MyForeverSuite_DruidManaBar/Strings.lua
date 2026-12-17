local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.DRUIDMANABAR_EVERY_FORM = "Show in Every Form"
L.DRUIDMANABAR_EVERY_FORM_DESC = "Show the mana bar in caster, Travel, and Aquatic Form too, where "
.. "the player frame's own bar is already mana, so your mana is always in the same place."
L.DRUIDMANABAR_TEXT = "Show Text"
L.DRUIDMANABAR_TEXT_DESC ="Show your mana on the bar as the game's Status Text setting does on "
.. "the other bars, and under the mouse. Off, the bar never shows text."
L.DRUIDMANABAR_FORM_COLOR = "Lighter Blue"
L.DRUIDMANABAR_FORM_COLOR_DESC = "Fill the mana bar a lighter blue, so it never looks like the "
.. "player frame's own dark blue mana bar, which sits right above it in caster form with Show "
.. "in Every Form on."
