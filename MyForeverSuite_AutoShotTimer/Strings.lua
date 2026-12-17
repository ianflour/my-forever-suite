local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTOSHOTTIMER_HIDE_IDLE = "Hide When Not Shooting"
L.AUTOSHOTTIMER_HIDE_IDLE_DESC = "Show the bar only while Auto Shot is on (and until the last shot has reloaded)."
L.AUTOSHOTTIMER_TEXT = "Seconds on the Bar"
L.AUTOSHOTTIMER_TEXT_DESC = "Show the seconds to the next shot on the bar, and Stop! when you're moving while it should aim."
L.AUTOSHOTTIMER_WIDTH = "Width"
L.AUTOSHOTTIMER_WIDTH_DESC = "How wide the bar is."
L.AUTOSHOTTIMER_HEIGHT = "Height"
L.AUTOSHOTTIMER_HEIGHT_DESC = "How tall the bar is."
L.AUTOSHOTTIMER_STOP = "Stop!"