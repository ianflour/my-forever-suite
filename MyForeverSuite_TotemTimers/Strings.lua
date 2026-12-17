local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.TOTEMTIMERS_DIR = "Growth Direction"
L.TOTEMTIMERS_DIR_DESC = "Which way more timers line up from the first."
L.TOTEMTIMERS_TIMER = "Time Position"
L.TOTEMTIMERS_TIMER_DESC = "Which side of each icon its time left shows on."
L.TOTEMTIMERS_ABOVE = "Above"
L.TOTEMTIMERS_BELOW = "Below"
L.TOTEMTIMERS_SPACING = "Icon Spacing"
L.TOTEMTIMERS_SPACING_DESC = "Extra space between the icons."
