local _, ns = ...
local ipairs, floor, format, min = ipairs, math.floor, string.format, math.min
local CreateFrame, UnitLevel, time = CreateFrame, UnitLevel, time
local UnitXP, UnitXPMax, GetXPExhaustion = UnitXP, UnitXPMax, GetXPExhaustion
local C_QuestLog = C_QuestLog
local L = ns.L
local readable = ns.IsReadable
local module = ns.NewModule("XPBarText", L.XPBARTEXT_DESC, {
enabled = false,
always = true,
percent = true,
rested = true,
quests = "complete",
questColor = true,
rate = false,
questBar = true,
tooltip = true,
solid = false,
showMax = true,
short = false,
textSize = 100,
hide = "off",
twink = true,
twinkColor = true,
})
module.title = L.XPBARTEXT_TITLE
module.category = "character"
module.presets = { developer = { options = { rate = true, solid = true } } }
module.added = "0.8.0"
module.options = {
{
key = "always", name = L.XPBARTEXT_ALWAYS, description = L.XPBARTEXT_ALWAYS_DESC,
section = L.XPBARTEXT_SECTION_TEXT,
},
{
key = "percent", name = L.XPBARTEXT_PERCENT, description = L.XPBARTEXT_PERCENT_DESC,
section = L.XPBARTEXT_SECTION_TEXT,
},
{
key = "rested", name = L.XPBARTEXT_RESTED, description = L.XPBARTEXT_RESTED_DESC,
section = L.XPBARTEXT_SECTION_TEXT,
},
{
key = "quests", name = L.XPBARTEXT_QUESTS, description = L.XPBARTEXT_QUESTS_DESC,
choices = {
{ "complete", L.XPBARTEXT_QUESTS_COMPLETE },
{ "all", L.XPBARTEXT_QUESTS_ALL },
{ "off", L.XPBARTEXT_QUESTS_OFF },
},
section = L.XPBARTEXT_SECTION_TEXT,
},
{
key = "questColor", name = L.XPBARTEXT_QUEST_COLOR, description = L.XPBARTEXT_QUEST_COLOR_DESC,
added = "0.9.0", section = L.XPBARTEXT_SECTION_TEXT, requires = "quests",
},
{
key = "rate", name = L.XPBARTEXT_RATE, description = L.XPBARTEXT_RATE_DESC,
added = "1.1.0", section = L.XPBARTEXT_SECTION_TEXT,
},
{
key = "questBar", name = L.XPBARTEXT_QUEST_BAR, description = L.XPBARTEXT_QUEST_BAR_DESC,
added = "0.9.0", section = L.XPBARTEXT_SECTION_BAR,
},
{
key = "tooltip", name = L.XPBARTEXT_TOOLTIP, description = L.XPBARTEXT_TOOLTIP_DESC,
added = "0.9.0", section = L.XPBARTEXT_SECTION_BAR,
},
{
key = "showMax", name = L.STATUSBARS_SHOW_MAX, description = L.STATUSBARS_SHOW_MAX_DESC,
section = L.XPBARTEXT_SECTION_TEXT,
},
ns.StatusBars.ShortOption({ section = L.XPBARTEXT_SECTION_TEXT }),
ns.StatusBars.SizeOption({ section = L.XPBARTEXT_SECTION_TEXT }),
ns.StatusBars.SolidOption({ section = L.XPBARTEXT_SECTION_BAR, added = "1.8.0" }),
ns.StatusBars.HideOption({ section = L.XPBARTEXT_SECTION_BAR }),
{
key = "twink", name = L.XPBARTEXT_TWINK, description = L.XPBARTEXT_TWINK_DESC,
section = L.XPBARTEXT_SECTION_TWINK,
},
{
key = "twinkColor", name = L.XPBARTEXT_TWINK_COLOR, description = L.XPBARTEXT_TWINK_COLOR_DESC,
section = L.XPBARTEXT_SECTION_TWINK, requires = "twink",
},
}
ns.StatusBars.Solid(module, "Experience")
ns.StatusBars.Hider(module, "Experience")
local function number(n)
return ns.StatusBars.Number(module.db, n)
end
-- Twink Helper's cap state while it's on and this character has a cap.
local function twinkState()
local twink = ns.modules.TwinkHelper
if not (module.db.twink and twink and twink.enabled and twink.XPState) then
return nil
end
local ok, s = pcall(twink.XPState)
if ok and type(s) == "table" and ns.IsNumber(s.cap) then
return s
end
end
local TWINK_WARN = { 1, 0.55, 0.1 }
local TWINK_DANGER = { 1, 0.15, 0.15 }
local function twinkColor(s)
if not (s and s.state == "CAP") then
return nil
end
if s.fill > 0.85 then
return TWINK_DANGER
elseif s.fill > 0.5 then
return TWINK_WARN
end
end
local ADDON = "Blizzard_StatusTrackingBar"
local QUEST_FILL = "UI-HUD-ExperienceBar-Fill-Reputation-Faction-Green"
-- Your XP blue, rested XP yellow, quest XP purple (green once turning it in would level you): the
-- colors Quest XP Bar gives the bar, a little lighter so the text reads well on it.
local XP_COLOR = { 0.5, 0.75, 1 }
local RESTED_COLOR = { 1, 0.88, 0.25 }
local READY_COLOR = { 0.85, 0.55, 1 }
local QUEST_FILL_COLOR = { 0.72, 0.3, 1 }
local function colored(color, text)
return ns.Colors.Text(CreateColor(color[1], color[2], color[3]), text)
end
local bars, texts = {}, {}
local fills = setmetatable({}, { __mode = "k" })
local questXP = 0
local readyXP = 0
local allXP = 0
local function readXP()
local current, max = UnitXP("player"), UnitXPMax("player")
if readable(current) and readable(max) and type(current) == "number"
and type(max) == "number" and max > 0 then
return current, max
end
end
local function readRested()
local rested = GetXPExhaustion and GetXPExhaustion()
if ns.IsNumber(rested) and rested > 0 then
return rested
end
end
local function amount(n, max)
if module.db.percent and max > 0 then
return format(L.XPBARTEXT_AMOUNT, number(n), floor(n / max * 100))
end
return number(n)
end
local function countQuestXP()
questXP, readyXP, allXP = 0, 0, 0
local which = module.db.quests
if not (GetQuestLogRewardXP and C_QuestLog and C_QuestLog.GetNumQuestLogEntries
and C_QuestLog.GetInfo) then
return
end
local isComplete = C_QuestLog.ReadyForTurnIn or C_QuestLog.IsComplete
local idFor = C_QuestLog.GetQuestIDForLogIndex
for index = 1, (C_QuestLog.GetNumQuestLogEntries()) do
local id
if idFor then
id = idFor(index)
else
local info = C_QuestLog.GetInfo(index)
id = info and not info.isHeader and info.questID
end
if ns.IsNumber(id) and id > 0 then
local xp = GetQuestLogRewardXP(id)
if ns.IsNumber(xp) then
allXP = allXP + xp
if isComplete and isComplete(id) then
readyXP = readyXP + xp
end
end
end
end
questXP = (which == "all" and allXP) or (which == "complete" and readyXP) or 0
end
-- XP per hour. Every gain is logged per character with the clock time, so the rate survives
-- /reload and logging out. The rate is the XP of your newest gains over the play time they took:
-- each gain costs the time since the one before; a gap over BREAK is time away (AFK, a break, logged
-- out) and counts as your usual gap instead. Only the newest WINDOW of such play time counts, so the
-- rate follows what you do now (a new zone, rested XP running out) rather than the whole evening.
local WINDOW, BREAK, DEFAULT_GAP, KEEP = 3600, 600, 60, 500
local MIN_PLAY, MIN_GAINS = 300, 3
module.internal = module.internal or {}
local function median(list)
if #list == 0 then
return nil
end
table.sort(list)
local mid = (#list + 1) / 2
return (list[floor(mid)] + list[math.ceil(mid)]) / 2
end
-- log: { {t, xp}, ... } oldest first. Returns XP per hour, or nil without enough play.
function module.internal.Rate(log, now)
local n = #log
if n < MIN_GAINS then
return nil
end
local gaps = {}
for i = 2, n do
local g = log[i][1] - log[i - 1][1]
if g >= 0 and g <= BREAK then
gaps[#gaps + 1] = g
end
end
local usual = median(gaps) or DEFAULT_GAP
local xp, played = 0, 0
-- the time since the newest gain counts while you're still at it
local since = now - log[n][1]
if since > 0 and since <= BREAK then
played = since
end
for i = n, 1, -1 do
local g = i > 1 and log[i][1] - log[i - 1][1] or nil
if not g or g < 0 or g > BREAK then
g = usual
end
xp, played = xp + log[i][2], played + g
if played >= WINDOW then
break
end
end
if played < MIN_PLAY or xp <= 0 then
return nil
end
return xp / played * 3600
end
local last = {}
local function xpLog()
local char = ns.charDB
if type(char) ~= "table" then
return {}
end
char.xpLog = type(char.xpLog) == "table" and char.xpLog or {}
return char.xpLog
end
local function trackXP()
local xp, max, level = UnitXP("player"), UnitXPMax("player"), UnitLevel("player")
if not (readable(xp) and readable(max) and readable(level) and type(xp) == "number"
and type(max) == "number" and type(level) == "number") then
return
end
local gained = 0
if last.xp then
if level == last.level + 1 then
gained = (last.max - last.xp) + xp
elseif level == last.level and xp > last.xp then
gained = xp - last.xp
end
end
last.xp, last.max, last.level = xp, max, level
if gained > 0 then
local log = xpLog()
log[#log + 1] = { time(), gained }
-- keep the newest KEEP gains and nothing older than a day
local cutoff = time() - 86400
while #log > KEEP or (log[1] and log[1][1] < cutoff) do
table.remove(log, 1)
end
end
end
local function xpPerHour()
return module.internal.Rate(xpLog(), time())
end
-- Time to level: what's left after the quests you can turn in now, at the current rate.
local function timeToLevel(current, max, rate)
local left = math.max(0, max - current - (readyXP or 0))
return left / rate * 3600
end
local function addTooltip()
if not module.db.tooltip then
return
end
local tooltip = GetAppropriateTooltip and GetAppropriateTooltip() or GameTooltip
local current, max = readXP()
if not (tooltip:IsShown() and tooltip:GetOwner() == UIParent and current) then
return
end
local function line(label, value, color)
local r, g, b = 1, 1, 1
if color then
r, g, b = color[1], color[2], color[3]
end
tooltip:AddDoubleLine(label, value, 1, 1, 1, r, g, b)
end
GameTooltip_AddBlankLineToTooltip(tooltip)
line(L.XPBARTEXT_TIP_LEFT, amount(max - current, max))
local rested = readRested()
if rested then
line(L.XPBARTEXT_TIP_RESTED, amount(rested, max), RESTED_COLOR)
end
if readyXP > 0 then
line(L.XPBARTEXT_TIP_READY, amount(readyXP, max), READY_COLOR)
end
if allXP > readyXP then
line(L.XPBARTEXT_TIP_ALL, amount(allXP, max))
end
local rate = xpPerHour()
if rate then
line(L.XPBARTEXT_TIP_RATE, number(floor(rate)))
line(L.XPBARTEXT_TIP_TIME, ns.Text.Clock(timeToLevel(current, max, rate)))
end
local twink = twinkState()
if twink then
line(L.XPBARTEXT_TIP_TWINK_CAP, tostring(twink.cap))
if twink.state == "CAP" then
line(L.XPBARTEXT_TIP_TWINK_BUFFER, number(twink.remaining), twinkColor(twink))
if readyXP > 0 then
line(L.XPBARTEXT_TIP_TWINK_QUESTS, number(readyXP),
readyXP >= twink.remaining and TWINK_DANGER or TWINK_WARN)
end
elseif twink.state == "OVER" then
line(L.XPBARTEXT_TIP_TWINK_CAP, format(L.XPBARTEXT_TWINK_OVER, twink.cap), TWINK_DANGER)
end
end
tooltip:Show()
end
local function barText(current, max)
if not current then
return nil
end
local text = module.db.showMax and format(L.XPBARTEXT_XP, number(current), number(max))
or format(L.XPBARTEXT_XP_NOMAX, number(current))
if module.db.percent then
text = format(L.XPBARTEXT_WITH_PERCENT, text, floor(current / max * 100))
end
text = colored(XP_COLOR, text)
local rested = module.db.rested and readRested()
if rested then
text = text .. "    " .. colored(RESTED_COLOR, format(L.XPBARTEXT_RESTED_TEXT, amount(rested, max)))
end
if module.db.quests ~= "off" and questXP > 0 then
local quests = format(L.XPBARTEXT_QUESTS_TEXT, amount(questXP, max))
if module.db.questColor and current + questXP >= max then
quests = ns.Colors.Text(GREEN_FONT_COLOR, quests)
else
quests = colored(READY_COLOR, quests)
end
text = text .. "    " .. quests
end
local rate = module.db.rate and xpPerHour()
if rate then
text = text .. "    " .. format(L.XPBARTEXT_RATE_TEXT, number(floor(rate)),
ns.Text.Clock(timeToLevel(current, max, rate)))
end
local twink = twinkState()
if twink then
local part
if twink.state == "CAP" then
part = format(L.XPBARTEXT_TWINK_BUFFER, twink.cap, number(twink.remaining))
local color = twinkColor(twink)
if color then
part = ns.Colors.Text(CreateColor(color[1], color[2], color[3]), part)
end
elseif twink.state == "OVER" then
part = ns.Colors.Text(RED_FONT_COLOR, format(L.XPBARTEXT_TWINK_OVER, twink.cap))
else
part = format(L.XPBARTEXT_TWINK_CAP, twink.cap)
end
text = text .. "    " .. part
end
return text
end
local tinted = setmetatable({}, { __mode = "k" })
-- Quest XP Bar leaves the XP fill to this tint while it shows.
function module.TwinkTinted(bar)
return tinted[bar] or false
end
local function tint(bar)
local texture = bar.StatusBar and bar.StatusBar:GetStatusBarTexture()
if not texture then
return
end
local color = module.enabled and module.db.twinkColor and twinkColor(twinkState())
if color then
texture:SetDesaturated(true)
texture:SetVertexColor(color[1], color[2], color[3])
tinted[bar] = true
elseif tinted[bar] then
texture:SetDesaturated(false)
texture:SetVertexColor(1, 1, 1)
tinted[bar] = nil
local questBar = ns.modules.QuestXPBar
if questBar and questBar.enabled and questBar.Recolor then
questBar.Recolor(bar)
end
end
end
local function updateFill(bar, current, max)
local fill = fills[bar]
local xpFill = bar.StatusBar:GetStatusBarTexture()
local separate = ns.modules.QuestXPBar
if separate and separate.enabled then
fill:Hide()
return
end
if not (module.enabled and module.db.questBar and readyXP > 0 and xpFill and current
and current < max and not (IsXPUserDisabled and IsXPUserDisabled())) then
fill:Hide()
return
end
local width = bar.StatusBar:GetWidth()
-- After the rested XP (Blizzard's fill from your XP on), at full height, cut off at the bar's end.
local start = min(current + (readRested() or 0), max)
local gain = min(readyXP, max - start)
if gain <= 0 or not ns.IsNumber(width) then
fill:Hide()
return
end
local color = QUEST_FILL_COLOR
fill:ClearAllPoints()
fill:SetPoint("TOPLEFT", bar.StatusBar, "TOPLEFT", start / max * width, 0)
fill:SetPoint("BOTTOMLEFT", bar.StatusBar, "BOTTOMLEFT", start / max * width, 0)
fill:SetWidth(gain / max * width)
fill:SetTexCoord(start / max, (start + gain) / max, 0, 1)
fill:SetVertexColor(color[1], color[2], color[3])
fill:Show()
end
local function update(bar)
local ours = texts[bar]
if not ours then
return
end
local current, max = readXP()
updateFill(bar, current, max)
tint(bar)
local text = module.enabled and barText(current, max)
if not text then
ours:Hide()
bar.OverlayFrame:Show()
return
end
bar.OverlayFrame:Hide()
ns.StatusBars.Style(ours, module.db)
ours:SetText(text)
ours:SetShown(module.db.always or (bar.ShouldBarTextBeDisplayed
and bar:ShouldBarTextBeDisplayed()) or false)
end
local function updateAll()
for _, bar in ipairs(bars) do
update(bar)
end
end
local function refreshQuests()
countQuestXP()
updateAll()
end
local refreshSoon = ns.Frames.Coalesce(refreshQuests, nil, module)
local rateTimer = ns.Frames.Timer(module)
local function tickRate()
if module.db.rate then
updateAll()
rateTimer:Start(60, tickRate)
else
rateTimer:Cancel()
end
end
local function onResized(statusBar)
update(statusBar:GetParent())
end
local function newFill(bar)
local frame = CreateFrame("Frame", nil, bar)
frame:SetAllPoints(bar.StatusBar)
frame:SetFrameLevel(bar.StatusBar:GetFrameLevel() + 1)
local fill = frame:CreateTexture(nil, "ARTWORK")
if ns.Frames.HasAtlas(QUEST_FILL) then
fill:SetAtlas(QUEST_FILL)
fill:SetDesaturated(true)
else
fill:SetColorTexture(1, 1, 1)
end
fill:Hide()
return fill
end
local function hasStatusBar(bar)
return bar.StatusBar
end
local function addFill(bar)
fills[bar] = newFill(bar)
end
local function setUp()
if not module.enabled then
return
end
local found, made = ns.StatusBars.Texts("Experience", hasStatusBar, addFill)
if not found then
return
end
bars, texts = found, made
for _, bar in ipairs(bars) do
module:Hook(bar, "UpdateCurrentText", update)
module:Hook(bar, "UpdateTextVisibility", update)
module:HookScript(bar.StatusBar, "OnSizeChanged", onResized)
module:Hook(bar.ExhaustionTick, "ExhaustionToolTipText", addTooltip)
end
refreshQuests()
ns.StatusBars.Refresh()
end
function module:OnEnable()
ns.AddOns.WhenLoaded(ADDON, setUp)
last = {}
trackXP()
self:On("PLAYER_XP_UPDATE", function()
trackXP()
updateAll()
end)
self:On("UPDATE_EXHAUSTION", updateAll)
self:On("PLAYER_LEVEL_UP", updateAll)
self:On("PLAYER_ENTERING_WORLD", refreshQuests)
self:On("QUEST_LOG_UPDATE", refreshSoon)
tickRate()
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, setUp)
for _, bar in ipairs(bars) do
texts[bar]:Hide()
fills[bar]:Hide()
tint(bar)
bar.OverlayFrame:Show()
end
ns.StatusBars.Refresh()
end
function module:OnOptionChanged(key)
if key == "rate" then
tickRate()
end
ns.StatusBars.Refresh()
refreshQuests()
end
