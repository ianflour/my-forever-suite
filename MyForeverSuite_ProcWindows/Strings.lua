local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.PROCWINDOWS_SOUND_DESC = "Play a sound when a window opens. Picking one plays it."
L.PROCWINDOWS_SIZE_DESC = "How big the icons are."
L.PROCWINDOWS_SAMPLE_DESC = "Show an Overpower icon for a moment, with the sound."
