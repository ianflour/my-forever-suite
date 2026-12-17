local _, ns = ...
local UnitInParty, UnitInRaid, UnitGUID, UnitIsInMyGuild = UnitInParty, UnitInRaid, UnitGUID, UnitIsInMyGuild
local C_FriendList, C_BattleNet, C_TooltipInfo, type = C_FriendList, C_BattleNet, C_TooltipInfo, type
local tonumber = tonumber
local C_RecentAllies, C_GuildInfo, IsInGuild, IsGuildMember = C_RecentAllies, C_GuildInfo, IsInGuild, IsGuildMember
local BNGetNumFriends, GetNumGuildMembers, GetGuildRosterInfo = BNGetNumFriends, GetNumGuildMembers, GetGuildRosterInfo
local UnitPlayerControlled, UnitCreatureType, UnitIsOtherPlayersPet = UnitPlayerControlled, UnitCreatureType, UnitIsOtherPlayersPet
local GetPlayerInfoByGUID, UnitTokenFromGUID, UnitLevel = GetPlayerInfoByGUID, UnitTokenFromGUID, UnitLevel
local readable = ns.IsReadable
local Units = {}
ns.Units = Units
local busy = ns.IsTrueOrSecret
function Units.PlayerCasting()
return busy(UnitCastingInfo and UnitCastingInfo("player"))
or busy(UnitChannelInfo and UnitChannelInfo("player"))
end
function Units.PlayerBusy()
if InCombatLockdown() then
return "combat"
elseif busy(UnitIsDeadOrGhost("player")) then
return "dead"
elseif busy(UnitOnTaxi("player")) then
return "taxi"
elseif Units.PlayerCasting() then
return "casting"
end
return nil
end
function Units.InGroup(unit)
local party, raid = UnitInParty(unit), UnitInRaid(unit)
return (readable(party) and party) or (readable(raid) and raid ~= nil) or false
end
function Units.IsFriend(unit)
return Units.IsFriendGUID(UnitGUID(unit))
end
function Units.IsFriendGUID(guid)
if not ns.IsText(guid, true) then
return false
end
if C_FriendList and C_FriendList.IsFriend and C_FriendList.IsFriend(guid) then
return true
end
return C_BattleNet and C_BattleNet.GetAccountInfoByGUID
and C_BattleNet.GetAccountInfoByGUID(guid) ~= nil or false
end
function Units.IsGuildmateGUID(guid)
if not (IsGuildMember and ns.IsText(guid, true)) then
return false
end
local mate = IsGuildMember(guid)
return readable(mate) and mate and true or false
end
Units.RECENT_ALLY_EVENTS = { "RECENT_ALLIES_CACHE_UPDATE", "RECENT_ALLIES_DATA_READY" }
function Units.HasRecentAllies()
return C_RecentAllies and C_RecentAllies.IsRecentAllyByGUID and true or false
end
function Units.IsRecentAlly(unit)
if not Units.HasRecentAllies() then
return false
end
local guid = UnitGUID(unit)
if not (readable(guid) and guid) then
return false
end
local ally = C_RecentAllies.IsRecentAllyByGUID(guid)
return readable(ally) and ally or false
end
function Units.IsGuildmate(unit)
local mate = UnitIsInMyGuild and UnitIsInMyGuild(unit)
return readable(mate) and mate or false
end
local function bare(name)
if not ns.IsText(name) then
return nil
end
return (name:match("^([^%-]+)") or name):lower()
end
local function eachFriend(fn)
if not (C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetFriendInfoByIndex) then
return false
end
for i = 1, C_FriendList.GetNumFriends() or 0 do
local info = C_FriendList.GetFriendInfoByIndex(i)
if info and fn(info) then
return true
end
end
return false
end
local function eachGuildmate(fn)
if not (IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo) then
return false
end
for i = 1, (GetNumGuildMembers()) do
if fn(GetGuildRosterInfo(i)) then
return true
end
end
return false
end
function Units.IsFriendName(name)
local want = bare(name)
if not want then
return false
end
if eachFriend(function(info) return bare(info.name) == want end) then
return true
end
if BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo then
for i = 1, (BNGetNumFriends()) do
local info = C_BattleNet.GetFriendAccountInfo(i)
local game = info and info.gameAccountInfo
if game and bare(game.characterName) == want then
return true
end
end
end
return false
end
function Units.RequestGuildRoster()
if IsInGuild() and C_GuildInfo and C_GuildInfo.GuildRoster then
C_GuildInfo.GuildRoster()
end
end
function Units.IsGuildmateName(name)
local want = bare(name)
if not want then
return false
end
return eachGuildmate(function(rosterName)
return bare(rosterName) == want
end)
end
local function readNumber(value)
if ns.IsNumber(value) and value > 0 then
return value
end
end
local function readText(value)
if ns.IsText(value, true) then
return value
end
end
function Units.PlayerDetails(guid, name)
local d = { friend = false, guild = false }
local hasGuid = ns.IsText(guid, true)
local want = bare(name)
local function matches(otherGuid, otherName)
if hasGuid and ns.IsText(otherGuid, true) then
return otherGuid == guid
end
return want ~= nil and bare(otherName) == want
end
if hasGuid then
if GetPlayerInfoByGUID then
local class, token, race = GetPlayerInfoByGUID(guid)
d.class, d.classToken, d.race = readText(class), readText(token), readText(race)
end
d.friend = Units.IsFriendGUID(guid)
d.guild = Units.IsGuildmateGUID(guid)
local unit = UnitTokenFromGUID and UnitTokenFromGUID(guid)
if readText(unit) then
d.level = readNumber(UnitLevel(unit))
d.online = true
end
end
eachFriend(function(info)
if not matches(info.guid, info.name) then
return false
end
d.friend = true
d.online = info.connected and true or false
if d.online then
d.level = d.level or readNumber(info.level)
d.zone = readText(info.area)
end
d.class = d.class or readText(info.className)
return true
end)
eachGuildmate(function(rosterName, _, _, level, class, zone, _, _, online, _, token, _, _, _, _, _,
rosterGuid)
if not matches(rosterGuid, rosterName) then
return false
end
d.guild = true
d.online = online and true or false
d.level = d.level or readNumber(level)
d.class, d.classToken = d.class or readText(class), d.classToken or readText(token)
if d.online then
d.zone = d.zone or readText(zone)
end
return true
end)
return d
end
local SUMMON_TYPES = {
[11] = "totem",
[12] = "companion",
}
function Units.SummonKind(unit)
local _, kind = UnitCreatureType(unit)
if ns.IsNumber(kind) and SUMMON_TYPES[kind] then
return SUMMON_TYPES[kind]
end
local controlled = UnitPlayerControlled(unit)
if readable(controlled) and controlled then
return "pet"
end
if UnitIsOtherPlayersPet then
local pet = UnitIsOtherPlayersPet(unit)
if readable(pet) and pet then
return "pet"
end
end
if not readable(controlled) then
return nil
end
return false
end
function Units.Title(unit)
if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then
return nil
end
local data = C_TooltipInfo.GetUnit(unit)
local line = data and data.lines and data.lines[2]
local text = line and line.leftText
if not ns.IsText(text) then
return nil
end
text = text:gsub("^<", ""):gsub(">$", "")
if text == "" or text:find("%d") or text:find("%?%?") then
return nil
end
return text
end
function Units.NpcID(guid)
if not ns.IsText(guid) then
return nil
end
return tonumber(guid:match("^Creature%-[^%-]*%-[^%-]*%-[^%-]*%-[^%-]*%-(%d+)%-"))
or tonumber(guid:match("^Vehicle%-[^%-]*%-[^%-]*%-[^%-]*%-[^%-]*%-(%d+)%-"))
end
