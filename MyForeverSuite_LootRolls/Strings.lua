local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.LOOTROLLS_WINDOW = "Roll Window"
L.LOOTROLLS_WINDOW_DESC = "Put every roll in one compact window in place of Blizzard's roll frames: the "
.. "item, the seconds left, the Need, Greed, Disenchant and Pass buttons, and under it everyone who "
.. "picked, with Need or Greed and their roll, the winner in green. Point at a roll to see all of them."
L.LOOTROLLS_WIDTH = "Window Width"
L.LOOTROLLS_WIDTH_DESC = "How wide the Roll Window is."
L.LOOTROLLS_LIST = "Players Listed"
L.LOOTROLLS_LIST_DESC = "How many players' picks show under each roll in the Roll Window. The rest are "
.. "on the roll's tooltip."
L.LOOTROLLS_GROW = "Grow"
L.LOOTROLLS_GROW_DESC = "Which way more rolls stack from the first."
L.LOOTROLLS_SPACING = "Spacing"
L.LOOTROLLS_SPACING_DESC = "The gap between rolls."
L.LOOTROLLS_FIXED = "Fixed Size"
L.LOOTROLLS_FIXED_DESC = "Keep the Roll Window one size instead of growing with each roll: it always has "
.. "room for the number of rolls below, and any more wait hidden until a slot frees up. Rolls you still "
.. "have to choose on get the slots first. Lower Players Listed to make each slot shorter."
L.LOOTROLLS_SLOTS = "Rolls Shown"
L.LOOTROLLS_SLOTS_DESC = "How many rolls the fixed-size Roll Window shows at once."
L.LOOTROLLS_MORE = { "+%d more roll", "+%d more rolls" }
L.LOOTROLLS_PREVIEW = "Preview Rolls"
L.LOOTROLLS_PREVIEW_DESC = "How many example rolls show while Edit Mode is open."
L.LOOTROLLS_TIMER = "Time Left"
L.LOOTROLLS_TIMER_DESC = "Show the seconds left to roll above each roll's timer bar."
L.LOOTROLLS_TIMER_TEXT = "%ds"
L.LOOTROLLS_COUNTS = "Roll Counts"
L.LOOTROLLS_COUNTS_DESC = "Show how many in your group have picked Need, Greed, and Pass on each "
.. "button, from the game's loot history."
L.LOOTROLLS_NAMES = "Roller Names"
L.LOOTROLLS_NAMES_DESC = "Point at a roll's Need, Greed, or Pass button to see who in your group has "
.. "picked it, from the game's loot history."
L.LOOTROLLS_NAMES_MORE = { "and %d more", "and %d more" }

L.LOOTROLLS_DISENCHANT_DESC = "A Disenchant button on the roll, beside Greed, when the item can be "
.. "disenchanted and the game's roll frame has no such button of its own."
L.LOOTROLLS_AUTO = "Auto Roll: %s"
L.LOOTROLLS_AUTO_DESC = "Roll Greed or Pass by itself on items of this quality. Never on an item "
.. "that binds when picked up: that one is always yours to decide."
L.LOOTROLLS_AUTO_ASK = "Ask Me"
L.LOOTROLLS_AUTO_DONE = "Auto Roll: %s on %s"
L.LOOTROLLS_CLOSELOOT = "Close Loot Window During Rolls"
L.LOOTROLLS_CLOSELOOT_DESC = "Close the loot window once only items being rolled on are left in it. "
.. "The rolls go on, and right clicks reach the world again."
L.LOOTROLLS_CHAT_DESC = "Say in chat when Auto Roll rolls for you."
L.LOOTROLLS_WINNER = "Won"
