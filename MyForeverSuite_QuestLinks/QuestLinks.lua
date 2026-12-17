local _, ns = ...
local ipairs, pairs, next, setmetatable, max = ipairs, pairs, next, setmetatable, math.max
local tonumber, gsub, find, sub, format, match = tonumber, string.gsub, string.find, string.sub, string.format,
string.match
local C_QuestLog = C_QuestLog
local L = ns.L
local Chat = ns.Chat
local Quests = ns.Quests
local module = ns.NewModule("QuestLinks", L.QUESTLINKS_DESC, {
enabled = false,
levels = false,
})
module.title = L.QUESTLINKS_TITLE
module.category = "chat"
module.added = "1.5.0"
module.options = {
{ key = "levels", name = L.QUESTLINKS_LEVELS, description = L.QUESTLINKS_LEVELS_DESC, added = "1.10.0" },
}
local PLAIN = "()%[%[(%d+[^%]]*)%] ([^%]|]-) %((%d+)%)%]"
local LINK = "|cffffff00|Hquest:(%d+):%d+|h%[%[([^%]]*)%] ([^%]|]-)%]|h|r"
local QUEST_LINK = "()|Hquest:(%d+)([^|]*)|h%[([^|]-)%]|h"
local TAGGED = "(%[%d+%+?%] )(|Hquest:(%d+))"
local tagged = {}
local asked = {}
local waiting = {}
local questieLevels = {}
local function linkQuestie(text)
if not find(text, "[[", 1, true) then
return text
end
return (gsub(text, PLAIN, function(at, level, name, id)
if sub(text, at - 2, at - 1) == "|h" then
return nil
end
return format("|cffffff00|Hquest:%s:%d|h[[%s] %s]|h|r", id, tonumber(level:match("%d+")), level, name)
end))
end
local function questieLevel(questID)
local known = questieLevels[questID]
if known == nil and ns.QuestieDB.IsReady() then
local quest = ns.QuestieDB.Quest(questID)
known = quest and quest.level or false
questieLevels[questID] = known
end
return known or nil
end
local function tagFor(questID, linkLevel)
local fallback = linkLevel and linkLevel > 0 and linkLevel or questieLevel(questID)
local level = Quests.DifficultyLevel(questID, fallback)
if level then
return Quests.LevelTag(questID, level)
end
if not asked[questID] and C_QuestLog.RequestLoadQuestByID then
asked[questID] = true
waiting[questID] = true
C_QuestLog.RequestLoadQuestByID(questID)
end
end
local function tagLevels(text)
if not find(text, "|Hquest:", 1, true) then
return text
end
return (gsub(text, QUEST_LINK, function(at, id, data, name)
if find(name, "^%[%d") then
return nil
end
if find(sub(text, max(1, at - 10), at - 1), "%[%d+%+?%] $") then
return nil
end
local questID = tonumber(id)
local tag = tagFor(questID, tonumber(match(data, "^:(%d+)")))
if not tag then
return nil
end
tagged[id .. " " .. tag] = true
return tag .. " " .. format("|Hquest:%s%s|h[%s]|h", id, data, name)
end))
end
local function rewrite(text)
text = linkQuestie(text)
if module.db.levels then
text = tagLevels(text)
end
return text
end
local function restore(text)
return (gsub(text, LINK, "[[%2] %3 (%1)]"))
end
local function untag(text)
return (gsub(text, TAGGED, function(tag, link, id)
if tagged[id .. " " .. sub(tag, 1, -2)] then
return link
end
end))
end
local function linkable(message)
return (find(message, "[[", 1, true) ~= nil or find(message, "|Hquest:", 1, true) ~= nil)
and rewrite(message) ~= message
end
local pending = setmetatable({}, { __mode = "k" })
local function linkPending()
for frame in pairs(pending) do
pending[frame] = nil
Chat.Transform(frame, linkable, rewrite)
end
end
local linkSoon = ns.Frames.Coalesce(linkPending, nil, module)
local function linkAll()
for _, frame in ipairs(Chat.Frames()) do
pending[frame] = true
end
linkSoon()
end
local function onMessage(frame, text)
if rewrite(text) == text then
return
end
pending[frame] = true
linkSoon()
end
local function onQuestLoaded(_, questID)
if waiting[questID] then
waiting[questID] = nil
linkAll()
end
end
module:OnWhile("levels", { QUEST_DATA_LOAD_RESULT = onQuestLoaded })
local function untagAll()
if next(tagged) == nil then
return
end
for _, frame in ipairs(Chat.Frames()) do
Chat.Transform(frame, function(message)
return untag(message) ~= message
end, untag)
end
tagged = {}
end
function module:IsAvailable()
return ChatFrame1 ~= nil and ChatFrame1.TransformMessages ~= nil
end
function module:OnEnable()
Chat.OnMessage(self, onMessage)
if self.db.levels then
linkAll()
end
end
function module:OnOptionChanged(key)
if key == "levels" then
if self.db.levels then
linkAll()
else
untagAll()
end
end
end
function module:OnDisable()
for frame in pairs(pending) do
pending[frame] = nil
end
untagAll()
for _, frame in ipairs(Chat.Frames()) do
Chat.Transform(frame, function(message)
return restore(message) ~= message
end, restore)
end
end
