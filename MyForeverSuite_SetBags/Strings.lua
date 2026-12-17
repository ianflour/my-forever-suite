local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.SETBAGS_CHAT_DESC = "Say in chat when a set is given a bag and when items were moved."
L.SETBAGS_BAG = "Bag %d"
L.SETBAGS_MENU_TITLE = "Equipment Sets"
L.SETBAGS_NONE = "No Bag"
L.SETBAGS_NO_SETS = "No equipment sets yet."
L.SETBAGS_ASSIGNED = "%s's gear goes in %s."
L.SETBAGS_MOVED = "Moved %d set items into their bags."
L.SETBAGS_ASSIGN = "Assign Sets"
L.SETBAGS_ASSIGN_BUTTON = "Assign"
L.SETBAGS_ASSIGN_DESC = "Pick the bag for each equipment set."
L.SETBAGS_SORT = "Sort Now"
L.SETBAGS_SORT_BUTTON = "Sort"
L.SETBAGS_SORT_DESC = "Move each set's items into its bag now."
