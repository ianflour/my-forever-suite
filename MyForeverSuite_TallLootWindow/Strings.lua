local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.TALLLOOTWINDOW_HEIGHT = "Highest"
L.TALLLOOTWINDOW_HEIGHT_DESC = "How tall the loot window may grow, as a share of the screen's height."
