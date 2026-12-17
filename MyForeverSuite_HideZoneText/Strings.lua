local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.HIDEZONETEXT_ZONE = "Zone Name"
L.HIDEZONETEXT_ZONE_DESC = "Hide the zone's name, such as Elwynn Forest."
L.HIDEZONETEXT_SUBZONE = "Area Name"
L.HIDEZONETEXT_SUBZONE_DESC = "Hide the name of the place in the zone, such as Goldshire."
L.HIDEZONETEXT_PVP = "Territory Line"
L.HIDEZONETEXT_PVP_DESC = "Hide the line under the name that says whose territory it is, such as "
.. "Contested Territory or Sanctuary."
