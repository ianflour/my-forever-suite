local _, ns = ...
local pairs, ipairs, next, type, tonumber, time, floor = pairs, ipairs, next, type, tonumber, time, math.floor
local select = select
local format, lower, match, gsub, sort = string.format, string.lower, string.match, string.gsub, table.sort
local sub, strfind, concat = string.sub, string.find, table.concat
local UnitIsPlayer, UnitGUID, UnitName, UnitClass, UnitRace, UnitLevel = UnitIsPlayer, UnitGUID, UnitName,
UnitClass, UnitRace, UnitLevel
local GetRealmName = GetRealmName
local GetGuildInfo, UnitIsVisible, GetPlayerInfoByGUID = GetGuildInfo, UnitIsVisible, GetPlayerInfoByGUID
local IsInRaid, GetNumGroupMembers, IsInGuild = IsInRaid, GetNumGroupMembers, IsInGuild
local GetNumGuildMembers, GetGuildRosterInfo, C_FriendList = GetNumGuildMembers, GetGuildRosterInfo, C_FriendList
local BNGetNumFriends, C_BattleNet = BNGetNumFriends, C_BattleNet
local Players = {}
ns.Players = Players
local EPOCH = 1700000000
local MAX_AGE = 60 * 24 * 60 * 60
local KIND_AGE = 30 * 24 * 60 * 60
local LIMITS = { friend = 1000, guild = 2000, group = 1000, other = 10000 }
local SLACK = { friend = 100, guild = 200, group = 100, other = 1000 }
local RANK = { other = 1, group = 2, guild = 3, friend = 4 }
local LETTER = { friend = "f", guild = "g", group = "p" }
local KIND_OF = { f = "friend", g = "guild", p = "group" }
local BUCKETS = { "friend", "guild", "group", "other", "legacy" }
local REFRESH = 60 * 60
local ROSTER_EVERY = 60
Players.MAX_AGE = MAX_AGE
Players.KIND_AGE = KIND_AGE
Players.LIMITS = LIMITS
Players.SLACK = SLACK
local classTokens
function Players.ClassToken(name)
if not ns.IsText(name, true) then
return nil
end
if not classTokens then
classTokens = {}
for _, names in pairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
for token, localized in pairs(names) do
classTokens[localized] = token
end
end
end
return classTokens[name]
end
function Players.ClassName(token)
local names = LOCALIZED_CLASS_NAMES_MALE
return token and type(names) == "table" and names[token] or nil
end
function Players.Pack(entry)
local letter = LETTER[entry.kind]
return format("%s;%s;%s;%s,%s,%d,%s,%s", entry.guid and (gsub(entry.guid, "^Player%-", "")) or "",
entry.surname or "", letter and letter .. floor(((entry.since or entry.seen) - EPOCH) / 60) or "",
entry.class or "", entry.level and floor(entry.level) or "",
floor((entry.seen - EPOCH) / 60), entry.race or "", entry.guild or "")
end
function Players.Unpack(saved)
if type(saved) ~= "string" then
return nil
end
local kind, since
local guid, surname, vouched, rest = match(saved, "^([^;,]*);([^;,]*);([^;,]*);(.*)$")
if guid then
local letter, minutes = match(vouched, "^(%a)(%-?%d+)$")
kind = letter and KIND_OF[letter]
if kind then
since = EPOCH + tonumber(minutes) * 60
else
kind = "other"
end
else
guid, surname, rest = match(saved, "^([^;,]*);([^;,]*);(.*)$")
if not guid then
guid, surname, rest = "", "", saved
end
end
local class, level, minutes, race, guild = match(rest, "^([^,]*),(%d*),(%-?%d+),([^,]*),(.*)$")
if not class then
return nil
end
return {
class = class ~= "" and class or nil,
level = tonumber(level),
race = race ~= "" and race or nil,
guild = guild ~= "" and guild or nil,
seen = EPOCH + tonumber(minutes) * 60,
guid = guid ~= "" and "Player-" .. guid or nil,
surname = surname ~= "" and surname or nil,
kind = kind,
since = since,
}
end
local counts
local function emptyCounts()
return { friend = 0, guild = 0, group = 0, other = 0, legacy = 0 }
end
local function bucketOf(entry)
return entry.kind or "legacy"
end
-- What pruning and counting need from a saved entry (its bucket, when it was last seen and since
-- when it's vouched for), read in place: Unpack makes a table and nine strings per entry, and these
-- run over every saved player at login. Nil for what Unpack can't read either.
local function peek(saved)
if type(saved) ~= "string" then
return nil
end
local kind, since
local v1, v2, rest = match(saved, "^[^;,]*;[^;,]*;()[^;,]*();()")
if v1 then
kind = strfind(saved, "^%a%-?%d+;", v1) and KIND_OF[sub(saved, v1, v1)]
if kind then
since = EPOCH + tonumber(sub(saved, v1 + 1, v2 - 1)) * 60
else
kind = "other"
end
else
rest = match(saved, "^[^;,]*;[^;,]*;()") or 1
end
local m1, m2 = match(saved, "^[^,]*,%d*,()%-?%d+(),[^,]*,", rest)
if not m1 then
return nil
end
return kind or "legacy", EPOCH + tonumber(sub(saved, m1, m2 - 1)) * 60, since
end
Players.Peek = peek
local function countAll(all)
local n = emptyCounts()
for _, realm in pairs(all) do
if type(realm) == "table" then
for _, value in pairs(realm) do
local bucket = peek(value)
if bucket then
n[bucket] = n[bucket] + 1
end
end
end
end
return n
end
local function newerFirst(a, b)
return a[3] > b[3]
end
function Players.Prune(all, limits)
counts = nil
if next(all) == nil then
return
end
local now = time()
local oldest, unvouched = now - MAX_AGE, now - KIND_AGE
-- First pass: drop the stale, demote the no longer vouched for, count. The lists to sort are only
-- made (a second pass) when a bucket is over its limit.
local n = emptyCounts()
for realmID, realm in pairs(all) do
if type(realm) ~= "table" then
all[realmID] = nil
else
for key, value in pairs(realm) do
local bucket, seen, since = peek(value)
if not bucket or seen < oldest then
realm[key] = nil
else
if LETTER[bucket] and since < unvouched then
local entry = Players.Unpack(value)
entry.kind, entry.since, bucket = "other", nil, "other"
realm[key] = Players.Pack(entry)
end
n[bucket] = n[bucket] + 1
end
end
end
end
local over = false
for _, bucket in ipairs(BUCKETS) do
local limit = limits and limits[bucket] or LIMITS[bucket]
over = over or (limit and n[bucket] > limit) or false
end
if not over then
counts = n
for realmID, realm in pairs(all) do
if next(realm) == nil then
all[realmID] = nil
end
end
return
end
local buckets = { friend = {}, guild = {}, group = {}, other = {}, legacy = {} }
for _, realm in pairs(all) do
for key, value in pairs(realm) do
local bucket, seen, since = peek(value)
local list = buckets[bucket]
list[#list + 1] = { realm, key, since or seen, seen }
end
end
counts = emptyCounts()
for _, bucket in ipairs(BUCKETS) do
local list = buckets[bucket]
local limit = limits and limits[bucket] or LIMITS[bucket]
if limit and #list > limit then
sort(list, newerFirst)
for i = #list, limit + 1, -1 do
local realm, key, seen = list[i][1], list[i][2], list[i][4]
if LETTER[bucket] then
local entry = Players.Unpack(realm[key])
if entry then
entry.kind, entry.since = "other", nil
realm[key] = Players.Pack(entry)
local other = buckets.other
other[#other + 1] = { realm, key, seen, seen }
end
else
realm[key] = nil
end
list[i] = nil
end
end
counts[bucket] = #list
end
for realmID, realm in pairs(all) do
if next(realm) == nil then
all[realmID] = nil
end
end
end
local function firstName(name)
if not ns.IsText(name, true) then
return nil
end
return lower(match(name, "^[^%-%s]+") or name)
end
local function surnameOf(name)
if not ns.IsText(name, true) then
return nil
end
local surname = match(name, "^[^%-%s]+[%-%s]+(.-)%s*$")
return surname and surname ~= "" and lower(surname) or nil
end
local function sameCharacter(entry, guid, surname)
if entry.guid and guid then
return entry.guid == guid
end
if entry.surname and surname then
return entry.surname == surname
end
return true
end
local function otherKey(key, guid, surname)
local id = surname or guid and (gsub(guid, "^Player%-", ""))
return id and key .. " " .. id or nil
end
local function find(byName, key, guid, surname)
local saved = byName[key]
local entry = Players.Unpack(saved)
if entry and sameCharacter(entry, guid, surname) then
return key, entry
end
if not (guid or surname) then
return nil
end
local other = otherKey(key, nil, surname)
entry = other and Players.Unpack(byName[other])
if entry and sameCharacter(entry, guid, surname) then
return other, entry
end
other = otherKey(key, guid)
entry = other and Players.Unpack(byName[other])
if entry and sameCharacter(entry, guid, surname) then
return other, entry
end
if saved == nil then
return nil
end
local prefix = key .. " "
for name, value in pairs(byName) do
if type(name) == "string" and sub(name, 1, #prefix) == prefix then
entry = Players.Unpack(value)
if entry and ((guid and entry.guid == guid) or (not (guid and entry.guid) and surname
and entry.surname == surname)) then
return name, entry
end
end
end
return nil
end
local function readText(value)
if ns.IsText(value, true) then
return value
end
end
local function isPlayerGUID(guid)
return ns.IsText(guid, true) and match(guid, "^Player%-") ~= nil
end
local function realmKey(realm)
return realm and (gsub(realm, "[%s%-]", "")) or nil
end
local ownRealm
local function homeRealm()
if not ownRealm then
ownRealm = realmKey(readText(GetRealmName and GetRealmName()))
end
return ownRealm or "?"
end
local function where(guid, name)
local realm
if not isPlayerGUID(guid) then
guid = nil
elseif GetPlayerInfoByGUID then
local _, _, _, _, _, guidName, guidRealm = GetPlayerInfoByGUID(guid)
name = name or readText(guidName)
realm = realmKey(readText(guidRealm))
end
local key = firstName(name)
if not key then
return nil
end
return realm or homeRealm(), key, guid, surnameOf(name)
end
function Players.Get(guid, name)
local all = ns.playersDB
local realm, key, playerGUID, surname = where(guid, name)
if not (all and realm) then
return nil
end
local byName = all[realm]
if type(byName) ~= "table" then
return nil
end
local _, entry = find(byName, key, playerGUID, surname)
return entry
end
local function readLevel(value)
if ns.IsNumber(value) and value > 0 then
return value
end
end
function Players.Level(guid, name)
if isPlayerGUID(guid) and GetPlayerInfoByGUID then
local level = readLevel((select(8, GetPlayerInfoByGUID(guid))))
if level then
return level
end
end
local seen = Players.Get(guid, name)
return seen and seen.level
end
local function kindNow(entry, now)
local kind = entry and entry.kind
if LETTER[kind] and entry.since and now - entry.since < KIND_AGE then
return kind
end
return "other"
end
local function store(all, byName, key, entry)
counts = counts or countAll(all)
local was = peek(byName[key])
local bucket = bucketOf(entry)
if was ~= bucket then
if was then
counts[was] = counts[was] - 1
end
counts[bucket] = counts[bucket] + 1
end
byName[key] = Players.Pack(entry)
if counts[bucket] > (LIMITS[bucket] or counts[bucket]) + (SLACK[bucket] or 0) then
Players.Prune(all)
end
end
function Players.Learn(guid, name, info)
local realm, key, playerGUID, surname = where(guid, name)
if not realm then
return
end
local class, race, level = readText(info.class), readText(info.race), readLevel(info.level)
if isPlayerGUID(guid) and GetPlayerInfoByGUID and not (class and race and level) then
local known = { GetPlayerInfoByGUID(guid) }
class, race = class or readText(known[2]), race or readText(known[3])
level = level or readLevel(known[8])
end
local all = ns.playersDB
if not all then
return
end
local byName = all[realm]
if type(byName) ~= "table" then
byName = {}
all[realm] = byName
end
local found, old = find(byName, key, playerGUID, surname)
if found then
key = found
elseif byName[key] ~= nil then
key = otherKey(key, playerGUID, surname) or key
end
local guild, guildTold = info.guild, true
if guild == false then
guild = nil
elseif not readText(guild) then
guild, guildTold = old and old.guild, false
end
local now = time()
local source = RANK[info.kind] and info.kind or "other"
local kind, since = kindNow(old, now), old and old.since
if kind == "guild" and source ~= "guild" and guildTold and guild ~= old.guild then
kind = "other"
end
if RANK[source] >= RANK[kind] then
kind, since = source, now
end
local entry = {
class = class or old and old.class,
level = level or old and old.level,
race = race or old and old.race,
guild = guild,
seen = now,
guid = playerGUID or old and old.guid,
surname = surname or old and old.surname,
kind = kind,
since = LETTER[kind] and since or nil,
}
if old and old.class == entry.class and old.level == entry.level and old.race == entry.race
and old.guild == entry.guild and old.guid == entry.guid and old.surname == entry.surname
and old.kind == entry.kind and now - old.seen < REFRESH then
return
end
store(all, byName, key, entry)
end
local function vouch(guid, name, kind)
local all = ns.playersDB
local realm, key, playerGUID, surname = where(guid, name)
local byName = all and realm and all[realm]
if type(byName) ~= "table" then
return
end
local found, entry = find(byName, key, playerGUID, surname)
if not (found and entry) then
return
end
local now = time()
local current = kindNow(entry, now)
if RANK[kind] < RANK[current] or current == kind and now - entry.since < REFRESH then
return
end
entry.kind, entry.since = kind, now
store(all, byName, found, entry)
end
function Players.LearnUnit(unit, kind)
if not (ns.IsTrue(UnitIsPlayer(unit))) then
return
end
local name, surname = UnitName(unit)
if not ns.IsText(name, true) then
return
end
if ns.IsText(surname, true) then
name = name .. " " .. surname
end
local _, class = UnitClass(unit)
local race = UnitRace and UnitRace(unit)
local guild = GetGuildInfo and GetGuildInfo(unit)
if not readText(guild) then
local near = ns.IsReadable(guild) and UnitIsVisible and ns.IsTrue(UnitIsVisible(unit))
if near then
guild = false
else
guild = nil
end
end
Players.Learn(UnitGUID(unit), name, { class = class, race = race, level = UnitLevel(unit), guild = guild,
kind = kind })
end
local function learnGroup()
local raid = IsInRaid and IsInRaid()
local prefix, total = raid and "raid" or "party", raid and GetNumGroupMembers() or 4
for i = 1, total do
Players.LearnUnit(prefix .. i, "group")
end
end
local function learnGuild()
if not (IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo) then
return
end
local guild = readText(GetGuildInfo("player"))
for i = 1, (GetNumGuildMembers()) do
local name, _, _, level, _, _, _, _, _, _, token, _, _, _, _, _, guid = GetGuildRosterInfo(i)
Players.Learn(guid, name, { class = token, level = level, guild = guild, kind = "guild" })
end
end
local function learnBattleNet()
if not (BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo) then
return
end
for i = 1, (BNGetNumFriends()) or 0 do
local info = C_BattleNet.GetFriendAccountInfo(i)
local game = info and info.gameAccountInfo
if game and ns.IsTrue(game.isOnline) and ns.IsNumber(game.wowProjectID)
and game.wowProjectID == WOW_PROJECT_ID and isPlayerGUID(game.playerGuid) then
Players.Learn(game.playerGuid, readText(game.characterName), { class = Players.ClassToken(game.className),
level = game.characterLevel, race = game.raceName, kind = "friend" })
end
end
end
local function learnFriends()
if C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetFriendInfoByIndex then
for i = 1, C_FriendList.GetNumFriends() or 0 do
local info = C_FriendList.GetFriendInfoByIndex(i)
if info and info.connected then
Players.Learn(info.guid, info.name, { class = Players.ClassToken(info.className),
level = info.level, kind = "friend" })
elseif info then
vouch(isPlayerGUID(info.guid) and info.guid or nil, readText(info.name), "friend")
end
end
end
learnBattleNet()
end
local function learnWho()
if not (C_FriendList and C_FriendList.GetNumWhoResults and C_FriendList.GetWhoInfo) then
return
end
for i = 1, (C_FriendList.GetNumWhoResults()) or 0 do
local info = C_FriendList.GetWhoInfo(i)
if info then
local guild = info.fullGuildName
if ns.IsText(guild) and guild == "" then
guild = false
end
Players.Learn(info.guid, info.fullName, { class = info.filename, level = info.level,
race = info.raceStr, guild = guild })
end
end
end
local function whoPattern(fmt)
local out, order, i, auto = {}, {}, 1, 0
while i <= #fmt do
local s, e, index, kind = strfind(fmt, "^|3%-%d+%(%%(%d*)%$?([sd])%)", i)
local declined = s ~= nil
if not s then
s, e, index, kind = strfind(fmt, "^%%(%d*)%$?([sd])", i)
end
if s then
auto = auto + 1
local n = tonumber(index) or auto
order[#order + 1] = declined and -n or n
out[#out + 1] = kind == "d" and "(%d+)" or "(.-)"
i = e + 1
else
local char = sub(fmt, i, i)
out[#out + 1] = strfind(char, "^[%^%$%(%)%%%.%[%]%*%+%-%?]") and "%" .. char or char
i = i + 1
end
end
return "^" .. concat(out) .. "$", order
end
local whoFormats
local function raceAndClass(race, class)
local both = race .. " " .. class
for _, names in pairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
for token, name in pairs(names) do
if #both > #name + 1 and sub(both, -#name - 1) == " " .. name then
return sub(both, 1, -#name - 2), token
end
end
end
end
function Players.ParseWho(text)
if not (ns.IsText(text, true) and strfind(text, "|Hplayer:", 1, true)) then
return nil
end
if not whoFormats then
whoFormats = {}
for _, each in ipairs({ { WHO_LIST_GUILD_FORMAT, true }, { WHO_LIST_FORMAT, false } }) do
if type(each[1]) == "string" then
local pattern, order = whoPattern(each[1])
whoFormats[#whoFormats + 1] = { pattern, order, each[2] }
end
end
end
for _, each in ipairs(whoFormats) do
local found = { match(text, each[1]) }
if found[1] then
local values = {}
for i, n in ipairs(each[2]) do
if n > 0 then
values[n] = found[i]
end
end
local name, level = values[1], tonumber(values[3])
if not (name and name ~= "" and level) then
return nil
end
local race, class
if values[4] and values[5] then
race, class = raceAndClass(values[4], values[5])
end
local guild = false
if each[3] then
guild = values[6]
if not (guild and guild ~= "") then
guild = nil
end
end
return name, level, race, class, guild
end
end
end
local function learnWhoLine(_, text)
local name, level, race, class, guild = Players.ParseWho(text)
if name then
Players.Learn(nil, name, { level = level, race = race, class = class, guild = guild })
end
end
local rosterAsked
local function askRoster()
local now = time()
if not (IsInGuild and IsInGuild()) or rosterAsked and now - rosterAsked < ROSTER_EVERY then
return
end
rosterAsked = now
ns.Units.RequestGuildRoster()
end
local GUILD_CHAT = { CHAT_MSG_GUILD = true, CHAT_MSG_OFFICER = true }
local function learnChat(event, _, sender, _, _, _, _, _, _, _, _, _, guid)
if isPlayerGUID(guid) then
Players.Learn(guid, ns.IsText(sender, true) and sender or nil, {})
end
if GUILD_CHAT[event] then
askRoster()
end
end
local CHAT_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_WHISPER",
"CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
"CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
"CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_CHANNEL" }
local function onUnit(_, unit)
if ns.IsText(unit, true) then
Players.LearnUnit(unit)
end
end
local users = {}
local listening = false
local function soon(fn, delay)
local queue
return function()
if not queue then
queue = ns.Frames.Coalesce(function()
if listening then
fn()
end
end, delay)
end
queue()
end
end
local friendsSoon = soon(learnFriends, 1)
local EVENTS = {
GROUP_ROSTER_UPDATE = soon(learnGroup, 0.5),
GUILD_ROSTER_UPDATE = soon(learnGuild, 2),
FRIENDLIST_UPDATE = friendsSoon,
BN_FRIEND_INFO_CHANGED = friendsSoon,
BN_FRIEND_LIST_SIZE_CHANGED = friendsSoon,
WHO_LIST_UPDATE = learnWho,
CHAT_MSG_SYSTEM = learnWhoLine,
PLAYER_TARGET_CHANGED = function() Players.LearnUnit("target") end,
PLAYER_FOCUS_CHANGED = function() Players.LearnUnit("focus") end,
UPDATE_MOUSEOVER_UNIT = function() Players.LearnUnit("mouseover") end,
NAME_PLATE_UNIT_ADDED = onUnit,
UNIT_LEVEL = onUnit,
PLAYER_GUILD_UPDATE = function()
Players.LearnUnit("player")
askRoster()
end,
}
for _, event in pairs(CHAT_EVENTS) do
EVENTS[event] = learnChat
end
local function start()
listening = true
for event, fn in pairs(EVENTS) do
if ns.HasEvent(event) then
ns.On(event, fn)
end
end
Players.LearnUnit("player")
learnGroup()
learnFriends()
learnGuild()
askRoster()
end
local function stop()
listening = false
for event, fn in pairs(EVENTS) do
ns.Off(event, fn)
end
end
function Players.Use(owner)
users[owner] = true
if not listening then
start()
end
end
function Players.Release(owner)
users[owner] = nil
if listening and next(users) == nil then
stop()
end
end
