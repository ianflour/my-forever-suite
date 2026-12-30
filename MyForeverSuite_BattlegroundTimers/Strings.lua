local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.BATTLEGROUNDTIMERS_SPIRIT = "Spirit Healer"
L.BATTLEGROUNDTIMERS_SPIRIT_DESC = "While you're dead, the time to the spirit healer's next resurrection."
L.BATTLEGROUNDTIMERS_CAPTURES = "Captures"
L.BATTLEGROUNDTIMERS_CAPTURES_DESC = "The time left on each base, tower or graveyard being captured, in the color of the side taking it. The first capture uses the usual time (1 minute, about 5 minutes in Alterac Valley); every capture that goes through teaches the real time."
L.BATTLEGROUNDTIMERS_PREDICT = "Arathi Basin Winner"
L.BATTLEGROUNDTIMERS_PREDICT_DESC = "Who wins at the current pace, how soon, and the final score, from the bases and resources at the top of the screen."
L.BATTLEGROUNDTIMERS_FLAGS = "Warsong Gulch Flags"
L.BATTLEGROUNDTIMERS_FLAGS_DESC = "After a flag capture, when the flags are back at their bases."
L.BATTLEGROUNDTIMERS_SPIRIT_LINE = "|cffaaffaaResurrection|r  %s"
L.BATTLEGROUNDTIMERS_FLAGS_LINE = "|cffffd200Flags back|r  %s"
L.BATTLEGROUNDTIMERS_PREDICT_LINE = "%s%s|r win in %s  ·  %d to %d"
L.BATTLEGROUNDTIMERS_ANNOUNCE = "Post Captures in Instance Chat"
L.BATTLEGROUNDTIMERS_ANNOUNCE_DESC = "Post long captures like Alterac Valley's in instance chat, e.g. \"Stonehearth Bunker: Horde capture, falls ~21:36\". A Post button above the panel sends the running captures (it works all through a battleground; its text only updates out of combat). Captures also post by themselves, once and not when someone already did, while the game allows addon chat."
L.BATTLEGROUNDTIMERS_POST = "Post"
L.BATTLEGROUNDTIMERS_POST_LINE = "%s: %s capture, falls ~%s"
L.BATTLEGROUNDTIMERS_ANNOUNCE_LINE = "%s: %s capture in %s"
L.BATTLEGROUNDTIMERS_ANNOUNCE_AT = " (falls ~%s)"
