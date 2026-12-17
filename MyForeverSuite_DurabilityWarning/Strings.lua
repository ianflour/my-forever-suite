local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.DURABILITYWARNING_THRESHOLD = "Warn Below"
L.DURABILITYWARNING_THRESHOLD_DESC = "Warn when an item you wear drops below this much durability."
L.DURABILITYWARNING_BROKEN = "Warn When Broken"
L.DURABILITYWARNING_BROKEN_DESC = "Warn once more when an item you wear breaks and stops giving "
.. "its stats."
L.DURABILITYWARNING_ALERT = "On-Screen Alert"
L.DURABILITYWARNING_ALERT_DESC = "Show the warning in red in the middle of the screen, where the "
.. "game says \"Inventory is full\"."
L.DURABILITYWARNING_SOUND_DESC = "Play a sound with the warning. Picking one plays it."
L.DURABILITYWARNING_CHAT_DESC = "Say in chat which item is worn and how much is left. Gear that's "
.. "already worn when you log in gets only this line, once you've loaded in."
L.DURABILITYWARNING_LOW_ITEM = "%s is at %d%% durability. Repair it soon."
L.DURABILITYWARNING_LOW_GEAR = "Your gear is at %d%% durability. Repair it soon."
L.DURABILITYWARNING_BROKEN_ITEM = "%s is broken. Repair it to get its stats back."
L.DURABILITYWARNING_BROKEN_GEAR = "An item you wear is broken. Repair it to get its stats back."
L.DURABILITYWARNING_ALERT_LOW = "Your gear is at %d%% durability"
L.DURABILITYWARNING_ALERT_BROKEN = "An item you wear is broken"
L.DURABILITYWARNING_TEST_DESC = "Give the low durability warning now, in every way turned on."
