local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTREPUTATION_LINE = "%s reputation with %s"
L.QUESTREPUTATION_SHOW = "Show In"
L.QUESTREPUTATION_SHOW_DESC = "Where the reputation goes: a button for each faction in the quest's "
.. "Rewards, or lines at the bottom of its description. The quest log's popup window always "
.. "uses lines."
L.QUESTREPUTATION_SHOW_REWARDS = "Rewards"
L.QUESTREPUTATION_SHOW_DESCRIPTION = "Description"
L.QUESTREPUTATION_ICON = "Icon"
L.QUESTREPUTATION_ICON_DESC = "The icon on each faction's button in the quest's Rewards."
L.QUESTREPUTATION_ICON_NEEDS = "Needs Show In set to Rewards."
L.QUESTREPUTATION_ICON_HANDSHAKE = "Handshake"
L.QUESTREPUTATION_ICON_BANNER = "Your Faction's Banner"
