local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.MACROICONSEARCH_BOX = "Spell or Item"
L.MACROICONSEARCH_TIP = "Shows the icons of the spells you know and the items you carry or wear "
.. "whose name has this in it. Clear it to see every icon again."
