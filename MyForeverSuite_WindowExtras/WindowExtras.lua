local _, ns = ...
local format, ipairs, pairs, select = string.format, ipairs, pairs, select
local CreateFrame, GetMoney, InCombatLockdown = CreateFrame, GetMoney, InCombatLockdown
local L = ns.L
local Frames = ns.Frames
local module = ns.NewModule("WindowExtras", L.WINDOWEXTRAS_DESC, {
enabled = false,
wowhead = true,
undress = true,
trainAll = true,
questText = false,
questTextSize = 14,
})
module.title = L.WINDOWEXTRAS_TITLE
module.category = "interface"
module.added = "1.12.0"
module.options = {
{ key = "wowhead", name = L.WINDOWEXTRAS_WOWHEAD, description = L.WINDOWEXTRAS_WOWHEAD_DESC },
{ key = "undress", name = L.WINDOWEXTRAS_UNDRESS, description = L.WINDOWEXTRAS_UNDRESS_DESC },
{ key = "trainAll", name = L.WINDOWEXTRAS_TRAIN_ALL, description = L.WINDOWEXTRAS_TRAIN_ALL_DESC },
{ key = "questText", name = L.WINDOWEXTRAS_QUEST_TEXT, description = L.WINDOWEXTRAS_QUEST_TEXT_DESC },
{ key = "questTextSize", name = L.WINDOWEXTRAS_QUEST_TEXT_SIZE, description = L.WINDOWEXTRAS_QUEST_TEXT_SIZE_DESC,
requires = "questText", min = 10, max = 22, step = 1 },
}
local function on(key)
return module.enabled and module.db[key] and true or false
end
-- Wowhead link in the quest log ---------------------------------------------------
local linkBox
local function questURL(questID)
return format(L.WINDOWEXTRAS_WOWHEAD_URL, questID)
end
module.questURL = questURL
local function newLinkBox(parent)
local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
box:SetSize(230, 20)
box:SetAutoFocus(false)
box:SetFontObject(GameFontHighlightSmall)
box:SetScript("OnEscapePressed", box.ClearFocus)
box:SetScript("OnEditFocusGained", box.HighlightText)
box:SetScript("OnTextChanged", function(self, user)
if user then
self:SetText(self.url or "")
self:HighlightText()
end
end)
box:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_TOP")
GameTooltip:SetText(L.WINDOWEXTRAS_WOWHEAD_TIP, 1, 1, 1, 1, true)
GameTooltip:Show()
end)
box:SetScript("OnLeave", GameTooltip_Hide)
return box
end
local function showLink(questID)
local details = QuestMapFrame and QuestMapFrame.DetailsFrame
if not details then
return
end
if not on("wowhead") or not ns.IsNumber(questID) or questID <= 0 then
if linkBox then
linkBox:Hide()
end
return
end
if not linkBox then
linkBox = newLinkBox(details)
linkBox:SetPoint("BOTTOMRIGHT", details, "TOPRIGHT", -6, 4)
end
linkBox.url = questURL(questID)
linkBox:SetText(linkBox.url)
linkBox:SetCursorPosition(0)
linkBox:Show()
end
local function selectedQuest()
local quest = C_QuestLog and C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
return ns.IsNumber(quest) and quest or nil
end
-- Undress button in the dressing room ----------------------------------------------
local undress
local function undressModel()
local scene = DressUpFrame and DressUpFrame.ModelScene
local actor = scene and scene.GetPlayerActor and scene:GetPlayerActor()
if actor and actor.Undress then
actor:Undress()
elseif DressUpModel and DressUpModel.Undress then
DressUpModel:Undress()
end
end
local function applyUndress()
local frame = DressUpFrame
if not frame then
return
end
if on("undress") and not undress then
local reset = DressUpFrameResetButton or frame.ResetButton
undress = Frames.Button(frame, L.WINDOWEXTRAS_UNDRESS_BUTTON, 80, undressModel)
if reset then
undress:SetPoint("RIGHT", reset, "LEFT", 0, 0)
else
undress:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, 4)
end
end
if undress then
undress:SetShown(on("undress"))
end
end
-- Train all at trainers ----------------------------------------------------------------
local trainButton, training
local function available()
local list, cost = {}, 0
local count = GetNumTrainerServices and GetNumTrainerServices()
for i = 1, ns.IsNumber(count) and count or 0 do
if select(3, GetTrainerServiceInfo(i)) == "available" then
list[#list + 1] = i
cost = cost + (GetTrainerServiceCost(i) or 0)
end
end
return list, cost
end
module.available = available
local function updateTrainButton()
if not trainButton then
return
end
local list = available()
trainButton:SetShown(on("trainAll"))
trainButton:SetEnabled(#list > 0 and not training)
end
local function trainNext()
local list = available()
local index = list[1]
if not (index and module.enabled and ClassTrainerFrame and ClassTrainerFrame:IsShown()) then
training = nil
updateTrainButton()
return
end
if (GetTrainerServiceCost(index) or 0) > GetMoney() then
training = nil
module:Print(L.WINDOWEXTRAS_TRAIN_POOR)
updateTrainButton()
return
end
BuyTrainerService(index)
training = C_Timer.NewTimer(0.3, function()
ns.Call(trainNext)
end)
end
local function trainAll()
if training or InCombatLockdown() then
return
end
training = true
trainNext()
end
local function applyTrainer()
local frame = ClassTrainerFrame
if not frame then
return
end
if on("trainAll") and not trainButton then
trainButton = Frames.Button(frame, L.WINDOWEXTRAS_TRAIN_ALL_BUTTON, 90, trainAll)
local buy = ClassTrainerTrainButton or frame.TrainButton
if buy then
trainButton:SetPoint("RIGHT", buy, "LEFT", -2, 0)
else
trainButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -100, 4)
end
trainButton:SetScript("OnEnter", function(self)
local list, cost = available()
GameTooltip:SetOwner(self, "ANCHOR_TOP")
GameTooltip:SetText(format(L.WINDOWEXTRAS_TRAIN_TIP, #list), 1, 1, 1)
if cost > 0 then
GameTooltip:AddLine(ns.Money(cost), 1, 1, 1)
end
GameTooltip:Show()
end)
trainButton:SetScript("OnLeave", GameTooltip_Hide)
end
updateTrainButton()
end
-- Quest text size ------------------------------------------------------------------------
local QUEST_FONTS = { "QuestFont", "QuestFontLeft", "QuestFontNormalSmall", "QuestFontHighlight" }
local original = {}
local function applyQuestText()
for _, name in ipairs(QUEST_FONTS) do
local font = _G[name]
if font and font.GetFont then
if on("questText") then
if not original[name] then
original[name] = { font:GetFont() }
end
local path, _, flags = original[name][1], original[name][2], original[name][3]
font:SetFont(path, module.db.questTextSize, flags or "")
elseif original[name] then
local saved = original[name]
font:SetFont(saved[1], saved[2], saved[3] or "")
original[name] = nil
end
end
end
end
-- Module --------------------------------------------------------------------------------
local function apply()
showLink(selectedQuest())
applyUndress()
applyTrainer()
applyQuestText()
end
module.apply = apply
local function onAddOn(_, name)
if name == "Blizzard_TrainerUI" then
module:Hook("ClassTrainerFrame_Update", updateTrainButton)
applyTrainer()
end
end
function module:OnEnable()
self:Hook("QuestMapFrame_ShowQuestDetails", showLink)
if QuestMapFrame_ReturnFromQuestDetails then
self:Hook("QuestMapFrame_ReturnFromQuestDetails", function()
if linkBox then
linkBox:Hide()
end
end)
end
self:On("ADDON_LOADED", onAddOn)
self:On("TRAINER_UPDATE", updateTrainButton)
if ClassTrainerFrame_Update then
self:Hook("ClassTrainerFrame_Update", updateTrainButton)
end
apply()
end
module.OnDisable = apply
module.OnOptionChanged = apply
