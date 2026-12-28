local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.NAMEPLATETHREAT_SIDE = "Text Side"
L.NAMEPLATETHREAT_SIDE_DESC = "Where the percent sits on the nameplate."
L.NAMEPLATETHREAT_SIDE_RIGHT = "Right"
L.NAMEPLATETHREAT_SIDE_LEFT = "Left"
L.NAMEPLATETHREAT_SIDE_TOP = "Above"
L.NAMEPLATETHREAT_SIZE = "Text Size"
L.NAMEPLATETHREAT_SIZE_DESC = "How big the percent is."
