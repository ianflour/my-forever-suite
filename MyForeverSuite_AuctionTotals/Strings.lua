local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUCTIONTOTALS_FORMAT = "Listed: %s   Sold: %s"
L.AUCTIONTOTALS_PARTIAL = "%s +"
