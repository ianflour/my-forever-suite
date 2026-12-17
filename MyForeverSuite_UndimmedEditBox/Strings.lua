local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.UNDIMMEDEDITBOX_NOT_IM = "Needs \"Chat Style\" set to \"IM Style\""
L.UNDIMMEDEDITBOX_NOT_IM_DESC = "With another chat style the game hides the edit box until you "
.. "type, so there is nothing to keep bright."
