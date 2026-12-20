local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.RANGETEXT_SHOW_YARDS = "Show Yards"
L.RANGETEXT_SHOW_YARDS_DESC = "Show how far away your target is, as a band of yards such as 13–23 yd."
L.RANGETEXT_CHECK = "Range Check"
L.RANGETEXT_CHECK_DESC = "Like DBM's /range: show in green or red whether your target is within this distance. /yards 10 sets it from chat; /yards alone turns it off. A distance without its own check goes up to the next one, as in DBM."
L.RANGETEXT_CHECK_OFF = "Off"
L.RANGETEXT_YARDS_N = "%d yards"
L.RANGETEXT_FRIENDLY = "Friendly Targets Too"
L.RANGETEXT_FRIENDLY_DESC = "Also show the range to a target you can't attack. In combat the game doesn't let addons measure yards to friendly players."
L.RANGETEXT_COMBAT_ONLY = "Only in Combat"
L.RANGETEXT_COMBAT_ONLY_DESC = "Hide the text out of combat."
L.RANGETEXT_STATE_MELEE = "In Melee Range"
L.RANGETEXT_STATE_RANGED = "In Weapon Range"
L.RANGETEXT_STATE_CLOSE = "Too Close to Shoot"
L.RANGETEXT_STATE_OUT = "Out of Range"
L.RANGETEXT_WITHIN = "within %d yd"
L.RANGETEXT_BETWEEN = "%d–%d yd"
L.RANGETEXT_OVER = "over %d yd"
L.RANGETEXT_INSIDE = "within %d"
L.RANGETEXT_OUTSIDE = "outside %d"
L.RANGETEXT_CHECK_SET = "Range check: %d yards."
L.RANGETEXT_CHECK_CLEARED = "Range check off."
L.RANGETEXT_SLASH_HELP = "/yards 10: show whether your target is within 10 yards. /yards: turn it off."
