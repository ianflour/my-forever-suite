local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.SITUATIONGEAR_SECTION_ARGENT = "Argent Dawn"
L.SITUATIONGEAR_SECTION_PROFESSIONS = "Professions"
L.SITUATIONGEAR_ARGENT = "Argent Dawn Commission"
L.SITUATIONGEAR_ARGENT_DESC = "Put on the Argent Dawn Commission (undead drop Scourgestones for reputation) only where your kills "
.. "still give Argent Dawn reputation: in the Plaguelands until you're Honored, in Scholomance and Stratholme until "
.. "you're Revered. Your own trinket goes back on when you leave or reach that standing."
L.SITUATIONGEAR_GATHER = "Herbalism and Mining"
L.SITUATIONGEAR_GATHER_DESC = "When you point at an herb or a vein you can gather, put on your gear that raises that "
.. "profession. Not while mounted, so riding past nodes doesn't swap anything."
L.SITUATIONGEAR_SKINNING = "Skinning"
L.SITUATIONGEAR_SKINNING_DESC = "When you point at a corpse you can skin, put on your gear that raises Skinning."
L.SITUATIONGEAR_FISHING = "Fishing"
L.SITUATIONGEAR_FISHING_DESC = "While a fishing pole is in your hands, wear your gear that raises Fishing."
L.SITUATIONGEAR_LINGER = "Keep Gathering Gear On"
L.SITUATIONGEAR_LINGER_DESC = "How long gathering gear stays on after you last pointed at or gathered something, before "
.. "your own gear goes back on."
L.SITUATIONGEAR_SECONDS = "%d sec"
L.SITUATIONGEAR_CHAT_DESC = "Say in chat what was put on and why."
L.SITUATIONGEAR_PUT_ON = "Put on %s (%s)."
L.SITUATIONGEAR_BACK = "Your own gear is back on."
L.SITUATIONGEAR_MISSING = "Couldn't put %s back on: it's not in your bags."
L.SITUATIONGEAR_BAGS_FULL = "No room in your bags to take off %s."
L.SITUATIONGEAR_WHY_ARGENT = "Argent Dawn"
