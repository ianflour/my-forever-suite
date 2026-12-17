local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.PARTYFRAMES_TEXT_SIZE = "Bar Text Size"
L.PARTYFRAMES_TEXT_SIZE_DESC = "How big the numbers on each party member's health and mana bars "
.. "are, against the size Blizzard draws them. At 100% they're left as Blizzard draws them."
L.PARTYFRAMES_STATUS_TEXT_OFF = "Status Text is off"
L.PARTYFRAMES_STATUS_TEXT_OFF_DESC = "The game's Status Text setting is off, so the bars show "
.. "their numbers only under the mouse."
L.PARTYFRAMES_NOTICE = "Changes wait for combat to end"
L.PARTYFRAMES_NOTICE_DESC = "The text sits on Blizzard's secure party frames, so a change made in "
.. "combat shows once combat ends. Raid-style party frames aren't changed."
