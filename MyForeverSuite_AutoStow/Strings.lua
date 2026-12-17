local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTOSTOW_DELAY = "Delay"
L.AUTOSTOW_DELAY_DESC = "How long your weapons stay out, after combat or after you draw them, "
.. "before they're put away."
L.AUTOSTOW_OUTSIDE_ONLY = "Only Out of Instances"
L.AUTOSTOW_OUTSIDE_ONLY_DESC = "Leave your weapons out in dungeons, raids and battlegrounds, where "
.. "the next pull is never far off."
L.AUTOSTOW_LOG = "Log Sheath State"
L.AUTOSTOW_LOG_DESC = "Print in chat, with timestamps, every change of the sheath state (1 away, "
.. "2 melee, 3 ranged) out of combat, and every toggle Auto Stow or you make."
L.AUTOSTOW_LOG_LINE = "Auto Stow %.2f: %s"
L.AUTOSTOW_LOG_STATE = "state %s"
L.AUTOSTOW_LOG_COMBAT_END = "combat ended, state %s"
L.AUTOSTOW_LOG_COMBAT_START = "combat started, not watching"
L.AUTOSTOW_LOG_TOGGLE = "toggling, state before %s"
L.AUTOSTOW_LOG_TOGGLED = "toggle took, state %s"
L.AUTOSTOW_LOG_AGAIN = "toggle changed nothing, state %s, trying once more"
L.AUTOSTOW_LOG_NO_CHANGE ="toggle changed nothing, leaving state %s until it changes"
L.AUTOSTOW_LOG_GAVE_UP = "still not away after %d toggles, leaving state %s until it changes"
L.AUTOSTOW_LOG_PLAYER = "you pressed Sheath, state %s, delay starts again"
