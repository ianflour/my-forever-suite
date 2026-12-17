local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.BUFFTIMERS_NOTICE = "In combat, Blizzard's own timer may show instead."
L.BUFFTIMERS_NOTICE_DESC = "In combat the game may hide aura times from addons. Then Blizzard's "
.. "rounded timer shows until it can read them again."
L.BUFFTIMERS_BLIZZARD_OFF = "Blizzard's buff durations are off"
L.BUFFTIMERS_BLIZZARD_OFF_DESC = "Blizzard's buff durations are off, so no time shows under your "
.. "buffs and debuffs, ours included."
L.BUFFTIMERS_LIMIT = "Show Clock"
L.BUFFTIMERS_LIMIT_DESC = "Which auras get a clock. Longer ones keep Blizzard's timer."
L.BUFFTIMERS_LIMIT_1M = "Under 1 Minute"
L.BUFFTIMERS_LIMIT_10M = "Under 10 Minutes"
L.BUFFTIMERS_LIMIT_1H = "Under 1 Hour"
L.BUFFTIMERS_LIMIT_ALL = "Always"
L.BUFFTIMERS_SORT = "Sort Buffs"
L.BUFFTIMERS_SORT_DESC = "Order your buffs by time left, so the next to run out sits at one end "
.. "and buffs that never run out at the other. In a vertical bar, left is the top."
L.BUFFTIMERS_SORT_OFF = "Off"
L.BUFFTIMERS_SORT_LEFT = "Shortest on the Left"
L.BUFFTIMERS_SORT_RIGHT = "Shortest on the Right"
L.BUFFTIMERS_SORT_NOTICE = "In combat, buffs may go back to Blizzard's order."
L.BUFFTIMERS_SORT_NOTICE_DESC = "In combat the game may hide buff times from addons. A buff gained or "
.. "lost then puts your buffs back in Blizzard's order until the times can be read again."
L.BUFFTIMERS_HIDE_TRACKING = "Hide Tracking Buffs"
L.BUFFTIMERS_HIDE_TRACKING_DESC = "Leave minimap tracking, such as Find Herbs and Find Minerals, off "
.. "your buff bar. It still tracks, and you change it from the minimap's tracking menu."
L.BUFFTIMERS_HIDE_NOTICE = "In combat, a tracking buff may show again."
L.BUFFTIMERS_HIDE_NOTICE_DESC = "In combat the game may hide which buff is which from addons. A buff "
.. "gained or lost then shows the tracking buff until they can be read again."
