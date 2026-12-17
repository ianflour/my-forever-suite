local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.PROFTOOLTIPS_SECTION_GATHERING = "Gathering"
L.PROFTOOLTIPS_SECTION_LOCKS = "Locks"
L.PROFTOOLTIPS_SECTION_ITEMS = "In Your Bags"
L.PROFTOOLTIPS_SHOW = "Show Skills"
L.PROFTOOLTIPS_SHOW_DESC = "Show gathering skills only for professions you have, or always (in red "
.. "without the profession)."
L.PROFTOOLTIPS_SHOW_KNOWN = "With the Profession"
L.PROFTOOLTIPS_SHOW_ALWAYS = "Always"
L.PROFTOOLTIPS_HERBALISM = "Herbs"
L.PROFTOOLTIPS_HERBALISM_DESC = "Show the Herbalism skill a herb needs when you point at it, in "
.. "the world or on the minimap."
L.PROFTOOLTIPS_MINING = "Ore"
L.PROFTOOLTIPS_MINING_DESC = "Show the Mining skill a vein or deposit needs when you point at "
.. "it, in the world or on the minimap."
L.PROFTOOLTIPS_SKINNING = "Creatures"
L.PROFTOOLTIPS_SKINNING_DESC = "Show the Skinning skill a beast needs, from its level."
L.PROFTOOLTIPS_LOCKPICKING = "Lockpicking"
L.PROFTOOLTIPS_LOCKPICKING_DESC = "Show the Lockpicking skill a locked lockbox or chest needs, "
.. "if you can pick locks."
L.PROFTOOLTIPS_BLACKSMITHING = "Skeleton Keys"
L.PROFTOOLTIPS_BLACKSMITHING_DESC = "Show the lock skill to blacksmiths too, colored against their best "
.. "skeleton key, and the skill each key opens in its tooltip."
L.PROFTOOLTIPS_KEY = "Opens locks up to %s (%d)"
L.PROFTOOLTIPS_ITEMS = "Items"
L.PROFTOOLTIPS_ITEMS_DESC = "Show in herb, ore, stone, and lockbox tooltips the skill needed to "
.. "gather or open them."
L.PROFTOOLTIPS_YOURS = "Your %s skill: %d"
L.PROFTOOLTIPS_GATHERED = "Gathered with %s (%d)"
L.PROFTOOLTIPS_LOCKPICKING_NAME = "Lockpicking"
L.PROFTOOLTIPS_BEAST = "Beast"
L.PROFTOOLTIPS_DRAGONKIN = "Dragonkin"
