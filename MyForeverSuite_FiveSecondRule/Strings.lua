local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.FIVESECONDRULE_TICKS = "Show Regeneration Ticks"
L.FIVESECONDRULE_TICKS_DESC = "After the five seconds, fill the bar once every two seconds in grey, timed to "
.. "your mana ticks, while your mana isn't full."
L.FIVESECONDRULE_HIDE_FULL = "Hide at Full Mana"
L.FIVESECONDRULE_HIDE_FULL_DESC = "Hide the bar while your mana is full and the five seconds aren't running."
L.FIVESECONDRULE_WIDTH = "Width"
L.FIVESECONDRULE_WIDTH_DESC = "How wide the bar is."
L.FIVESECONDRULE_HEIGHT = "Height"
L.FIVESECONDRULE_HEIGHT_DESC = "How tall the bar is."
L.FIVESECONDRULE_SAMPLE_DESC = "Run the five seconds now, as after casting a spell."
