local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.HIDEDAMAGEMETER_COMBAT = "Show in Combat"
L.HIDEDAMAGEMETER_COMBAT_DESC = "Show the damage meter all through a fight, and hide it again a moment "
.. "after the fight ends."
