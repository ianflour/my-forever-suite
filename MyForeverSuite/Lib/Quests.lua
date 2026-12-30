local _, ns = ...
local select, type, gsub, rawget, pcall, _G = select, type, string.gsub, rawget, pcall, _G
local Quests = {}
-- Opens a quest in your log. First the quest log's detail popup, shown directly: QuestLogPopupDetailFrame_Show
-- and ToggleQuestLog go through ShowUIPanel, which, called from addon code, taints the panel manager (the world
-- map then opens tainted and its quest pins are blocked in combat). When the popup can't open or doesn't stay
-- open (on a flight, for one), the world map's quest log through C_Map.OpenWorldMap, the client's own way in.
-- Returns false when neither can (in combat).
local function openMap(questID)
if InCombatLockdown() or not (C_Map and C_Map.OpenWorldMap) then
return false
end
local log = C_QuestLog
if log.SetSelectedQuest then
log.SetSelectedQuest(questID)
end
local map = log.GetQuestUiMapID and log.GetQuestUiMapID(questID)
if not (type(map) == "number" and map > 0) then
map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
end
C_Map.OpenWorldMap(map)
return true
end
function Quests.OpenDetails(questID)
local log = C_QuestLog
if not (questID and log and log.GetLogIndexForQuestID and log.GetLogIndexForQuestID(questID)) then
return false
end
local frame = _G.QuestLogPopupDetailFrame
if not (frame and _G.QuestLogPopupDetailFrame_Update) or InCombatLockdown() and frame:IsProtected() then
return openMap(questID)
end
frame.questID = questID
log.SetSelectedQuest(questID)
_G.QuestLogPopupDetailFrame_Update(true)
if not frame:IsShown() then
frame:ClearAllPoints()
frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
end
frame:Show()
if not frame:IsShown() then
return openMap(questID)
end
-- Something may close it again right away (a flight does): then open the map's log instead.
if C_Timer and C_Timer.After then
C_Timer.After(0.1, function()
if not frame:IsShown() then
openMap(questID)
end
end)
end
return true
end
ns.Quests = Quests
-- Completao!! (another addon, optional) opens a quest in its chain tree through its public API.
local function completao()
local api = rawget(_G, "CompletaoAPI")
return type(api) == "table" and type(api.HasQuest) == "function" and type(api.ShowQuest) == "function" and api or nil
end
function Quests.InCompletao(questID)
local api = type(questID) == "number" and completao()
return api and api.HasQuest(questID) and true or false
end
function Quests.ShowInCompletao(questID)
if not Quests.InCompletao(questID) then
return false
end
local ok, shown = pcall(completao().ShowQuest, questID)
return ok and shown and true or false
end
function Quests.Selected()
local track = C_SuperTrack
if not (track and track.GetSuperTrackedQuestID) then
return nil
end
local questID = track.GetSuperTrackedQuestID()
if ns.IsNumber(questID) and questID ~= 0 then
return questID
end
return nil
end
function Quests.Level(questID)
local log = C_QuestLog
if not (questID and log and log.GetLogIndexForQuestID) then
return nil
end
local index = log.GetLogIndexForQuestID(questID)
local info = index and log.GetInfo(index)
local level = info and (info.difficultyLevel or info.level)
if type(level) == "number" and level > 0 then
return level
end
end
function Quests.DifficultyLevel(questID, fallback)
local log = C_QuestLog
local level = questID and log and log.GetQuestDifficultyLevel and log.GetQuestDifficultyLevel(questID)
if type(level) == "number" and level > 0 then
return level
end
return Quests.Level(questID) or fallback
end
function Quests.Title(questID, fallback)
local log = C_QuestLog
local title = questID and log and log.GetTitleForQuestID and log.GetTitleForQuestID(questID)
if ns.IsText(title, true) then
return title
end
return fallback
end
function Quests.IsElite(questID)
local log = C_QuestLog
if not (type(questID) == "number" and log) then
return false
end
if log.IsEliteQuest and log.IsEliteQuest(questID) == true then
return true
end
local tag = log.GetQuestTagInfo and log.GetQuestTagInfo(questID)
local elite = Constants and Constants.QuestConsts and Constants.QuestConsts.QUEST_INFO_ELITE_ID
return type(tag) == "table" and elite ~= nil and tag.tagID == elite
end
local tags = {}
function Quests.Tag(questID)
if type(questID) ~= "number" then
return nil
end
local known = tags[questID]
local log = C_QuestLog
if known == nil and log and log.GetQuestTagInfo then
local tag = log.GetQuestTagInfo(questID)
if type(tag) == "table" and ns.IsNumber(tag.tagID) then
known = tag.tagID
tags[questID] = known
end
end
return known
end
local INSTANCE_TAGS = { [81] = true, [62] = true, [85] = true, [88] = true, [89] = true, [98] = true }
function Quests.IsInstance(questID)
local tag = Quests.Tag(questID)
if tag == nil then
return nil
end
return INSTANCE_TAGS[tag] == true
end
function Quests.LevelTag(questID, level)
return "[" .. level .. (Quests.IsElite(questID) and "+" or "") .. "]"
end
function Quests.Text(text)
text = gsub(text, "%$[Gg]%s*([^:;]*):([^;]*);", function(male, female)
return UnitSex and UnitSex("player") == 3 and female or male
end)
text = gsub(text, "%$([BbNnCcRr])", function(token)
token = token:upper()
if token == "B" then
return "\n"
elseif token == "N" then
return UnitName and UnitName("player") or ""
elseif token == "C" then
return UnitClass and UnitClass("player") or ""
end
return UnitRace and UnitRace("player") or ""
end)
return text
end
function Quests.DetailsID()
if QuestInfoFrame and QuestInfoFrame.questLog then
return C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
end
return GetQuestID and GetQuestID()
end
function Quests.GiverID()
return GetQuestID and GetQuestID()
end
function Quests.GreetingButton(button)
local index = button:GetID()
if button.isActive == 1 then
return GetActiveQuestID and GetActiveQuestID(index),
GetActiveLevel and GetActiveLevel(index)
end
return GetAvailableQuestInfo and (select(5, GetAvailableQuestInfo(index))),
GetAvailableLevel and GetAvailableLevel(index)
end
