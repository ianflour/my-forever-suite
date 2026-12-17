local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.BUFFREMINDERS_CLASS = "Class Buffs"
L.BUFFREMINDERS_CLASS_DESC = "Battle Shout, Arcane Intellect and armors, Fortitude and Inner Fire, Mark of "
.. "the Wild, Blessings and Auras, Demon Skin, Lightning Shield, Aspects and Trueshot Aura."
L.BUFFREMINDERS_WEAPONS = "Weapon Imbues"
L.BUFFREMINDERS_WEAPONS_DESC = "A Shaman's weapon imbue or a Rogue's poisons."
L.BUFFREMINDERS_PET = "Feed Pet"
L.BUFFREMINDERS_PET_DESC = "Remind a Hunter when the pet isn't happy."
L.BUFFREMINDERS_TALENTS = "Unspent Talent Points"
L.BUFFREMINDERS_TALENTS_DESC = "Show how many talent points you haven't spent."
L.BUFFREMINDERS_WARN = "Warn Before"
L.BUFFREMINDERS_WARN_DESC = "Show a buff you have when it has this little time left. 0 only shows missing ones."
L.BUFFREMINDERS_SIZE_DESC = "How big the icons are."
L.BUFFREMINDERS_MISSING = "Missing: %s"
L.BUFFREMINDERS_ENDING = "Running out: %s"
L.BUFFREMINDERS_NO_IMBUE = "Your weapon has no imbue or poison."
L.BUFFREMINDERS_IMBUE_ENDING = "Your weapon's imbue or poison runs out soon."
L.BUFFREMINDERS_FEED = "Your pet isn't happy. Feed it."
L.BUFFREMINDERS_TALENT_POINTS = "%d unspent talent points."
