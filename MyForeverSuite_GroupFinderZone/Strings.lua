local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.GROUPFINDERZONE_DIM_OWN = "Hide on Your Own Listing"
L.GROUPFINDERZONE_DIM_OWN_DESC = "Leave the zone off the listing of your own group."
