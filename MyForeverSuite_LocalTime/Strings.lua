local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.LOCALTIME_CLOCK_DESC ="The clock's own Use Local Time setting: your computer's time instead of "
.. "the realm's. The calendar follows it, so the clock and the calendar always agree."
L.LOCALTIME_NOTICE = "Events stay on the realm's day in the calendar."
L.LOCALTIME_NOTICE_DESC = "A time with +1 after it is the next day in your time, and -1 the day "
.. "before. The time you pick for a new event is still the realm's, with yours under it."
L.LOCALTIME_NEXT_DAY = "%s +1"
L.LOCALTIME_PREVIOUS_DAY = "%s -1"
L.LOCALTIME_YOUR_TIME = "Your time: %s"
