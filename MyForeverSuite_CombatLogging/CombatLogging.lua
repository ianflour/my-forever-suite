local _, ns = ...
local format, floor, ceil, max = string.format, math.floor, math.ceil, math.max
local CreateFrame, UIParent, C_Timer = CreateFrame, UIParent, C_Timer
local GetServerTime, GetTime = GetServerTime, GetTime
local L = ns.L
-- Starts and stops the game's combat log file (Logs\WoWCombatLog*.txt) for Warcraft Logs and
-- similar sites: by kind of content and difficulty, with Advanced Combat Logging on, a grace
-- period so a wipe's corpse run doesn't split the log, a warning at ready checks and pulls when
-- it's off, and a movable recording badge. A log you start or stop yourself is left alone.
local module = ns.NewModule("CombatLogging", L.COMBATLOGGING_DESC, {
enabled = false,
raids = true,
lfr = false,
dungeons = true,
normalDungeons = true,
pvp = false,
scenarios = false,
groupOnly = false,
advanced = true,
stopDelay = 120,
split = "off",
warn = true,
announce = false,
upload = true,
badge = true,
chat = true,
x = 0,
y = -260,
scale = 100,
state = {},
})
module.title = L.COMBATLOGGING_TITLE
module.category = "automation"
module.added = "1.12.0"
module.perCharacter = { state = true }
module.options = {
{ key = "raids", name = L.COMBATLOGGING_RAIDS, description = L.COMBATLOGGING_RAIDS_DESC },
{ key = "lfr", name = L.COMBATLOGGING_LFR, description = L.COMBATLOGGING_LFR_DESC, requires = "raids" },
{ key = "dungeons", name = L.COMBATLOGGING_DUNGEONS, description = L.COMBATLOGGING_DUNGEONS_DESC },
{
key = "normalDungeons", name = L.COMBATLOGGING_NORMAL_DUNGEONS,
description = L.COMBATLOGGING_NORMAL_DUNGEONS_DESC, requires = "dungeons",
},
{ key = "pvp", name = L.COMBATLOGGING_PVP, description = L.COMBATLOGGING_PVP_DESC },
{ key = "scenarios", name = L.COMBATLOGGING_SCENARIOS, description = L.COMBATLOGGING_SCENARIOS_DESC },
{ key = "groupOnly", name = L.COMBATLOGGING_GROUP_ONLY, description = L.COMBATLOGGING_GROUP_ONLY_DESC },
{ key = "advanced", name = L.COMBATLOGGING_ADVANCED, description = L.COMBATLOGGING_ADVANCED_DESC },
{
key = "stopDelay", name = L.COMBATLOGGING_STOP_DELAY, description = L.COMBATLOGGING_STOP_DELAY_DESC,
min = 0, max = 600, step = 30, format = function(value)
return value == 0 and L.COMBATLOGGING_RIGHT_AWAY or ns.Text.Seconds(value)
end,
},
{
key = "split", name = L.COMBATLOGGING_SPLIT, description = L.COMBATLOGGING_SPLIT_DESC,
choices = {
{ "off", L.COMBATLOGGING_SPLIT_OFF },
{ "wipes", L.COMBATLOGGING_SPLIT_WIPES },
{ "all", L.COMBATLOGGING_SPLIT_ALL },
},
},
{ key = "warn", name = L.COMBATLOGGING_WARN, description = L.COMBATLOGGING_WARN_DESC },
{ key = "announce", name = L.COMBATLOGGING_ANNOUNCE, description = L.COMBATLOGGING_ANNOUNCE_DESC },
{ key = "upload", name = L.COMBATLOGGING_UPLOAD, description = L.COMBATLOGGING_UPLOAD_DESC },
{ key = "badge", name = L.COMBATLOGGING_BADGE, description = L.COMBATLOGGING_BADGE_DESC },
ns.ChatOption(L.COMBATLOGGING_CHAT_DESC),
}
local LFR = { [7] = true, [17] = true }
local function api(name)
return _G[name]
end
local function logging()
local fn = api("LoggingCombat")
return fn and ns.IsTrue(fn()) or false
end
-- Where you are: the instance's kind ("party", "raid", "pvp", "arena", "scenario") and a key
-- that changes when you enter another instance (or another copy of it).
local function where()
local inside, kind = IsInInstance()
if not ns.IsTrue(inside) or not ns.IsText(kind) or kind == "none" then
return nil
end
local name, _, difficulty, _, _, _, _, instanceID = GetInstanceInfo()
local key = format("%s:%s:%s", tostring(instanceID), tostring(difficulty), ns.IsText(name) and name or "")
return kind, ns.IsNumber(difficulty) and difficulty or 0, key
end
local function isNormalDungeon(difficulty)
local info = api("GetDifficultyInfo")
if not info or difficulty == 0 then
return true
end
local _, _, isHeroic, isChallenge, displayHeroic, displayMythic = info(difficulty)
return not (ns.IsTrue(isHeroic) or ns.IsTrue(isChallenge) or ns.IsTrue(displayHeroic)
or ns.IsTrue(displayMythic))
end
function module.Wanted()
local db = module.db
local kind, difficulty = where()
if not kind then
return false
end
if db.groupOnly and not ns.IsTrue(IsInGroup()) then
return false
end
if kind == "raid" then
return db.raids and (db.lfr or not LFR[difficulty]) or false
elseif kind == "party" then
return db.dungeons and (db.normalDungeons or not isNormalDungeon(difficulty)) or false
elseif kind == "pvp" or kind == "arena" then
return db.pvp
elseif kind == "scenario" then
return db.scenarios
end
return false
end
local function advancedOn()
local value = GetCVar and GetCVar("advancedCombatLogging")
return value == "1"
end
local function ensureAdvanced()
if module.db.advanced and not advancedOn() and SetCVar then
ns.AfterCombat(function()
if module.enabled and not advancedOn() then
SetCVar("advancedCombatLogging", "1")
module:Print(L.COMBATLOGGING_ADVANCED_ON)
end
end)
end
end
local function duration(seconds)
return ns.Text.Clock(seconds)
end
local updateBadge
-- Tells the group the log is running: a raid warning when you may send one (raid leader or
-- assistant), otherwise plain raid, instance or party chat. Alone: nothing.
local function channel()
if not ns.IsTrue(IsInGroup()) then
return nil
end
local lead = ns.IsTrue(UnitIsGroupLeader("player")) or ns.IsTrue(UnitIsGroupAssistant("player"))
-- Raid warnings only reach a raid; in a party they'd fail, so the leader uses party chat there.
if lead and ns.IsTrue(IsInRaid()) then
return "RAID_WARNING"
end
local instance = LE_PARTY_CATEGORY_INSTANCE
if instance and ns.IsTrue(IsInGroup(instance)) and not ns.IsTrue(IsInGroup(LE_PARTY_CATEGORY_HOME)) then
return "INSTANCE_CHAT"
end
return ns.IsTrue(IsInRaid()) and "RAID" or "PARTY"
end
local function announce()
if not module.db.announce then
return
end
ns.AfterCombat(function()
local to = module.enabled and logging() and channel()
if not to then
return
end
local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
if send then
pcall(send, L.COMBATLOGGING_ANNOUNCE_TEXT, to)
end
end)
end
module.Announce = announce
module.Channel = channel
-- Turns the log on or off. `by` is "auto" or "you": only an automatic start is ever stopped
-- automatically.
local function setLogging(on, by)
local fn = api("LoggingCombat")
if not fn or logging() == on then
return
end
local state = module.db.state
fn(on)
if on then
state.ours = by == "auto" or nil
state.started = GetServerTime()
module:Print(by == "auto" and L.COMBATLOGGING_STARTED or L.COMBATLOGGING_STARTED_BY_YOU)
ensureAdvanced()
announce()
else
local length = state.started and GetServerTime() - state.started
state.ours, state.started = nil, nil
if length and length > 0 then
module:Print(format(L.COMBATLOGGING_STOPPED_AFTER, duration(length)))
else
module:Print(L.COMBATLOGGING_STOPPED)
end
if module.db.upload and length and length >= 60 then
module:Print(L.COMBATLOGGING_UPLOAD_HINT)
end
end
updateBadge()
end
local stopTimer
local function cancelStop()
if stopTimer then
stopTimer:Cancel()
stopTimer = nil
end
end
local check
local splitting = false
local function check_()
if splitting then
return
end
local state = module.db.state
local _, _, key = where()
-- You stopped it yourself here: leave it off until you're somewhere else.
if state.held and state.held ~= key then
state.held = nil
end
if logging() and not state.started then
state.started = GetServerTime()
end
if module.Wanted() then
cancelStop()
if not logging() and not state.held then
setLogging(true, "auto")
elseif logging() then
ensureAdvanced()
end
elseif state.ours and logging() and not stopTimer then
local delay = module.db.stopDelay or 0
if delay <= 0 then
setLogging(false, "auto")
else
stopTimer = C_Timer.NewTimer(delay, function()
stopTimer = nil
if module.enabled and module.db.state.ours and not module.Wanted() then
setLogging(false, "auto")
end
end)
end
elseif not logging() then
state.ours = nil
end
updateBadge()
end
check = ns.Frames.Coalesce(check_, 1, module)
-- By hand: /mfs log, the badge, or the module's action.
function module.Toggle()
if logging() then
local _, _, key = where()
module.db.state.held = key
cancelStop()
setLogging(false, "you")
else
module.db.state.held = nil
setLogging(true, "you")
end
end
-- A new file after a boss fight, to keep each file small: the game starts a new
-- WoWCombatLog-<date>_<time>.txt each time the log is turned on. Restarted a moment after the
-- fight ends, when nothing is happening, so no fight is cut in two.
local function onEncounterEnd(_, _, name, _, _, success)
local mode = module.db.split
if mode ~= "wipes" and mode ~= "all" or not logging() or splitting then
return
end
local wiped = not (ns.IsNumber(success) and success == 1)
if mode == "wipes" and not wiped then
return
end
local fn = api("LoggingCombat")
if not fn then
return
end
splitting = true
local ours = module.db.state.ours
fn(false)
C_Timer.After(1, function()
splitting = false
if not module.enabled then
return
end
fn(true)
local state = module.db.state
state.ours, state.started = ours, GetServerTime()
module:Print(format(wiped and L.COMBATLOGGING_SPLIT_WIPE_DONE or L.COMBATLOGGING_SPLIT_KILL_DONE,
ns.IsText(name) and name or L.COMBATLOGGING_SPLIT_BOSS))
updateBadge()
end)
end
module.OnEncounterEnd = onEncounterEnd
local lastWarn = 0
local function warn()
if not module.db.warn or logging() or GetTime() - lastWarn < 60 then
return
end
local kind = where()
if kind ~= "raid" and kind ~= "party" then
return
end
lastWarn = GetTime()
ns.Print(L.COMBATLOGGING_WARNING)
if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
PlaySound(SOUNDKIT.RAID_WARNING)
end
end
-- The badge: a small movable "recording" box while the log runs.
local badge
local sampling = false
-- The badge widens for long text ("Logging 1:23:45 (stopping)", other languages) but keeps
-- 130 as its smallest size; rounded up to 10 so the ticking clock doesn't make it twitch.
local BADGE_WIDTH, BADGE_HEIGHT = 130, 24
local badgeWidth = BADGE_WIDTH
local function sizeBadge()
local scale = module.db.scale / 100
badge:SetSize(badgeWidth * scale, BADGE_HEIGHT * scale)
end
local function fitBadge()
local width = max(BADGE_WIDTH, ceil((ns.Text.Width(badge.text) + 32) / 10) * 10)
if width ~= badgeWidth then
badgeWidth = width
sizeBadge()
end
end
local function newBadge()
local f = CreateFrame("Button", nil, UIParent)
f:SetSize(BADGE_WIDTH, BADGE_HEIGHT)
f:SetFrameStrata("MEDIUM")
f:SetClampedToScreen(true)
f.inner = CreateFrame("Frame", nil, f)
f.inner:SetAllPoints()
f.box = ns.Frames.StyledBox(f.inner)
f.box:SetAllPoints()
ns.Frames.StyleBox(f.box, true, 80)
f.dot = f.inner:CreateTexture(nil, "OVERLAY")
f.dot:SetSize(10, 10)
f.dot:SetPoint("LEFT", 8, 0)
f.dot:SetColorTexture(1, 0.2, 0.2, 1)
f.text = f.inner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.text:SetPoint("LEFT", f.dot, "RIGHT", 6, 0)
f.text:SetPoint("RIGHT", -6, 0)
f.text:SetJustifyH("LEFT")
f.text:SetWordWrap(false)
f:RegisterForClicks("LeftButtonUp")
f:SetScript("OnClick", function()
if not ns.EditMode.IsActive() then
module.Toggle()
end
end)
f:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
GameTooltip:SetText(L.COMBATLOGGING_TITLE)
local state = module.db.state
if logging() and state.started then
GameTooltip:AddLine(format(L.COMBATLOGGING_TIP_RUNNING, duration(GetServerTime() - state.started)), 1, 1, 1)
GameTooltip:AddLine(state.ours and L.COMBATLOGGING_TIP_AUTO or L.COMBATLOGGING_TIP_YOURS, 0.7, 0.7, 0.7, true)
end
GameTooltip:AddLine(advancedOn() and L.COMBATLOGGING_TIP_ADVANCED_ON or L.COMBATLOGGING_TIP_ADVANCED_OFF,
0.7, 0.7, 0.7, true)
if stopTimer then
GameTooltip:AddLine(L.COMBATLOGGING_TIP_STOPPING, 1, 0.82, 0, true)
end
GameTooltip:AddLine(L.COMBATLOGGING_TIP_FILE, 0.6, 0.6, 0.6, true)
GameTooltip:AddLine(logging() and L.COMBATLOGGING_TIP_CLICK_STOP or L.COMBATLOGGING_TIP_CLICK_START, 0, 1, 0)
GameTooltip:Show()
end)
f:SetScript("OnLeave", function() GameTooltip:Hide() end)
f:Hide()
return f
end
local blink = 0
function updateBadge()
if not badge then
return
end
if sampling then
badge.text:SetText(format(L.COMBATLOGGING_BADGE_TEXT, "1:23:45"))
fitBadge()
badge.dot:SetAlpha(1)
badge:Show()
return
end
local on = module.enabled and module.db.badge and logging()
if not on then
badge:Hide()
return
end
local started = module.db.state.started
local text = format(L.COMBATLOGGING_BADGE_TEXT, started and duration(GetServerTime() - started) or "")
if stopTimer then
text = text .. " |cffffd200" .. L.COMBATLOGGING_BADGE_STOPPING .. "|r"
end
badge.text:SetText(text)
fitBadge()
blink = blink + 1
badge.dot:SetAlpha(blink % 2 == 0 and 1 or 0.35)
badge:Show()
end
local ticker = ns.Frames.Watcher(module, 1, function()
-- Also notices a log you turned on or off with /combatlog.
local state = module.db.state
if splitting then
return
end
if logging() then
if not state.started then
state.started = GetServerTime()
end
elseif state.started then
state.started, state.ours = nil, nil
cancelStop()
end
updateBadge()
end)
local function place()
badge.inner:SetScale(module.db.scale / 100)
sizeBadge()
badge:ClearAllPoints()
badge:SetPoint("CENTER", UIParent, "CENTER", module.db.x, module.db.y)
end
local function sample(active)
sampling = active
updateBadge()
end
module.actions = {
ns.Slash.MacroAction(L.COMBATLOGGING_MACRO_WHAT, "Combat Log - MFS", "INV_Misc_Book_08", "/mfs log"),
{ name = L.COMBATLOGGING_TOGGLE, button = L.COMBATLOGGING_TOGGLE_BUTTON,
description = L.COMBATLOGGING_TOGGLE_DESC, fn = function() module.Toggle() end },
}
ns.AddCommand("log", "", L.COMBATLOGGING_SLASH, function() module.Toggle() end, "CombatLogging")
function module:IsAvailable()
return api("LoggingCombat") ~= nil
end
function module:OnEnable()
badge = badge or newBadge()
place()
self:On("PLAYER_ENTERING_WORLD", check)
self:On("ZONE_CHANGED_NEW_AREA", check)
self:On("GROUP_ROSTER_UPDATE", check)
self:On("PLAYER_DIFFICULTY_CHANGED", check)
self:On("READY_CHECK", warn)
if ns.HasEvent("ENCOUNTER_START") then
self:On("ENCOUNTER_START", warn)
end
if ns.HasEvent("ENCOUNTER_END") then
self:On("ENCOUNTER_END", onEncounterEnd)
end
ns.EditMode.RegisterModule(self, badge, L.COMBATLOGGING_TITLE, place, sample)
ticker:Show()
check()
end
function module:OnDisable()
ticker:Hide()
cancelStop()
local state = self.db.state
if state.ours and logging() then
setLogging(false, "auto")
end
state.ours, state.held = nil, nil
if badge then
ns.EditMode.Unregister(badge)
badge:Hide()
end
end
function module:OnOptionChanged(key)
if key == "x" or key == "y" or key == "scale" then
return
end
check()
end
