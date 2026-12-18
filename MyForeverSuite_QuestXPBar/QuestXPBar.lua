local _, ns = ...
local ipairs, format, min, floor, setmetatable = ipairs, string.format, math.min, math.floor, setmetatable
local CreateFrame, UnitXP, UnitXPMax = CreateFrame, UnitXP, UnitXPMax
local C_QuestLog = C_QuestLog
local L = ns.L

-- Quest XP Bar: carries the experience bar on past your XP by what your finished quests
-- will give when you turn them in, and (fainter) what your other quests will give. Three colors
-- tell the parts apart: your XP blue, rested XP yellow, quest XP purple. Quest XP sits in the lower
-- half of the bar so the rested XP stays visible above it, and thin marks show where your XP and
-- your finished quests end.
local module = ns.NewModule("QuestXPBar", L.QUESTXPBAR_DESC, {
enabled = false,
inProgress = true,
label = true,
tooltip = true,
lower = true,
marks = true,
colors = true,
})
module.title = L.QUESTXPBAR_TITLE
module.category = "character"
module.added = "1.12.0"
module.options = {
{ key = "inProgress", name = L.QUESTXPBAR_IN_PROGRESS, description = L.QUESTXPBAR_IN_PROGRESS_DESC },
{ key = "label", name = L.QUESTXPBAR_LABEL, description = L.QUESTXPBAR_LABEL_DESC },
{ key = "tooltip", name = L.QUESTXPBAR_TOOLTIP, description = L.QUESTXPBAR_TOOLTIP_DESC },
{ key = "lower", name = L.QUESTXPBAR_LOWER, description = L.QUESTXPBAR_LOWER_DESC, added = "1.16.0" },
{ key = "marks", name = L.QUESTXPBAR_MARKS, description = L.QUESTXPBAR_MARKS_DESC, added = "1.16.0" },
{ key = "colors", name = L.QUESTXPBAR_COLORS, description = L.QUESTXPBAR_COLORS_DESC, added = "1.16.0" },
}

local ADDON = "Blizzard_StatusTrackingBar"
local READY_ATLAS = "UI-HUD-ExperienceBar-Fill-Reputation-Faction-Green"
-- Your XP blue, rested XP yellow, quest XP purple (the label turns green once it would level you).
local XP_COLOR = { 0.2, 0.5, 1 }
local RESTED_COLOR = { 1, 0.85, 0.1 }
local RESTED_ALPHA = 0.6
local READY_COLOR = { 0.72, 0.3, 1 }
local LEVEL_COLOR = { 0.3, 1, 0.3 }
module.colors = { xp = XP_COLOR, rested = RESTED_COLOR, quests = READY_COLOR }
local MARK_COLOR = { 1, 1, 1 }
local PROGRESS_ALPHA = 0.45
local MARK_WIDTH = 2

local bars = {}
local parts = setmetatable({}, { __mode = "k" })
-- ready: XP of quests ready to turn in; open: XP of the rest; counts of each.
local quests = { ready = 0, open = 0, readyCount = 0, openCount = 0 }
module.quests = quests

local function readXP()
local current, most = UnitXP("player"), UnitXPMax("player")
if ns.IsNumber(current) and ns.IsNumber(most) and most > 0 then
return current, most
end
end

