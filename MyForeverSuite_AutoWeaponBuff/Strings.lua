local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTOWEAPONBUFF_NOTICE = "Works only out of combat."
L.AUTOWEAPONBUFF_NOTICE_DESC = "The game doesn't let addons change what a bag or action bar click "
.. "does in combat, so until combat ends they work as Blizzard's do."
L.AUTOWEAPONBUFF_WARN = "Warn When No Weapon Fits"
L.AUTOWEAPONBUFF_WARN_DESC = "When no equipped weapon can take the item, like a weightstone with "
.. "only blades, say so in red at the top of the screen instead of bringing up a cursor."
L.AUTOWEAPONBUFF_WARN_TEXT = "No equipped weapon can take %s."
L.AUTOWEAPONBUFF_WARN_TEXT_ANY = "No equipped weapon can take that."
L.AUTOWEAPONBUFF_PRINT = "Print Weapon Checks"
L.AUTOWEAPONBUFF_PRINT_DESC = "Print in chat, each time you use a weapon buff from your bags or a bar, "
.. "which kind of item it is and which weapon slot was picked, and each time it learns a weapon "
.. "an item goes on."
L.AUTOWEAPONBUFF_PRINT_LINE = "Weapon buff: %s kind=%s -> slot %s"
L.AUTOWEAPONBUFF_LEARNED_LINE = "Weapon buff learned: %s goes on %s."
