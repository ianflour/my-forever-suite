local _, ns = ...
local type, sub = type, string.sub
local GetQuestDifficultyColor = GetQuestDifficultyColor
local L = ns.L
local Colors = ns.Colors
local Quests = ns.Quests
local module = ns.NewModule("QuestLevels", L.QUESTLEVELS_DESC, { enabled = false, color = false })
module.title = L.QUESTLEVELS_TITLE
module.category = "quests"
module.added = "0.9.0"
module.options = {
{ key = "color", name = L.QUESTLEVELS_COLOR, description = L.QUESTLEVELS_COLOR_DESC },
}
local TAG_PATTERN = "^%[%d+%+?%] "
local COLORED_TAG_PATTERN = "^|c%x%x%x%x%x%x%x%x%[%d+%+?%]|r "
local function untagged(text)
return (text:gsub(TAG_PATTERN, ""):gsub(COLORED_TAG_PATTERN, ""))
end
local function colorTag(prefix, level)
local color = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
if not color then
return prefix
end
local tag, space = prefix:match("^(.-)(%s*)$")
return Colors.Text(color, tag) .. space
end
local function prefixFor(questID, level)
if type(questID) ~= "number" or questID <= 0 then
return nil
end
local difficulty = C_QuestLog.GetQuestDifficultyLevel and C_QuestLog.GetQuestDifficultyLevel(questID)
if type(difficulty) == "number" and difficulty > 0 then
level = difficulty
end
if type(level) ~= "number" or level <= 0 then
return nil
end
local blizzard = QuestUtilsOverrides and QuestUtilsOverrides.GetQuestTitlePrefix
local prefix = blizzard and blizzard({ questID = questID, difficultyLevel = level })
or Quests.LevelTag(questID, level) .. " "
if module.db.color then
prefix = colorTag(prefix, level)
end
return prefix
end
local function tagText(fontString, prefix)
local text = fontString and fontString:GetText()
if prefix and type(text) == "string" and sub(text, 1, #prefix) ~= prefix then
fontString:SetText(prefix .. untagged(text))
end
end
local function untagText(fontString)
local text = fontString and fontString:GetText()
if type(text) == "string" then
local plain = untagged(text)
if plain ~= text then
fontString:SetText(plain)
end
end
end
local function tagGossip(button, info)
local prefix = info and prefixFor(info.questID, info.questLevel)
if prefix and info.title and button.UpdateTitleForQuest then
button:UpdateTitleForQuest(info.questID, prefix .. info.title, info.isIgnored, info.isTrivial)
end
end
local busy = false
local function tagGreeting(button, text)
if busy or type(text) ~= "string" then
return
end
local prefix = prefixFor(Quests.GreetingButton(button))
if prefix and sub(text, 1, #prefix) ~= prefix then
busy = true
button:SetText(prefix .. untagged(text))
busy = false
end
end
local function hookGreetingButtons(pool)
for button in pool:EnumerateActive() do
module:Hook(button, "SetText", tagGreeting)
end
end
local function tagDetails()
local questID = Quests.DetailsID()
tagText(QuestInfoTitleHeader, prefixFor(questID, Quests.Level(questID)))
end
local function tagProgress()
local questID = Quests.GiverID()
tagText(QuestProgressTitleText, prefixFor(questID, Quests.Level(questID)))
end
local function refresh()
if GossipFrame and GossipFrame.Update and GossipFrame:IsShown() and not ns.Gamepad.On() then
GossipFrame:Update()
end
if QuestFrameGreetingPanel and QuestFrameGreetingPanel_OnShow and QuestFrameGreetingPanel:IsShown() then
QuestFrameGreetingPanel_OnShow()
end
if module.enabled then
tagDetails()
tagProgress()
else
untagText(QuestInfoTitleHeader)
untagText(QuestProgressTitleText)
end
end
function module:OnEnable()
self:Hook(GossipSharedAvailableQuestButtonMixin, "Setup", tagGossip)
self:Hook(GossipSharedActiveQuestButtonMixin, "Setup", tagGossip)
self:Hook(QuestFrameGreetingPanel and QuestFrameGreetingPanel.titleButtonPool, "Acquire",
hookGreetingButtons)
self:Hook("QuestInfo_Display", tagDetails)
self:HookScript(QuestFrameProgressPanel, "OnShow", tagProgress)
self:Hook("QuestFrameProgressPanel_OnShow", tagProgress)
refresh()
end
function module:OnDisable()
refresh()
end
function module:OnOptionChanged()
refresh()
end
