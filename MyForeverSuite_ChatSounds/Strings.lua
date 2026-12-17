local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.CHATSOUNDS_NOTICE = "Whispers already play the game's own sound."
L.CHATSOUNDS_NOTICE_DESC = "The game plays a sound for a whisper by itself, so there's no option "
.. "for whispers here."
L.CHATSOUNDS_SOUND_DESC = "The sound played. Picking one plays it. Lines that come within two "
.. "seconds of a sound play nothing."
