local _, ns = ...
local format = string.format
local ipairs, pcall = ipairs, pcall
local CancelDuel, DeclineGroup, DeclineQuest = CancelDuel, DeclineGroup, DeclineQuest
local UnitExists, UnitIsPlayer, UnitName = UnitExists, UnitIsPlayer, UnitName
local QUEST_UNITS = { "questnpc", "npc" }
local L = ns.L
local Units = ns.Units
local module = ns.NewModule("AutoDecline", L.AUTODECLINE_DESC, {
enabled = false,
allowFriends = false,
duels = true,
partyInvites = false,
guildInvites = false,
guildCharters = false,
sharedQuests = false,
joinRequests = false,
chat = true,
})
module.title = L.AUTODECLINE_TITLE
module.category = "automation"
module.quickToggle = "other"
module.options = {
{ key = "duels", name = L.AUTODECLINE_DUELS, description = L.AUTODECLINE_DUELS_DESC },
{ key = "partyInvites", name = L.AUTODECLINE_PARTY_INVITES, description = L.AUTODECLINE_PARTY_INVITES_DESC },
{ key = "guildInvites", name = L.AUTODECLINE_GUILD_INVITES, description = L.AUTODECLINE_GUILD_INVITES_DESC,
added = "0.9.0" },
{ key = "guildCharters", name = L.AUTODECLINE_GUILD_CHARTERS, description = L.AUTODECLINE_GUILD_CHARTERS_DESC,
added = "0.9.0" },
{ key = "sharedQuests", name = L.AUTODECLINE_SHARED_QUESTS, description = L.AUTODECLINE_SHARED_QUESTS_DESC,
added = "1.12.0" },
{ key = "joinRequests", name = L.AUTODECLINE_JOIN_REQUESTS, description = L.AUTODECLINE_JOIN_REQUESTS_DESC,
added = "1.12.0", available = function()
return RespondToInviteConfirmation ~= nil
end, needs = L.SETTINGS_NEEDS_CLIENT },
{ key = "allowFriends", name = L.AUTODECLINE_ALLOW_FRIENDS, description = L.AUTODECLINE_ALLOW_FRIENDS_DESC },
ns.ChatOption(L.AUTODECLINE_CHAT_DESC),
}
local function who(name)
if ns.IsText(name, true) then
return name
end
return L.AUTODECLINE_SOMEONE
end
local function onDuel(_, name)
if module.db.allowFriends and ns.IsText(name)
and (Units.IsFriendName(name) or Units.IsGuildmateName(name)) then
return
end
CancelDuel()
ns.ClosePopup("DUEL_REQUESTED")
module:Print(format(L.AUTODECLINE_DECLINED, who(name)))
end
local function onInvite(invite)
if module.db.allowFriends
and (ns.GroupInvites.FromFriend(invite) or ns.GroupInvites.FromGuildmate(invite)) then
return false
end
DeclineGroup()
ns.GroupInvites.Close()
module:Print(format(L.AUTODECLINE_DECLINED_INVITE, who(invite.name)))
return true
end
local function syncInvites()
if module.db.partyInvites then
ns.GroupInvites.Add(module, ns.GroupInvites.DECLINE, onInvite)
else
ns.GroupInvites.Remove(module)
end
end
local function onGuildInvite(_, name)
if not DeclineGuild then
return
end
DeclineGuild()
ns.ClosePopup("GUILD_INVITE")
if GuildInviteFrame then
ns.ClosePopup(GuildInviteFrame)
end
module:Print(format(L.AUTODECLINE_DECLINED_GUILD_INVITE, who(name)))
end
local function onPetition()
if not (GetPetitionInfo and ClosePetition) then
return
end
local petitionType, _, _, _, originator, isOriginator = GetPetitionInfo()
if petitionType ~= "guild" or isOriginator then
return
end
ClosePetition()
module:Print(format(L.AUTODECLINE_DECLINED_CHARTER, who(originator)))
end
local function onQuestDetail()
local sharer
for _, unit in ipairs(QUEST_UNITS) do
if UnitExists(unit) and ns.IsTrue(UnitIsPlayer(unit)) then
sharer = unit
break
end
end
if not sharer then
return
end
local name = UnitName(sharer)
if module.db.allowFriends and (Units.IsFriend(sharer) or Units.IsGuildmate(sharer)) then
return
end
DeclineQuest()
module:Print(format(L.AUTODECLINE_DECLINED_QUEST, who(name)))
end
local function onJoinRequest(_, guid)
if not (RespondToInviteConfirmation and ns.IsText(guid)) then
return
end
if module.db.allowFriends and (Units.IsFriendGUID(guid) or Units.IsGuildmateGUID(guid)) then
return
end
local name
if C_PartyInfo and C_PartyInfo.GetInviteConfirmationInfo then
local ok, _, found = pcall(C_PartyInfo.GetInviteConfirmationInfo, guid)
name = ok and found or nil
end
RespondToInviteConfirmation(guid, false)
ns.ClosePopup("GROUP_INVITE_CONFIRMATION")
module:Print(format(L.AUTODECLINE_DECLINED_JOIN, who(name)))
end
local function onGuild()
if module.db.allowFriends then
Units.RequestGuildRoster()
end
end
module:OnWhile("duels", { DUEL_REQUESTED = onDuel })
module:OnWhile("guildInvites", { GUILD_INVITE_REQUEST = onGuildInvite })
module:OnWhile("guildCharters", { PETITION_SHOW = onPetition })
module:OnWhile("sharedQuests", { QUEST_DETAIL = onQuestDetail })
module:OnWhile("joinRequests", { GROUP_INVITE_CONFIRMATION = onJoinRequest })
function module:OnEnable()
self:On("PLAYER_GUILD_UPDATE", onGuild)
syncInvites()
if self.db.allowFriends then
Units.RequestGuildRoster()
end
end
function module:OnDisable()
ns.GroupInvites.Remove(self)
end
function module:OnOptionChanged(key)
if key == "partyInvites" then
syncInvites()
elseif key == "allowFriends" and self.db.allowFriends then
Units.RequestGuildRoster()
end
end
