local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.FOREVERQUESTICONS_LOG_DESC = "Show the icon in the quest log beside the world map."
L.FOREVERQUESTICONS_TRACKER_DESC = "Show the icon on quests in the objective tracker."
L.FOREVERQUESTICONS_GIVERS = "Quest Givers"
L.FOREVERQUESTICONS_GIVERS_DESC = "Show the icon in the list of quests a quest giver offers."
L.FOREVERQUESTICONS_DETAILS_DESC = "Show the icon after the quest's name at the top of its "
.. "details, in the quest window and on the map."
L.FOREVERQUESTICONS_SIZE ="Icon Size"
L.FOREVERQUESTICONS_SIZE_DESC = "How big the icon is here, next to the quest's name. A size that would "
.. "push a name onto another line leaves that name without the icon."
L.FOREVERQUESTICONS_ICON = "Icon"
L.FOREVERQUESTICONS_ICON_DESC = "The icon after the quest's name."
L.FOREVERQUESTICONS_ICON_MEDALLION = "Forever Medallion"
L.FOREVERQUESTICONS_ICON_INFINITY = "Infinity"
L.FOREVERQUESTICONS_ICON_LOGO = "Forever Logo"
L.FOREVERQUESTICONS_ICON_COIN = "WoW Coin"
L.FOREVERQUESTICONS_ICON_STAR = "Star"
L.FOREVERQUESTICONS_COLOR = "Color"
L.FOREVERQUESTICONS_COLOR_DESC = "The color of the icon, for one in a single color: in gold or blue it "
.. "stands out on the parchment of the quest windows."
L.FOREVERQUESTICONS_COLOR_ART = "Its Own"
L.FOREVERQUESTICONS_COLOR_GOLD = "Gold"
L.FOREVERQUESTICONS_COLOR_BLUE = "Forever Blue"
