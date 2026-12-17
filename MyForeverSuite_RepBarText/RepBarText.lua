local _, ns = ...
local ipairs, floor, format, wipe = ipairs, math.floor, string.format, wipe
local GetTime, GameTooltip = GetTime, GameTooltip
local C_Reputation, C_GossipInfo = C_Reputation, C_GossipInfo
local L = ns.L
local isNumber = ns.IsNumber
local module = ns.NewModule("RepBarText", L.REPBARTEXT_DESC, {
enabled = false,
always = true,
percent = true,
standing = true,
rate = false,
tooltip = true,
autoWatch = false,
solid = false,
showMax = true,
short = false,
textSize = 100,
hide = "off",
twinkGoal = true,
})
module.title = L.REPBARTEXT_TITLE
module.category = "character"
module.presets = { developer = { options = { solid = true } } }
module.added = "1.8.0"
module.options = {
{ key = "always", name = L.REPBARTEXT_ALWAYS, description = L.REPBARTEXT_ALWAYS_DESC },
{ key = "percent", name = L.REPBARTEXT_PERCENT, description = L.REPBARTEXT_PERCENT_DESC },
{ key = "standing", name = L.REPBARTEXT_STANDING, description = L.REPBARTEXT_STANDING_DESC },
{ key = "rate", name = L.REPBARTEXT_RATE, description = L.REPBARTEXT_RATE_DESC },
{ key = "tooltip", name = L.REPBARTEXT_TOOLTIP, description = L.REPBARTEXT_TOOLTIP_DESC },
{ key = "showMax", name = L.STATUSBARS_SHOW_MAX, description = L.STATUSBARS_SHOW_MAX_DESC },
ns.StatusBars.ShortOption(),
ns.StatusBars.SizeOption(),
ns.StatusBars.SolidOption(),
ns.StatusBars.HideOption(),
{ key = "autoWatch", name = L.REPBARTEXT_AUTO_WATCH, description = L.REPBARTEXT_AUTO_WATCH_DESC },
{ key = "twinkGoal", name = L.REPBARTEXT_TWINK, description = L.REPBARTEXT_TWINK_DESC },
}
ns.StatusBars.Solid(module, "Reputation")
ns.StatusBars.Hider(module, "Reputation")
local function number(n)
return ns.StatusBars.Number(module.db, n)
end
local STANDING_INDEX = {
Hated = 1, Hostile = 2, Unfriendly = 3, Neutral = 4,
Friendly = 5, Honored = 6, Revered = 7, Exalted = 8,
}
-- ForeverTwink's reputation goal for a faction: goal, reaction needed.
local function twinkGoal(name)
local ft = _G.ForeverTwink
if not (module.db.twinkGoal and type(ft) == "table" and type(ft.PvP) == "table"
and type(ft.PvP.RepGoalFor) == "function") then
return nil
end
local ok, goal = pcall(ft.PvP.RepGoalFor, name)
local need = ok and type(goal) == "table" and STANDING_INDEX[goal.need]
if need then
return goal, need
end
end
local ADDON = "Blizzard_StatusTrackingBar"
local EXALTED = 8
local RATE_AFTER = 60
local bars, texts = {}, {}
local function standingName(reaction)
local key = "FACTION_STANDING_LABEL" .. reaction
return GetText and GetText(key, UnitSex("player")) or _G[key]
end
local function special(id)
if C_Reputation.IsFactionParagonForCurrentPlayer and C_Reputation.IsFactionParagonForCurrentPlayer(id) then
return true
end
if C_Reputation.IsMajorFaction and C_Reputation.IsMajorFaction(id) then
return true
end
local friend = C_GossipInfo and C_GossipInfo.GetFriendshipReputation
and C_GossipInfo.GetFriendshipReputation(id)
local friendID = friend and friend.friendshipFactionID
return isNumber(friendID) and friendID > 0
end
local function read()
local data = C_Reputation and C_Reputation.GetWatchedFactionData
and C_Reputation.GetWatchedFactionData()
if not data then
return nil
end
local id, reaction = data.factionID, data.reaction
local low, high, total = data.currentReactionThreshold, data.nextReactionThreshold, data.currentStanding
if not (isNumber(id) and id ~= 0 and ns.IsText(data.name, true) and isNumber(reaction)
and isNumber(low) and isNumber(high) and isNumber(total)) or special(id) then
return nil
end
return {
id = id, name = data.name, reaction = reaction, total = total,
value = total - low, max = high - low,
capped = reaction >= EXALTED or high <= low,
}
end
local function amount(n, max)
if module.db.percent and max > 0 then
return format(L.REPBARTEXT_AMOUNT, number(n), floor(n / max * 100))
end
return number(n)
end
local session = {}
local function note(id, total)
if not session[id] then
session[id] = { start = GetTime(), first = total }
end
end
local function pace(info)
local seen = session[info.id]
if not seen then
return 0, nil
end
local gained = info.total - seen.first
local elapsed = GetTime() - seen.start
if elapsed < RATE_AFTER or gained <= 0 then
return gained, nil
end
return gained, gained / elapsed * 3600
end
local known = {}
local function gainedWith()
if not (C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex) then
return nil
end
local best, bestGain
for index = 1, (C_Reputation.GetNumFactions()) do
local data = C_Reputation.GetFactionDataByIndex(index)
local id, total = data and data.factionID, data and data.currentStanding
if isNumber(id) and id ~= 0 and isNumber(total) and (not data.isHeader or data.isHeaderWithRep) then
local old = known[id]
known[id] = total
if old and total > old then
note(id, old)
if not bestGain or total - old > bestGain then
best, bestGain = id, total - old
end
end
end
end
return best
end
local function barText(info)
if not info then
return nil
end
local db = module.db
local text = info.name
local standing = db.standing and standingName(info.reaction)
if standing then
text = format(L.REPBARTEXT_NAME_STANDING, text, standing)
end
local goal, need = twinkGoal(info.name)
local suffix = ""
if goal and info.reaction < need then
local label = standingName(need) or goal.need
suffix = "    " .. ns.Colors.Text(ORANGE_FONT_COLOR or RED_FONT_COLOR, format(L.REPBARTEXT_TWINK_TEXT, label))
end
if info.capped then
return text .. suffix
end
text = db.showMax and format(L.REPBARTEXT_REP, text, number(info.value), number(info.max))
or format(L.REPBARTEXT_REP_NOMAX, text, number(info.value))
if db.percent then
text = format(L.REPBARTEXT_WITH_PERCENT, text, floor(info.value / info.max * 100))
end
local _, rate = pace(info)
local nextName = db.rate and rate and standingName(info.reaction + 1)
if nextName then
text = text .. "    " .. format(L.REPBARTEXT_RATE_TEXT, number(floor(rate)),
ns.Text.Clock((info.max - info.value) / rate * 3600), nextName)
end
return text .. suffix
end
local function showTooltip(bar)
local info = module.db.tooltip and read()
if not info then
return
end
GameTooltip_SetDefaultAnchor(GameTooltip, bar)
GameTooltip:SetText(info.name, 1, 1, 1)
local function line(label, value)
GameTooltip:AddDoubleLine(label, value, 1, 1, 1, 1, 1, 1)
end
local standing = standingName(info.reaction)
if standing then
line(L.REPBARTEXT_TIP_STANDING, standing)
end
local nextName = not info.capped and standingName(info.reaction + 1)
if nextName then
line(format(L.REPBARTEXT_TIP_LEFT, nextName), amount(info.max - info.value, info.max))
end
local gained, rate = pace(info)
if gained ~= 0 then
local sign = gained > 0 and "+" or "-"
line(L.REPBARTEXT_TIP_SESSION, sign .. number(gained > 0 and gained or -gained))
end
if rate then
line(L.REPBARTEXT_TIP_RATE, number(floor(rate)))
if nextName then
line(format(L.REPBARTEXT_TIP_TIME, nextName),
ns.Text.Clock((info.max - info.value) / rate * 3600))
end
end
local goal, need = twinkGoal(info.name)
if goal then
GameTooltip_AddBlankLineToTooltip(GameTooltip)
local done = info.reaction >= need
local color = done and GREEN_FONT_COLOR or ORANGE_FONT_COLOR or RED_FONT_COLOR
GameTooltip:AddDoubleLine(L.REPBARTEXT_TIP_TWINK, standingName(need) or goal.need,
1, 0.82, 0, color.r, color.g, color.b)
if ns.IsText(goal.items, true) then
GameTooltip:AddLine(goal.items, 0.8, 0.8, 0.8, true)
end
end
GameTooltip:Show()
end
local function hideTooltip(bar)
if GameTooltip:GetOwner() == bar then
GameTooltip:Hide()
end
end
local function update(bar)
local ours = texts[bar]
if not ours then
return
end
local info = module.enabled and read()
local text = barText(info)
if not text then
ours:Hide()
bar.OverlayFrame:Show()
return
end
note(info.id, info.total)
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
local function onFaction()
local id = module.db.autoWatch and gainedWith()
if id and C_Reputation.SetWatchedFactionByID then
local watched = C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
if not (watched and watched.factionID == id) then
C_Reputation.SetWatchedFactionByID(id)
end
end
updateAll()
end
local onFactionSoon = ns.Frames.Coalesce(onFaction, nil, module)
local rateTimer = ns.Frames.Timer(module)
local function tickRate()
if module.db.rate then
updateAll()
rateTimer:Start(60, tickRate)
else
rateTimer:Cancel()
end
end
local function setUp()
if not module.enabled then
return
end
local found, made = ns.StatusBars.Texts("Reputation")
if not found then
return
end
bars, texts = found, made
for _, bar in ipairs(bars) do
module:Hook(bar, "Update", update)
module:Hook(bar, "UpdateCurrentText", update)
module:Hook(bar, "UpdateTextVisibility", update)
module:HookScript(bar, "OnEnter", showTooltip)
module:HookScript(bar, "OnLeave", hideTooltip)
end
updateAll()
ns.StatusBars.Refresh()
end
function module:OnEnable()
ns.AddOns.WhenLoaded(ADDON, setUp)
wipe(session)
wipe(known)
gainedWith()
self:On("UPDATE_FACTION", onFactionSoon)
self:On("PLAYER_ENTERING_WORLD", onFactionSoon)
tickRate()
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, setUp)
for _, bar in ipairs(bars) do
texts[bar]:Hide()
bar.OverlayFrame:Show()
end
ns.StatusBars.Refresh()
end
function module:OnOptionChanged(key)
if key == "rate" then
tickRate()
elseif key == "autoWatch" then
wipe(known)
gainedWith()
end
ns.StatusBars.Refresh()
updateAll()
end
