local _, ns = ...
local ipairs, sort, format = ipairs, table.sort, string.format
local UnitRace, UnitClass, GetQuestDifficultyColor = UnitRace, UnitClass, GetQuestDifficultyColor
local C_QuestLog = C_QuestLog
local GRAY_FONT_COLOR = GRAY_FONT_COLOR
local L = ns.L
local ItemTooltip, QuestieDB, Quests, Colors, Text = ns.ItemTooltip, ns.QuestieDB, ns.Quests, ns.Colors, ns.Text
local module = ns.modules.ItemTooltips:NewPart({
key = "itemQuests", name = L.ITEMTOOLTIPS_ITEMQUESTS, description = L.ITEMQUESTS_DESC,
section = L.ITEMQUESTS_TITLE, added = "1.10.0",
available = QuestieDB.IsAvailable, needs = format(L.SETTINGS_NEEDS_ADDON, "QuestieDB"),
}, {
itemQuests = true,
questLines = 3,
questsInLog = true,
questsOpen = false,
questsDone = true,
})
module:AddOptions({
{
key = "questLines", name = L.ITEMQUESTS_LINES, description = L.ITEMQUESTS_LINES_DESC,
min = 1, max = 10, step = 1, format = "%d",
},
{ key = "questsInLog", name = L.ITEMQUESTS_SHOW_IN_LOG, description = L.ITEMQUESTS_SHOW_IN_LOG_DESC },
{ key = "questsOpen", name = L.ITEMQUESTS_SHOW_OPEN, description = L.ITEMQUESTS_SHOW_OPEN_DESC },
{ key = "questsDone", name = L.ITEMQUESTS_SHOW_DONE, description = L.ITEMQUESTS_SHOW_DONE_DESC },
})
local COMMON = 5
local STEP = 250
local IN_LOG, OPEN, DONE = 1, 2, 3
local timer = ns.Frames.Timer(module)
local function index()
if not QuestieDB.IndexItemQuests(STEP) then
timer:Start(0, index)
end
end
local quests = {}
local function questInfo(questID)
local info = quests[questID]
if info == nil then
local quest = QuestieDB.Quest(questID)
info = quest and {
name = quest.name, level = quest.level, races = quest.races, classes = quest.classes,
repeatable = quest.repeatable,
} or false
quests[questID] = info
end
return info or nil
end
local function stateOf(questID, info)
local log = C_QuestLog
if log.GetLogIndexForQuestID and log.GetLogIndexForQuestID(questID) then
return IN_LOG
end
if not info.repeatable and log.IsQuestFlaggedCompleted and log.IsQuestFlaggedCompleted(questID) then
return DONE
end
return OPEN
end
local function playerQuests(itemID)
local list = QuestieDB.ItemQuests(itemID)
if not list or #list == 0 then
return nil
end
local _, _, race = UnitRace("player")
local _, _, class = UnitClass("player")
local out = {}
for _, entry in ipairs(list) do
-- Quests not in the game (Questie's hidden list) never show.
local info = not QuestieDB.Hidden(entry.id) and questInfo(entry.id)
if info and (not race or QuestieDB.HasRace(info.races, race))
and (not class or QuestieDB.HasClass(info.classes, class)) then
out[#out + 1] = { id = entry.id, info = info, state = stateOf(entry.id, info), level = info.level or 0 }
end
end
sort(out, function(a, b)
if a.state ~= b.state then
return a.state < b.state
elseif a.level ~= b.level then
return a.level < b.level
end
return a.id < b.id
end)
return out
end
local function questText(entry)
local questID, info = entry.id, entry.info
local name = Quests.Title(questID, info.name)
if not name then
return nil
end
local level = Quests.DifficultyLevel(questID, info.level)
local text = level and format(L.ITEMQUESTS_LEVEL_NAME, Quests.LevelTag(questID, level), name) or name
if entry.state == DONE then
return GRAY_FONT_COLOR:WrapTextInColorCode(format(L.ITEMQUESTS_STATE, text, L.ITEMQUESTS_DONE))
end
local color = level and GetQuestDifficultyColor and GetQuestDifficultyColor(level)
if color then
text = Colors.Text(color, text)
end
if entry.state == IN_LOG then
text = format(L.ITEMQUESTS_STATE, text, GRAY_FONT_COLOR:WrapTextInColorCode(L.ITEMQUESTS_IN_LOG))
end
return text
end
local function addQuests(tooltip, data)
local itemID = module.enabled and ItemTooltip.ItemID(data)
local list = itemID and playerQuests(itemID)
if not list then
return
end
local db = module.db
local align = db.align
local lines = db.questLines
local wanted = { [IN_LOG] = db.questsInLog, [OPEN] = db.questsOpen, [DONE] = db.questsDone }
local common = #list > COMMON
local shown, more = 0, 0
for _, entry in ipairs(list) do
-- An item many quests want: only quests in your log get lines, the rest count into "+N more".
if wanted[entry.state] then
if common and entry.state ~= IN_LOG then
more = more + 1
else
local text = questText(entry)
if text and shown < lines then
shown = shown + 1
ItemTooltip.AddInfo(tooltip, L.ITEMQUESTS_LINE, text, align, "white")
elseif text then
more = more + 1
end
end
end
end
if more > 0 then
ItemTooltip.AddInfo(tooltip, L.ITEMQUESTS_LINE, format(Text.Plural(L.ITEMQUESTS_MORE, more), more), align, "gray")
end
end
ns.modules.ItemTooltips.internal.itemQuests = { playerQuests = playerQuests, addQuests = addQuests }
function module:OnEnable()
QuestieDB.OnReady(index)
ItemTooltip.OnInfo(addQuests, module)
end
function module:OnDisable()
QuestieDB.Cancel(index)
end
