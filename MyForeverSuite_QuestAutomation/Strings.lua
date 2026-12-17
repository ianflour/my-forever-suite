local _, ns = ...
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTAUTOMATION_ACCEPT = "Accept Quests"
L.QUESTAUTOMATION_ACCEPT_DESC = "Accept quests as soon as an NPC offers them. Quests other players share: "
.. "see Accept Shared Quests."
L.QUESTAUTOMATION_TURN_IN = "Turn In Quests"
L.QUESTAUTOMATION_TURN_IN_DESC = "Hand in finished quests, and take the reward when there's no choice to make. "
.. "Quests that ask for gold, currencies or items other than quest items are left to you."
L.QUESTAUTOMATION_GOSSIP = "Pick Quests When Talking"
L.QUESTAUTOMATION_GOSSIP_DESC = "When you talk to an NPC, open the finished quests and new quests they have."
L.QUESTAUTOMATION_TRIVIAL = "Include Low-Level Quests"
L.QUESTAUTOMATION_TRIVIAL_DESC = "Also pick quests that are gray, far below your level."
L.QUESTAUTOMATION_REPEATABLE = "Include Repeatable Quests"
L.QUESTAUTOMATION_REPEATABLE_DESC = "Also pick daily, weekly and repeatable quests."
L.QUESTAUTOMATION_PAUSE = "Pause Key"
L.QUESTAUTOMATION_PAUSE_DESC = "Hold this key while talking to an NPC to do everything by hand."
L.QUESTAUTOMATION_SHARED = "Accept Shared Quests"
L.QUESTAUTOMATION_SHARED_DESC = "Accept quests other players share with you, and join the escort quests party members start. Hold the pause key to look first."
