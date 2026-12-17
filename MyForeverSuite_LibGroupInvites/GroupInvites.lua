local _, ns = ...
local ipairs, pcall, sort = ipairs, pcall, table.sort
local GroupInvites = {}
ns.GroupInvites = GroupInvites
GroupInvites.ACCEPT = 1
GroupInvites.DECLINE = 2
local answers = {}
local added = 0
local function onRequest(_, name, tank, healer, damage, _, _, _, guid, questSession)
local invite = {
name = ns.IsText(name, true) and name or nil,
guid = ns.IsText(guid, true) and guid or nil,
roles = ns.IsTrueOrSecret(tank) or ns.IsTrueOrSecret(healer) or ns.IsTrueOrSecret(damage),
questSession = ns.IsTrueOrSecret(questSession),
}
for _, answer in ipairs(answers) do
if answer.owner.enabled and answer.fn(invite) then
return
end
end
end
local function use(list)
sort(list, function(a, b)
if a.order ~= b.order then
return a.order < b.order
end
return a.n < b.n
end)
if #list > 0 and #answers == 0 then
ns.On("PARTY_INVITE_REQUEST", onRequest)
elseif #list == 0 and #answers > 0 then
ns.Off("PARTY_INVITE_REQUEST", onRequest)
end
answers = list
end
local function without(owner)
local list = {}
for _, answer in ipairs(answers) do
if answer.owner ~= owner then
list[#list + 1] = answer
end
end
return list
end
function GroupInvites.Add(owner, order, fn)
local list = without(owner)
added = added + 1
list[#list + 1] = { owner = owner, order = order, fn = fn, n = added }
use(list)
end
function GroupInvites.Remove(owner)
use(without(owner))
end
function GroupInvites.FromFriend(invite)
return ns.Units.IsFriendGUID(invite.guid)
or (invite.name ~= nil and ns.Units.IsFriendName(invite.name))
end
function GroupInvites.FromGuildmate(invite)
return ns.Units.IsGuildmateGUID(invite.guid)
or (invite.name ~= nil and ns.Units.IsGuildmateName(invite.name))
end
function GroupInvites.WouldLeaveQueue()
if not WillAcceptInviteRemoveQueues then
return false
end
local ok, leaves = pcall(WillAcceptInviteRemoveQueues)
return not ok or ns.IsTrueOrSecret(leaves)
end
function GroupInvites.Close()
local closed = ns.ClosePopup("PARTY_INVITE")
if LFGInvitePopup then
ns.ClosePopup(LFGInvitePopup)
end
return closed
end
local PARTY_SIZE, RAID_SIZE = 5, 40
function GroupInvites.CanInvite()
if C_PartyInfo and C_PartyInfo.CanInvite then
local ok, allowed = pcall(C_PartyInfo.CanInvite)
if ok and ns.IsReadable(allowed) then
return allowed and true or false
end
return false
end
if not ns.IsTrue(IsInGroup()) then
return true
end
return ns.IsTrue(UnitIsGroupLeader("player"))
or (ns.IsTrue(IsInRaid()) and ns.IsTrue(UnitIsGroupAssistant("player")))
end
function GroupInvites.Group()
local group, raid = ns.IsTrue(IsInGroup()), ns.IsTrue(IsInRaid())
local count = GetNumGroupMembers()
local full
if not ns.IsNumber(count) then
full = group
else
full = count >= (raid and RAID_SIZE or PARTY_SIZE)
end
return {
group = group,
raid = raid,
leader = not group or ns.IsTrue(UnitIsGroupLeader("player")),
full = full,
}
end
function GroupInvites.Invite(name)
if C_PartyInfo and C_PartyInfo.InviteUnit then
C_PartyInfo.InviteUnit(name)
elseif InviteUnit then
InviteUnit(name)
end
end
function GroupInvites.InviteGameAccount(gameAccountID, name)
if C_BattleNet and C_BattleNet.InviteFriend then
C_BattleNet.InviteFriend(gameAccountID)
else
GroupInvites.Invite(name)
end
end
function GroupInvites.ConvertToRaid()
local convert = C_PartyInfo and C_PartyInfo.ConvertToRaid
if not convert then
return false
end
if C_PartyInfo.AllowedToDoPartyConversion then
local ok, allowed = pcall(C_PartyInfo.AllowedToDoPartyConversion, true)
if not (ok and ns.IsTrue(allowed)) then
return false
end
end
convert()
return true
end
