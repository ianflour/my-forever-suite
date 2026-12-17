local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.PROFESSIONCOOLDOWNS_ALTS = "Other Characters"
L.PROFESSIONCOOLDOWNS_ALTS_DESC = "Also tell you when a cooldown on another of your characters is ready."
L.PROFESSIONCOOLDOWNS_ALERT = "On-Screen Alert"
L.PROFESSIONCOOLDOWNS_ALERT_DESC = "Show the message in the middle of the screen as well."
L.PROFESSIONCOOLDOWNS_SOUND_DESC = "Play a sound when a cooldown is ready. Picking one plays it."
L.PROFESSIONCOOLDOWNS_CHAT_DESC = "Say in chat which cooldown is ready."
L.PROFESSIONCOOLDOWNS_READY = "%s is ready."
L.PROFESSIONCOOLDOWNS_READY_ALT = "%s is ready on %s."
L.PROFESSIONCOOLDOWNS_NOW = "Ready"
L.PROFESSIONCOOLDOWNS_LIST = "List Cooldowns"
L.PROFESSIONCOOLDOWNS_LIST_BUTTON = "List"
L.PROFESSIONCOOLDOWNS_LIST_DESC = "Print every profession cooldown the Suite knows of, with the time left."
L.PROFESSIONCOOLDOWNS_NONE = "No profession cooldowns known yet. Craft one, or open a profession window."
L.PROFESSIONCOOLDOWNS_SAMPLE_DESC = "Give a ready message now, in every way turned on."
