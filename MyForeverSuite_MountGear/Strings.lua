local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.MOUNTGEAR_NOTICE = "Waits for combat to end"
L.MOUNTGEAR_NOTICE_DESC = "Gear can't be changed in combat, so if you get off your mount in a "
.. "fight, your own gear goes back on when the fight ends. A trinket put back on can't be used "
.. "for 30 seconds, as with any trinket you put on. Only gear already bound to you is put on."
L.MOUNTGEAR_TRINKET = "Trinket"
L.MOUNTGEAR_TRINKET_DESC = "Put on Carrot on a Stick."
L.MOUNTGEAR_TRINKET_SLOT = "Trinket Slot"
L.MOUNTGEAR_TRINKET_SLOT_DESC = "Which of your two trinkets Carrot on a Stick takes the place of."
L.MOUNTGEAR_TRINKET_UPPER = "Upper"
L.MOUNTGEAR_TRINKET_LOWER = "Lower"
L.MOUNTGEAR_TRINKET_NO_USE = "Keep Trinkets You Can Use"
L.MOUNTGEAR_TRINKET_NO_USE_DESC = "Carrot on a Stick takes the place of a trinket you can't use "
.. "before one you can, so that one doesn't come back on cooldown. An empty trinket slot comes "
.. "first. When both trinkets can be used, or neither, Trinket Slot decides."
L.MOUNTGEAR_GLOVES = "Gloves"
L.MOUNTGEAR_GLOVES_DESC = "Put on gloves enchanted with Riding Skill."
L.MOUNTGEAR_BOOTS = "Boots"
L.MOUNTGEAR_BOOTS_DESC = "Put on boots with Mithril Spurs."
L.MOUNTGEAR_INSTANCES = "In Dungeons and Battlegrounds"
L.MOUNTGEAR_INSTANCES_DESC = "Change gear inside dungeons, raids, and battlegrounds too. Off, your "
.. "own gear stays on there."
L.MOUNTGEAR_CHAT_DESC = "Say in chat when your own gear couldn't be put back on."
L.MOUNTGEAR_MISSING = "Couldn't put %s back on: it isn't in your bags."
L.MOUNTGEAR_BAGS_FULL = "Your bags are full, so %s stays on."
