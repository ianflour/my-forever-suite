local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.COMPREHENDSCROLLS_NOTICE = "Works only out of combat."
L.COMPREHENDSCROLLS_NOTICE_DESC = "The game doesn't let addons change what a bag click does in "
.. "combat, so until combat ends a right-click works as Blizzard's does."
