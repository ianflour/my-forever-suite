local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.PETTOOLTIP_ALL_CLASSES = "For Every Class"
L.PETTOOLTIP_ALL_CLASSES_DESC = "Show the pet lines on every character, not only on hunters."
L.PETTOOLTIP_FAMILY_INFO = "Family Bonuses"
L.PETTOOLTIP_FAMILY_INFO_DESC = "Add the family's own ability and its hidden damage, armor and health bonus."
L.PETTOOLTIP_TAMEABLE = "Tameable %s"
L.PETTOOLTIP_SPEED = "attacks every %s"
L.PETTOOLTIP_SPEED_UNKNOWN = "speed not measured yet"
L.PETTOOLTIP_RARE = "rare"
L.PETTOOLTIP_ELITE = "elite"
L.PETTOOLTIP_BOSS = "dungeon boss"
L.PETTOOLTIP_TEACHES = "Teaches: %s"
L.PETTOOLTIP_FAMILY = "%s: %s"
L.PETTOOLTIP_BONUS_DAMAGE = "%+d%% damage"
L.PETTOOLTIP_BONUS_ARMOR = "%+d%% armor"
L.PETTOOLTIP_BONUS_HEALTH = "%+d%% health"
L.PETTOOLTIP_LOOK = "Look: %s"
L.PETTOOLTIP_DIET = "Eats: %s"
L.PETTOOLTIP_TOO_HIGH = "Too high to tame: you need level %d"
