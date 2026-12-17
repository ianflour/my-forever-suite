local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.HIDEMENUBARS_BAGS = "Bag Bar"
L.HIDEMENUBARS_BAGS_DESC = "Hide the bag bar."
L.HIDEMENUBARS_MICRO = "Micro Menu"
L.HIDEMENUBARS_MICRO_DESC = "Hide the micro menu: Character, Spellbook, Talents, and the rest."
L.HIDEMENUBARS_MOUSEOVER = "Show on Mouseover"
L.HIDEMENUBARS_MOUSEOVER_DESC = "Show a hidden bar while the mouse is over it, where you can click it "
.. "as usual. Off, it stays hidden."
L.HIDEMENUBARS_STATUS = "Status Bars"
L.HIDEMENUBARS_STATUS_DESC = "Hide the experience bar, and the second status bar such as a tracked reputation."
L.HIDEMENUBARS_STANCE = "Stance Bar"
L.HIDEMENUBARS_STANCE_DESC = "Hide the stance, form, aura and stealth buttons. Their key bindings still work."