local function count()
quests.ready, quests.open, quests.readyCount, quests.openCount = 0, 0, 0, 0
if not (GetQuestLogRewardXP and C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then
return
end
local isReady = C_QuestLog.ReadyForTurnIn or C_QuestLog.IsComplete
local idFor = C_QuestLog.GetQuestIDForLogIndex
for index = 1, (C_QuestLog.GetNumQuestLogEntries()) or 0 do
local id
if idFor then
id = idFor(index)
elseif C_QuestLog.GetInfo then
local info = C_QuestLog.GetInfo(index)
id = info and not info.isHeader and info.questID
end
if ns.IsNumber(id) and id > 0 then
local xp = GetQuestLogRewardXP(id)
if ns.IsNumber(xp) and xp > 0 then
if isReady and ns.IsTrue(isReady(id)) then
quests.ready, quests.readyCount = quests.ready + xp, quests.readyCount + 1
else
quests.open, quests.openCount = quests.open + xp, quests.openCount + 1
end
end
end
end
end
module.count = count

local function number(n)
return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
end

-- Where the segments go, as fractions of the bar: ready from..to, open to..beyond.
local function spans(current, most)
local readyEnd = min(current + quests.ready, most)
local openEnd = module.db.inProgress and min(readyEnd + quests.open, most) or readyEnd
return current / most, readyEnd / most, openEnd / most, current + quests.ready >= most
end
module.spans = spans

local function newParts(bar)
local frame = CreateFrame("Frame", nil, bar)
frame:SetAllPoints(bar.StatusBar)
frame:SetFrameLevel(bar.StatusBar:GetFrameLevel() + 1)
local ready = frame:CreateTexture(nil, "ARTWORK")
local open = frame:CreateTexture(nil, "ARTWORK")
for _, texture in ipairs({ ready, open }) do
if ns.Frames.HasAtlas(READY_ATLAS) then
texture:SetAtlas(READY_ATLAS)
texture:SetDesaturated(true)
else
texture:SetColorTexture(1, 1, 1)
end
texture:Hide()
end
open:SetAlpha(PROGRESS_ALPHA)
-- Thin marks: where your XP ends, and where your finished quests would take you.
local nowMark = frame:CreateTexture(nil, "OVERLAY")
local readyMark = frame:CreateTexture(nil, "OVERLAY")
for _, mark in ipairs({ nowMark, readyMark }) do
mark:SetColorTexture(1, 1, 1)
mark:SetWidth(MARK_WIDTH)
mark:Hide()
end
local holder = CreateFrame("Frame", nil, bar)
holder:SetAllPoints(bar.StatusBar)
holder:SetFrameLevel((bar.OverlayFrame and bar.OverlayFrame:GetFrameLevel() or frame:GetFrameLevel()) + 2)
local label = holder:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
label:SetPoint("RIGHT", holder, "RIGHT", -6, 0)
label:SetJustifyH("RIGHT")
label:Hide()
return { frame = frame, ready = ready, open = open, label = label, nowMark = nowMark, readyMark = readyMark }
end

-- The top of the quest segments: half way down the bar when they go below the rested XP.
local function topOffset(statusBar)
if not module.db.lower then
return 0
end
local height = statusBar:GetHeight()
return ns.IsNumber(height) and -floor(height / 2) or 0
end
local function place(texture, statusBar, from, to)
if to <= from then
texture:Hide()
return
end
local width = statusBar:GetWidth()
texture:ClearAllPoints()
texture:SetPoint("TOPLEFT", statusBar, "TOPLEFT", from * width, topOffset(statusBar))
texture:SetPoint("BOTTOMLEFT", statusBar, "BOTTOMLEFT", from * width, 0)
texture:SetWidth(math.max((to - from) * width, 1))
texture:SetTexCoord(from, to, module.db.lower and 0.5 or 0, 1)
texture:Show()
end
local function mark(texture, statusBar, at, color)
local width = statusBar:GetWidth()
if not (module.db.marks and ns.IsNumber(width)) or at <= 0 or at >= 1 then
texture:Hide()
return
end
texture:ClearAllPoints()
texture:SetPoint("TOP", statusBar, "TOPLEFT", at * width, 0)
texture:SetPoint("BOTTOM", statusBar, "BOTTOMLEFT", at * width, 0)
texture:SetVertexColor(color[1], color[2], color[3], 0.9)
texture:Show()
end

local function hideParts(p)
p.ready:Hide()
p.open:Hide()
p.label:Hide()
p.nowMark:Hide()
p.readyMark:Hide()
end

local function update(bar)
local p = parts[bar]
if not p then
return
end
local current, most = readXP()
local off = not module.enabled or not current or (IsXPUserDisabled and IsXPUserDisabled())
if off then
hideParts(p)
return
end
local from, readyTo, openTo, levels = spans(current, most)
local color = READY_COLOR
for _, texture in ipairs({ p.ready, p.open }) do
texture:SetVertexColor(color[1], color[2], color[3])
end
place(p.ready, bar.StatusBar, from, readyTo)
place(p.open, bar.StatusBar, readyTo, openTo)
mark(p.nowMark, bar.StatusBar, from, MARK_COLOR)
if quests.ready > 0 then
mark(p.readyMark, bar.StatusBar, readyTo, color)
else
p.readyMark:Hide()
end
module.Recolor(bar)
color = levels and LEVEL_COLOR or READY_COLOR
if module.db.label and quests.ready > 0 then
local text = format(L.QUESTXPBAR_LABEL_TEXT, number(quests.ready), floor(quests.ready / most * 100))
if levels then
text = text .. " " .. L.QUESTXPBAR_LEVEL_UP
end
p.label:SetText(text)
p.label:SetTextColor(color[1], color[2], color[3])
p.label:Show()
else
p.label:Hide()
end
end

local function updateAll()
for _, bar in ipairs(bars) do
update(bar)
end
end

local function refresh()
count()
updateAll()
end
local refreshSoon = ns.Frames.Coalesce(refresh, nil, module)

local function addTooltip()
if not (module.enabled and module.db.tooltip) then
return
end
local tooltip = GetAppropriateTooltip and GetAppropriateTooltip() or GameTooltip
local current, most = readXP()
if not (current and tooltip:IsShown()) or (quests.ready == 0 and quests.open == 0) then
return
end
GameTooltip_AddBlankLineToTooltip(tooltip)
if quests.ready > 0 then
tooltip:AddDoubleLine(format(L.QUESTXPBAR_TIP_READY, quests.readyCount),
format("%s (%d%%)", number(quests.ready), floor(quests.ready / most * 100)),
1, 1, 1, READY_COLOR[1], READY_COLOR[2], READY_COLOR[3])
end
if quests.open > 0 then
tooltip:AddDoubleLine(format(L.QUESTXPBAR_TIP_OPEN, quests.openCount),
format("%s (%d%%)", number(quests.open), floor(quests.open / most * 100)), 1, 1, 1, 0.7, 0.7, 0.7)
end
local left = most - current
if quests.ready >= left then
tooltip:AddLine(L.QUESTXPBAR_TIP_LEVELS, LEVEL_COLOR[1], LEVEL_COLOR[2], LEVEL_COLOR[3])
elseif quests.ready > 0 then
tooltip:AddDoubleLine(L.QUESTXPBAR_TIP_AFTER, number(left - quests.ready), 1, 1, 1, 1, 1, 1)
end
tooltip:Show()
end

-- Blizzard's own fills: your XP blue, rested XP yellow. XP Bar Text's twink warning tint (orange or
-- red near your cap) wins over the blue.
local colored = setmetatable({}, { __mode = "k" })
local function paint(texture, color, alpha)
if texture and texture.SetVertexColor then
texture:SetDesaturated(color ~= nil)
if color then
texture:SetVertexColor(color[1], color[2], color[3], alpha or 1)
else
texture:SetVertexColor(1, 1, 1, alpha or 1)
end
end
end
function module.Recolor(bar, off)
local on = not off and module.enabled and module.db.colors and not (IsXPUserDisabled and IsXPUserDisabled())
local fill = bar.StatusBar and bar.StatusBar:GetStatusBarTexture()
local text = ns.modules.XPBarText
local twinkTinted = text and text.enabled and text.TwinkTinted and text.TwinkTinted(bar)
if on then
if not twinkTinted then
paint(fill, XP_COLOR)
end
paint(bar.ExhaustionLevelFillBar, RESTED_COLOR, RESTED_ALPHA)
colored[bar] = true
elseif colored[bar] then
if not twinkTinted then
paint(fill, nil)
end
-- Blizzard sets the rested fill's own color again on its next update.
if bar.ExhaustionTick and bar.ExhaustionTick.UpdateExhaustionColor then
bar.ExhaustionTick:UpdateExhaustionColor()
else
paint(bar.ExhaustionLevelFillBar, nil)
end
colored[bar] = nil
end
end

local function onResized(statusBar)
update(statusBar:GetParent())
end

-- The experience bars (one per status bar container that shows it).
local function findBars()
local manager = StatusTrackingBarManager
local index = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum and StatusTrackingBarInfo.BarsEnum.Experience
if not (manager and manager.barContainers and index) then
return false
end
for _, container in ipairs(manager.barContainers) do
local bar = container.bars and container.bars[index]
if bar and bar.StatusBar and not parts[bar] then
parts[bar] = newParts(bar)
bars[#bars + 1] = bar
end
end
return #bars > 0
end

local function setUp()
if not (module.enabled and findBars()) then
return
end
for _, bar in ipairs(bars) do
module:Hook(bar, "UpdateCurrentText", update)
module:HookScript(bar.StatusBar, "OnSizeChanged", onResized)
if bar.ExhaustionTick then
module:Hook(bar.ExhaustionTick, "ExhaustionToolTipText", addTooltip)
-- Blizzard recolors the bar when your rest state changes: color it again after.
if bar.ExhaustionTick.UpdateExhaustionColor then
module:Hook(bar.ExhaustionTick, "UpdateExhaustionColor", function() module.Recolor(bar) end)
end
end
end
refresh()
end

local function nudgeXPBarText()
local other = ns.modules.XPBarText
if other and other.enabled and ns.StatusBars then
ns.StatusBars.Refresh()
end
end

function module:OnEnable()
ns.AddOns.WhenLoaded(ADDON, setUp)
self:On("PLAYER_XP_UPDATE", updateAll)
self:On("PLAYER_LEVEL_UP", refreshSoon)
self:On("PLAYER_ENTERING_WORLD", refresh)
self:On("QUEST_LOG_UPDATE", refreshSoon)
self:On("QUEST_TURNED_IN", refreshSoon)
nudgeXPBarText()
end

function module:OnDisable()
ns.AddOns.Cancel(ADDON, setUp)
for _, bar in ipairs(bars) do
hideParts(parts[bar])
module.Recolor(bar, true)
end
nudgeXPBarText()
end

function module:OnOptionChanged()
updateAll()
end
