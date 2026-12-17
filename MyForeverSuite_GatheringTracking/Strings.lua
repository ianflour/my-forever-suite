local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.GATHERINGTRACKING_TRACK = "Track"
L.GATHERINGTRACKING_TRACK_DESC = "Which tracking to keep on. The game tracks one at a time, so both "
.. "take turns."
L.GATHERINGTRACKING_TRACK_BOTH = "Minerals and Herbs"
L.GATHERINGTRACKING_TRACK_MINERALS = "Minerals Only"
L.GATHERINGTRACKING_TRACK_HERBS = "Herbs Only"
L.GATHERINGTRACKING_REAPPLY = "Turn Back On"
L.GATHERINGTRACKING_REAPPLY_DESC = "After logging in, zoning, or coming back to life, turn tracking "
.. "back on if nothing is being tracked: another tracking spell such as Track Beasts if "
.. "that was on last, or else what you chose here. Turning it off yourself lasts until then."
L.GATHERINGTRACKING_TREASURE = "Find Treasure"
L.GATHERINGTRACKING_TREASURE_DESC = "Keep the Dwarf's Find Treasure on too. It takes turns with the "
.. "tracking chosen above, or is the one kept on if you know neither."
L.GATHERINGTRACKING_SWAP = "Swap Between Them"
L.GATHERINGTRACKING_SWAP_DESC = "Swap between the tracking you chose while one of them is on. "
.. "Waits during combat, casting, and flights."
L.GATHERINGTRACKING_SWAP_EVERY_NAME = "Swap Every"
L.GATHERINGTRACKING_SWAP_EVERY_DESC = "How long to wait between swaps."
L.GATHERINGTRACKING_MUTE_SWAP = "Mute Swap Sound"
L.GATHERINGTRACKING_MUTE_SWAP_DESC = "Turn the game's sound effects off for the moment of each swap, so "
.. "the tracking spell is silent. Another sound playing right then can be cut short."
L.GATHERINGTRACKING_ANNOUNCE = "Say When Turned Back On"
L.GATHERINGTRACKING_ANNOUNCE_DESC = "Say in chat when tracking has been turned back on for you, once "
.. "the game shows it as on. Useful with the tracking buff hidden."
L.GATHERINGTRACKING_ANNOUNCED = "%s is back on."
L.GATHERINGTRACKING_CHAT = "Warning Messages"
L.GATHERINGTRACKING_CHAT_DESC = "Say in chat when the game stops Gathering Tracking from changing "
.. "tracking."
L.GATHERINGTRACKING_FAILED = "Gathering Tracking couldn't change tracking: %s"
L.GATHERINGTRACKING_BLOCKED = "The game blocked Gathering Tracking from changing tracking. It stops "
.. "until /reload."
