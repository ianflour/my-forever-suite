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
L.BATTLEGROUNDTIMERS_ANNOUNCE_DESC = "When a tower, bunker or graveyard starts being captured, post when it falls in instance chat, e.g. \"Stonehearth Bunker: Horde capture in 5:01 (falls ~21:36)\". Only long captures like Alterac Valley's, once, and not when someone already posted it; click a capture to post it yourself. Only while the game allows addon chat: when it doesn't, nothing is sent and a click shows the line to copy and paste."
L.BATTLEGROUNDTIMERS_ANNOUNCE_LINE = "%s: %s capture in %s"
L.BATTLEGROUNDTIMERS_ANNOUNCE_AT = " (falls ~%s)"
