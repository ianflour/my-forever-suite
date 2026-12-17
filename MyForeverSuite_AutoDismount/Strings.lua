local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTODISMOUNT_DISMOUNT = "Dismount"
L.AUTODISMOUNT_DISMOUNT_DESC = "Get off your mount when you cast a spell, talk to a flight master, "
.. "or attack while mounted."
L.AUTODISMOUNT_STAND = "Stand Up"
L.AUTODISMOUNT_STAND_DESC = "Stand up when you cast a spell, loot, or attack while sitting."
L.AUTODISMOUNT_UNSHIFT = "Leave Shapeshift Form"
L.AUTODISMOUNT_UNSHIFT_DESC = "Leave a shapeshift form, like a druid's Bear or Cat Form, when you "
.. "cast a spell that can't be cast in it."
