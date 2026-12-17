local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTODECLINE_DUELS = "Duels"
L.AUTODECLINE_DUELS_DESC = "Turn down duel requests."
L.AUTODECLINE_PARTY_INVITES = "Party Invites"
L.AUTODECLINE_PARTY_INVITES_DESC = "Also turn down party invites."
L.AUTODECLINE_GUILD_INVITES = "Guild Invites"
L.AUTODECLINE_GUILD_INVITES_DESC = "Also turn down guild invites, even from friends."
L.AUTODECLINE_GUILD_CHARTERS = "Guild Charters"
L.AUTODECLINE_GUILD_CHARTERS_DESC = "Also turn down requests to sign a guild charter, even from "
.. "friends. Your own charter still opens."
L.AUTODECLINE_ALLOW_FRIENDS = "Allow Friends and Guild"
L.AUTODECLINE_ALLOW_FRIENDS_DESC = "Let duels and party invites from your friends, Battle.net "
.. "friends, and guildmates through."
L.AUTODECLINE_CHAT_DESC = "Say in chat whose duel, invite, or charter was turned down."
L.AUTODECLINE_DECLINED = "Declined a duel from %s."
L.AUTODECLINE_DECLINED_INVITE = "Declined a party invite from %s."
L.AUTODECLINE_DECLINED_GUILD_INVITE = "Declined a guild invite from %s."
L.AUTODECLINE_DECLINED_CHARTER = "Declined a guild charter from %s."
L.AUTODECLINE_SOMEONE = "someone"
L.AUTODECLINE_SHARED_QUESTS = "Shared Quests"
L.AUTODECLINE_SHARED_QUESTS_DESC = "Turn down quests other players share with you."
L.AUTODECLINE_JOIN_REQUESTS = "Requests to Join"
L.AUTODECLINE_JOIN_REQUESTS_DESC = "Turn down players asking to join your group, and invites a group member "
.. "suggests."
L.AUTODECLINE_DECLINED_QUEST = "Declined a quest shared by %s."
L.AUTODECLINE_DECLINED_JOIN = "Declined a request to join from %s."
