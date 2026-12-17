local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.MOVABLEMENUBARS_MICRO = "Micro Menu"
L.MOVABLEMENUBARS_MICRO_DESC = "Let the micro menu (character, spellbook, talents and the other small "
.. "buttons) be moved and scaled in Layout Mode."
L.MOVABLEMENUBARS_BAGS = "Bag Bar"
L.MOVABLEMENUBARS_BAGS_DESC = "Let the bag bar (the backpack and bag slots) be moved and scaled in Layout Mode."
