local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.FISHINGLOG_TOOLTIP = "Catches in Tooltips"
L.FISHINGLOG_TOOLTIP_DESC = "On a fish or anything else you've fished up, show how many you've caught and the spot where it comes up most often."
L.FISHINGLOG_CAUGHT = "Fished up"
L.FISHINGLOG_CAUGHT_TEXT = "%d, best: %s (%d%%)"
L.FISHINGLOG_POOL_ID = "Pool %d"
L.FISHINGLOG_OPEN_WATER = "Open water"
L.FISHINGLOG_SKILL = "Fishing skill: %d"
L.FISHINGLOG_EMPTY = "Nothing logged yet: go fishing."
L.FISHINGLOG_ZONE_LINE = "%d catches, %d casts, %d got away, %d skill-ups"
L.FISHINGLOG_OPEN = "Fishing Log Window"
L.FISHINGLOG_OPEN_BUTTON = "Open"
L.FISHINGLOG_OPEN_DESC = "Show your catches by zone and pool. Also /fishlog."
L.FISHINGLOG_MACRO_WHAT = "the fishing log"
L.FISHINGLOG_RESET = "Clear the Log"
L.FISHINGLOG_RESET_BUTTON = "Clear"
L.FISHINGLOG_RESET_DESC = "Forget every catch logged, for all your characters."
L.FISHINGLOG_RESET_CONFIRM = "Clear the whole fishing log?"
L.FISHINGLOG_SLASH_HELP = "show your fishing log"
