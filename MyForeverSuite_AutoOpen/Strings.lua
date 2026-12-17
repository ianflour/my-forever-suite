local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTOOPEN_FREE_SLOTS = "Keep Bag Slots Free"
L.AUTOOPEN_FREE_SLOTS_DESC = "Open nothing while fewer bag slots than this are free, so what's "
.. "inside has somewhere to go."
L.AUTOOPEN_SPECIAL = "Open Special Containers"
L.AUTOOPEN_SPECIAL_DESC = "Also open the few containers usually left for you to decide on: raid "
.. "and world boss sacks of gems, holiday gifts, and trunks and crates that hold a quest item, "
.. "a recipe, or a piece of gear."
L.AUTOOPEN_PICK_LOCKS = "Pick Locks on Right Click"
L.AUTOOPEN_PICK_LOCKS_DESC = "Right-click a locked lockbox in your bags to cast Pick Lock on it, "
.. "then it's opened."
L.AUTOOPEN_CHAT_DESC ="Say in chat what was opened."
L.AUTOOPEN_OPENED = "Opened %s."
L.AUTOOPEN_COUNT = "%s x%d"
