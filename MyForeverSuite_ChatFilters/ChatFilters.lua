local _, ns = ...
local ipairs, pairs, setmetatable, UnitName = ipairs, pairs, setmetatable, UnitName
local L = ns.L
local Chat = ns.Chat
local module = ns.NewModule("ChatFilters", L.CHATFILTERS_DESC, {
enabled = false,
learned = true,
duels = true,
channels = true,
drunk = true,
online = false,
away = false,
addon = false,
})
module.title = L.CHATFILTERS_TITLE
module.category = "chat"
module.added = "1.10.0"
local SYSTEM = {
{ key = "learned", names = { "ERR_LEARN_SPELL_S", "ERR_LEARN_ABILITY_S", "ERR_LEARN_PASSIVE_S",
"ERR_SPELL_UNLEARNED_S", "ERR_PET_LEARN_SPELL_S", "ERR_PET_LEARN_ABILITY_S",
"ERR_PET_SPELL_UNLEARNED_S" } },
{ key = "duels", names = { "DUEL_WINNER_KNOCKOUT", "DUEL_WINNER_RETREAT" }, others = true },
{ key = "drunk", names = { "DRUNK_MESSAGE_OTHER1", "DRUNK_MESSAGE_OTHER2", "DRUNK_MESSAGE_OTHER3",
"DRUNK_MESSAGE_OTHER4", "DRUNK_MESSAGE_ITEM_OTHER1", "DRUNK_MESSAGE_ITEM_OTHER2",
"DRUNK_MESSAGE_ITEM_OTHER3", "DRUNK_MESSAGE_ITEM_OTHER4" } },
{ key = "online", names = { "ERR_FRIEND_ONLINE_SS", "ERR_FRIEND_OFFLINE_S" } },
{ key = "away", names = { "MARKED_AFK", "CLEARED_AFK", "MARKED_DND", "CLEARED_DND" } },
}
local NOTICES = {
YOU_JOINED = "CHAT_YOU_JOINED_NOTICE",
YOU_LEFT = "CHAT_YOU_LEFT_NOTICE",
YOU_CHANGED = "CHAT_YOU_CHANGED_NOTICE",
SUSPENDED = "CHAT_SUSPENDED_NOTICE",
}
module.options = {}
for _, key in ipairs({ "learned", "duels", "channels", "drunk", "online", "away" }) do
local upper = key:upper()
module.options[#module.options + 1] = {
key = key,
name = L["CHATFILTERS_" .. upper],
description = L["CHATFILTERS_" .. upper .. "_DESC"],
}
end
module.options[#module.options + 1] = {
key = "addon",
name = L.CHATFILTERS_ADDON,
description = L.CHATFILTERS_ADDON_DESC,
section = L.CHATFILTERS_SECTION_ADDON,
}
local patterns = {}
local noticePatterns = {}
local playerName
local function namesPlayer(found)
if not ns.IsText(playerName, true) then
return false
end
for _, capture in ipairs(found) do
if ns.Text.Plain(capture) == playerName then
return true
end
end
return false
end
local function systemFilter(_, _, text)
for _, kind in ipairs(SYSTEM) do
if module.db[kind.key] then
local found = Chat.MatchLine(text, patterns[kind.key])
if found and not (kind.others and namesPlayer(found)) then
return true
end
end
end
return false
end
local pending = setmetatable({}, { __mode = "k" })
local function noticeFilter(frame, _, notice)
if module.db.channels and ns.IsText(notice) and NOTICES[notice] then
pending[frame] = true
end
return false
end
local function onLine(frame, text)
if not pending[frame] then
return
end
pending[frame] = nil
if frame.RemoveMessagesByPredicate and Chat.MatchLine(text, noticePatterns) then
frame:RemoveMessagesByPredicate(function(line)
return ns.IsText(line) and line == text
end)
end
end
local filtered = false
local function setFilters(on)
if on == filtered then
return
end
filtered = on
if on then
Chat.AddFilter("CHAT_MSG_SYSTEM", systemFilter)
Chat.AddFilter("CHAT_MSG_CHANNEL_NOTICE", noticeFilter)
else
Chat.RemoveFilter("CHAT_MSG_SYSTEM", systemFilter)
Chat.RemoveFilter("CHAT_MSG_CHANNEL_NOTICE", noticeFilter)
end
end
function module:OnEnable()
playerName = UnitName("player")
for _, kind in ipairs(SYSTEM) do
patterns[kind.key] = Chat.LinePatterns(kind.names)
end
local names = {}
for _, name in pairs(NOTICES) do
names[#names + 1] = name
end
noticePatterns = Chat.LinePatterns(names)
setFilters(true)
Chat.OnMessage(self, onLine)
ns.QuietModules(self.db.addon)
end
function module:OnDisable()
setFilters(false)
for frame in pairs(pending) do
pending[frame] = nil
end
ns.QuietModules(false)
end
function module:OnOptionChanged(key)
if key == "addon" and self.enabled then
ns.QuietModules(self.db.addon)
end
end
