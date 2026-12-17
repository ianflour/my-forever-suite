local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.COMBATALERT_TEST_DESC = "Show the entering combat alert, then the leaving one, without a fight."
L.COMBATALERT_ENTERING = "Entering Combat"
L.COMBATALERT_ENTERING_DESC = "Show a red alert when you enter combat."
L.COMBATALERT_LEAVING = "Leaving Combat"
L.COMBATALERT_LEAVING_DESC = "Show a green alert when you leave combat."
L.COMBATALERT_DURATION = "Duration"
L.COMBATALERT_DURATION_DESC = "How long the text stays up."
L.COMBATALERT_SOUND = "Play Sound"
L.COMBATALERT_SOUND_DESC = "Play a sound with each alert, for when you're looking somewhere else."
L.COMBATALERT_ENTER_SOUND = "Entering Sound"
L.COMBATALERT_ENTER_SOUND_DESC = "The sound played as you enter combat."
L.COMBATALERT_LEAVE_SOUND = "Leaving Sound"
L.COMBATALERT_LEAVE_SOUND_DESC = "The sound played as you leave combat."
