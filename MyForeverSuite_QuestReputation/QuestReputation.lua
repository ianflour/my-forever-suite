local _, ns = ...
local _G, ipairs, type, setmetatable = _G, ipairs, type, setmetatable
local floor, abs, ceil = math.floor, math.abs, math.ceil
local concat = table.concat
local L = ns.L
local Colors = ns.Colors
local Quests = ns.Quests
local module = ns.NewModule("QuestReputation", L.QUESTREPUTATION_DESC, {
enabled = false,
show = "rewards",
icon = "handshake",
})
module.title = L.QUESTREPUTATION_TITLE
module.presets = { developer = { enabled = true } }
module.category = "quests"
module.added = "1.9.0"
module.options = {
{
key = "show",
name = L.QUESTREPUTATION_SHOW,
description = L.QUESTREPUTATION_SHOW_DESC,
choices = {
{ "rewards", L.QUESTREPUTATION_SHOW_REWARDS },
{ "description", L.QUESTREPUTATION_SHOW_DESCRIPTION },
},
},
{
key = "icon",
name = L.QUESTREPUTATION_ICON,
description = L.QUESTREPUTATION_ICON_DESC,
available = function() return module.db.show == "rewards" end,
needs = L.QUESTREPUTATION_ICON_NEEDS,
choices = {
{ "handshake", L.QUESTREPUTATION_ICON_HANDSHAKE },
{ "banner", L.QUESTREPUTATION_ICON_BANNER },
},
},
}
local GAIN, LOSS = { r = 0.1, g = 0.5, b = 0.1 }, { r = 0.7, g = 0.1, b = 0.1 }
local TEMPLATE = "SmallQuestInfoRewardReputationTemplate"
local HANDSHAKE = "Interface\\Icons\\Achievement_Reputation_01"
local BANNER = { Alliance = "Interface\\Icons\\INV_BannerPVP_02", Horde = "Interface\\Icons\\INV_BannerPVP_01" }
local BUTTON_WIDTH, BUTTON_HEIGHT = 130, 30
local COLUMN_GAP, ROW_GAP, SECTION_GAP = 8, 2, 5
local MAP_X, MAP_Y = 12, -52
local PANEL_PADDING = 62
local suffix
local holder
local buttons = {}
local rewardOf = setmetatable({}, { __mode = "k" })
local standalone
local function rewards()
local list = {}
local count, info = _G.GetNumQuestLogRewardFactions, _G.GetQuestLogRewardFactionInfo
local getFaction = _G.C_Reputation and _G.C_Reputation.GetFactionDataByID
if not (count and info and getFaction) then
return list
end
local n = count()
if not ns.IsNumber(n) then
return list
end
for i = 1, n do
local factionID, amount = info(i)
if ns.IsNumber(factionID) and ns.IsNumber(amount) then
amount = amount < 0 and -floor(-amount / 100 + 0.5) or floor(amount / 100 + 0.5)
local data = getFaction(factionID)
local name = type(data) == "table" and data.name
if amount ~= 0 and ns.IsText(name, true) then
list[#list + 1] = { name = name, amount = amount }
end
end
end
return list
end
local function selected()
local questID = module.enabled and Quests.DetailsID()
local shouldShow = _G.C_QuestLog.ShouldShowQuestRewards
if questID and _G.QuestInfoFrame and _G.QuestInfoFrame.questLog
and (not shouldShow or shouldShow(questID)) then
return rewards()
end
return {}
end
local function amountText(amount, bright)
local gain, loss = GAIN, LOSS
if bright then
gain, loss = _G.GREEN_FONT_COLOR, _G.RED_FONT_COLOR
end
local text = (amount > 0 and "+" or "-") .. ns.Text.Number(abs(amount))
return Colors.Text(amount > 0 and gain or loss, text)
end
local function line(reward, bright)
return L.QUESTREPUTATION_LINE:format(amountText(reward.amount, bright), reward.name)
end
local function strip(text)
if suffix and text:sub(-#suffix) == suffix then
text = text:sub(1, -#suffix - 1)
end
suffix = nil
return text
end
local function applyDescription(wanted)
local frame = _G.QuestInfoDescriptionText
local text = frame and frame:GetText()
if type(text) ~= "string" then
return
end
local plain = strip(text)
if wanted then
local light = _G.QuestTextContrast and _G.QuestTextContrast.UseLightText and _G.QuestTextContrast.UseLightText()
local shown = {}
for _, reward in ipairs(selected()) do
shown[#shown + 1] = line(reward, light)
end
if #shown > 0 then
suffix = "\n\n" .. concat(shown, "\n")
plain = plain .. suffix
end
end
if plain ~= text then
frame:SetText(plain)
end
end
local function onEnter(self)
local reward = rewardOf[self]
if not reward then
return
end
local tooltip = _G.GameTooltip
tooltip:SetOwner(self, "ANCHOR_RIGHT")
tooltip:SetText(reward.name, 1, 1, 1)
tooltip:AddLine(line(reward, true), nil, nil, nil, true)
tooltip:Show()
end
local function onLeave()
_G.GameTooltip:Hide()
end
local function hideButtons()
if holder then
holder:Hide()
end
standalone = nil
end
local function icon()
if module.db.icon == "banner" then
local side = _G.UnitFactionGroup and _G.UnitFactionGroup("player")
return ns.IsText(side, true) and BANNER[side] or HANDSHAKE
end
return HANDSHAKE
end
local function layout(list)
local texture = icon()
if not holder then
holder = _G.CreateFrame("Frame")
holder:SetSize(BUTTON_WIDTH * 2 + COLUMN_GAP, BUTTON_HEIGHT)
end
for _, button in ipairs(buttons) do
button:Hide()
end
for i, reward in ipairs(list) do
local button = buttons[i]
if not button then
button = _G.CreateFrame("Button", nil, holder, TEMPLATE)
button:SetScript("OnEnter", onEnter)
button:SetScript("OnLeave", onLeave)
buttons[i] = button
end
rewardOf[button] = reward
button.Icon:SetTexture(texture)
button.Name:SetText(reward.name)
button.RewardAmount:SetText(amountText(reward.amount, true))
local column, row = (i - 1) % 2, floor((i - 1) / 2)
button:ClearAllPoints()
button:SetPoint("TOPLEFT", holder, "TOPLEFT", column * (BUTTON_WIDTH + COLUMN_GAP),
-row * (BUTTON_HEIGHT + ROW_GAP))
button:Show()
end
local rows = ceil(#list / 2)
local height = rows * BUTTON_HEIGHT + (rows - 1) * ROW_GAP
holder:SetHeight(height)
holder:Show()
return height
end
local function applyRewards(parent)
hideButtons()
local frame = _G.MapQuestInfoRewardsFrame
local list = module.db.show == "rewards" and selected() or {}
if not (frame and parent and #list > 0) then
return
end
if frame:IsShown() then
local top = frame:GetHeight() + SECTION_GAP
local height = layout(list)
holder:SetParent(frame)
holder:ClearAllPoints()
holder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -top)
frame:SetHeight(top + height)
else
layout(list)
holder:SetParent(parent)
holder:ClearAllPoints()
holder:SetPoint("TOPLEFT", parent, "TOPLEFT", MAP_X, MAP_Y - SECTION_GAP)
standalone = true
end
end
local function onDisplay(template, parent)
local rewardsTemplate = template == _G.QUEST_TEMPLATE_MAP_REWARDS
if template == _G.QUEST_TEMPLATE_MAP_DETAILS then
hideButtons()
elseif rewardsTemplate then
applyRewards(parent)
elseif template ~= nil then
hideButtons()
end
local popup = template == _G.QUEST_TEMPLATE_LOG
applyDescription(module.enabled and (module.db.show == "description" or popup))
end
local function onShowDetails()
if not (standalone and holder and holder:IsShown()) then
return
end
local details = _G.QuestMapFrame and _G.QuestMapFrame.DetailsFrame
if details and details.SetRewardsHeight then
details:SetRewardsHeight(holder:GetHeight() + SECTION_GAP + PANEL_PADDING)
local label = details.RewardsFrameContainer and details.RewardsFrameContainer.RewardsFrame
and details.RewardsFrameContainer.RewardsFrame.Label
if label then
label:Show()
end
end
end
function module:OnEnable()
self:Hook("QuestInfo_Display", onDisplay)
self:Hook("QuestMapFrame_ShowQuestDetails", onShowDetails)
applyDescription(false)
end
function module:OnDisable()
hideButtons()
applyDescription(false)
end
function module:OnOptionChanged(key)
if key == "icon" then
local texture = icon()
for _, button in ipairs(buttons) do
button.Icon:SetTexture(texture)
end
elseif module.db.show == "rewards" then
applyDescription(false)
else
hideButtons()
end
end
