local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.MAILCHARACTERS_HEADING = "Your Characters"
L.MAILCHARACTERS_OTHER_SIDE = "Show the Other Side"
L.MAILCHARACTERS_OTHER_SIDE_DESC = "Also list your characters of the other faction, at the bottom and marked. The game doesn't deliver mail between factions."
L.MAILCHARACTERS_NONE = "No other characters yet. Each one shows up here once you've logged into it with My Forever Suite."
L.MAILCHARACTERS_UNNAMED = "%d more show up once you've logged into them again (their full name wasn't saved yet)."
