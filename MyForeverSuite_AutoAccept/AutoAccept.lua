local _, ns = ...
local format, gsub, lower, pcall, type = string.format, string.gsub, string.lower, pcall, type
local AcceptGroup, AcceptResurrect = AcceptGroup, AcceptResurrect
local InCombatLockdown, UnitAffectingCombat = InCombatLockdown, UnitAffectingCombat
local L = ns.L
local Units = ns.Units
local GroupInvites = ns.GroupInvites
local module = ns.NewModule("AutoAccept", L.AUTOACCEPT_DESC, {
enabled = false,
summons = true,
resurrections = true,
skipCombatRes = true,
friendInvites = true,
guildInvites = true,
whisperInvites = false,
whisperAnyone = false,
chat = true,
})
module.title = L.AUTOACCEPT_TITLE
module.category = "automation"
module.added = "1.12.0"
local INVITES = L.AUTOACCEPT_SECTION_INVITES
module.options = {
{ key = "summons", name = L.AUTOACCEPT_SUMMONS, description = L.AUTOACCEPT_SUMMONS_DESC },
{ key = "resurrections", name = L.AUTOACCEPT_RESURRECTIONS, description = L.AUTOACCEPT_RESURRECTIONS_DESC },
{ key = "skipCombatRes", name = L.AUTOACCEPT_SKIP_COMBAT_RES, description = L.AUTOACCEPT_SKIP_COMBAT_RES_DESC,
requires = "resurrections" },
{ key = "friendInvites", name = L.AUTOACCEPT_FRIEND_INVITES, description = L.AUTOACCEPT_FRIEND_INVITES_DESC,
section = INVITES },
{ key = "guildInvites", name = L.AUTOACCEPT_GUILD_INVITES, description = L.AUTOACCEPT_GUILD_INVITES_DESC,
section = INVITES },
{ key = "whisperInvites", name = L.AUTOACCEPT_WHISPER_INVITES, description = L.AUTOACCEPT_WHISPER_INVITES_DESC,
section = INVITES },
{ key = "whisperAnyone", name = L.AUTOACCEPT_WHISPER_ANYONE, description = L.AUTOACCEPT_WHISPER_ANYONE_DESC,
section = INVITES, requires = "whisperInvites" },
ns.ChatOption(L.AUTOACCEPT_CHAT_DESC),
}
local function who(name)
if ns.IsText(name, true) then
return name
end
return L.AUTOACCEPT_SOMEONE
end
-- Summons -------------------------------------------------------------------
local summonWaiting = false
local function summonPending()
local info = C_SummonInfo
if not (info and info.GetSummonConfirmTimeLeft) then
return false
end
local ok, left = pcall(info.GetSummonConfirmTimeLeft)
return ok and ns.IsNumber(left) and left > 0
end
local function acceptSummon()
local info = C_SummonInfo
if not (info and info.ConfirmSummon) or not summonPending() then
return
end
if InCombatLockdown() then
summonWaiting = true
return
end
summonWaiting = false
local name = info.GetSummonConfirmSummoner and info.GetSummonConfirmSummoner()
local area = info.GetSummonConfirmAreaName and info.GetSummonConfirmAreaName()
info.ConfirmSummon()
ns.ClosePopup("CONFIRM_SUMMON")
ns.ClosePopup("CONFIRM_SUMMON_SCENARIO")
ns.ClosePopup("CONFIRM_SUMMON_STARTING_AREA")
if ns.IsText(area, true) then
module:Print(format(L.AUTOACCEPT_SUMMONED_TO, who(name), area))
else
module:Print(format(L.AUTOACCEPT_SUMMONED, who(name)))
end
end
local function onRegenEnabled()
if summonWaiting then
acceptSummon()
end
end
-- Resurrections -------------------------------------------------------------
local function onResurrect(_, name)
if not AcceptResurrect then
return
end
if module.db.skipCombatRes and ns.IsText(name) then
local ok, fighting = pcall(UnitAffectingCombat, name)
if ok and ns.IsTrueOrSecret(fighting) then
return
end
end
AcceptResurrect()
ns.ClosePopup("RESURRECT")
ns.ClosePopup("RESURRECT_NO_SICKNESS")
ns.ClosePopup("RESURRECT_NO_TIMER")
module:Print(format(L.AUTOACCEPT_RESURRECTED, who(name)))
end
-- Party invites -------------------------------------------------------------
local function onInvite(invite)
local db = module.db
local trusted = (db.friendInvites and GroupInvites.FromFriend(invite))
or (db.guildInvites and GroupInvites.FromGuildmate(invite))
if not trusted or GroupInvites.WouldLeaveQueue() then
return false
end
AcceptGroup()
GroupInvites.Close()
module:Print(format(L.AUTOACCEPT_JOINED, who(invite.name)))
return true
end
local function syncInvites()
if module.db.friendInvites or module.db.guildInvites then
GroupInvites.Add(module, GroupInvites.ACCEPT, onInvite)
else
GroupInvites.Remove(module)
end
end
-- Whispered invite requests -------------------------------------------------
local KEYWORDS = {}
for word in (L.AUTOACCEPT_KEYWORDS .. ","):gmatch("%s*([^,]-)%s*,") do
if word ~= "" then
KEYWORDS[lower(word)] = true
end
end
module.KEYWORDS = KEYWORDS
local function asksForInvite(text)
if not ns.IsText(text) then
return false
end
local word = lower(gsub(gsub(text, "^%s+", ""), "[%s%p]+$", ""))
return KEYWORDS[word] == true
end
module.asksForInvite = asksForInvite
local function canInviteNow()
if not GroupInvites.CanInvite() then
return false
end
return not GroupInvites.Group().full
end
local function onWhisper(_, text, sender, _, _, _, _, _, _, _, _, _, guid)
if not asksForInvite(text) or not ns.IsText(sender) then
return
end
if not module.db.whisperAnyone and not (Units.IsFriendGUID(guid) or Units.IsGuildmateGUID(guid)
or Units.IsFriendName(sender) or Units.IsGuildmateName(sender)) then
return
end
if not canInviteNow() then
return
end
GroupInvites.Invite(sender)
module:Print(format(L.AUTOACCEPT_INVITED, sender))
end
local function onBattleNetWhisper(_, text, _, _, _, _, _, _, _, _, _, _, _, accountID)
if not asksForInvite(text) or not ns.IsNumber(accountID) then
return
end
local bnet = C_BattleNet
local account = bnet and bnet.GetAccountInfoByID and bnet.GetAccountInfoByID(accountID)
local game = type(account) == "table" and account.gameAccountInfo
if not (game and game.isOnline and game.gameAccountID and game.clientProgram == BNET_CLIENT_WOW) then
return
end
if not canInviteNow() then
return
end
GroupInvites.InviteGameAccount(game.gameAccountID, game.characterName)
module:Print(format(L.AUTOACCEPT_INVITED, who(game.characterName)))
end
module:OnWhile("summons", { CONFIRM_SUMMON = acceptSummon, PLAYER_REGEN_ENABLED = onRegenEnabled })
module:OnWhile("resurrections", { RESURRECT_REQUEST = onResurrect })
module:OnWhile("whisperInvites", { CHAT_MSG_WHISPER = onWhisper, CHAT_MSG_BN_WHISPER = onBattleNetWhisper })
function module:OnEnable()
syncInvites()
if self.db.guildInvites or self.db.whisperInvites then
Units.RequestGuildRoster()
end
end
function module:OnDisable()
GroupInvites.Remove(self)
summonWaiting = false
end
function module:OnOptionChanged(key)
if key == "friendInvites" or key == "guildInvites" then
syncInvites()
end
if (key == "guildInvites" or key == "whisperInvites") and self.db[key] then
Units.RequestGuildRoster()
end
end
