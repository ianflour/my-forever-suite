local _, ns = ...
local ipairs, format, tonumber, type = ipairs, string.format, tonumber, type
local concat = table.concat
local C_Timer, C_Item = C_Timer, C_Item
local Screenshot, InCombatLockdown, UIParent = Screenshot, InCombatLockdown, UIParent
local CreateFrame, GetBindingKey = CreateFrame, GetBindingKey
local SetOverrideBindingClick, ClearOverrideBindings = SetOverrideBindingClick, ClearOverrideBindings
local GetNumTitles, IsTitleKnown, GetTime = GetNumTitles, IsTitleKnown, GetTime
local RequestTimePlayed = RequestTimePlayed
local L = ns.L
local readable = ns.IsReadable
local module = ns.NewModule("AutoScreenshot", L.AUTOSCREENSHOT_DESC, {
enabled = false,
levelUp = true,
achievement = true,
loot = false,
lootQuality = "4",
bossKill = true,
reputation = false,
pvpRank = false,
title = false,
battleground = false,
death = false,
hideUI = false,
playedTime = false,
hideOwn = false,
noHDR = false,
chat = true,
saved = {},
})
ns.CVars.Track(module)
module.title = L.AUTOSCREENSHOT_TITLE
module.category = "automation"
module.quickToggle = "other"
local GENERAL, EVENTS = L.AUTOSCREENSHOT_SECTION_GENERAL, L.AUTOSCREENSHOT_SECTION_EVENTS
module.options = {
{ key = "hideUI", name = L.AUTOSCREENSHOT_HIDE_UI, description = L.AUTOSCREENSHOT_HIDE_UI_DESC,
section = GENERAL },
{ key = "hideOwn", name = L.AUTOSCREENSHOT_HIDE_OWN, description = L.AUTOSCREENSHOT_HIDE_OWN_DESC,
section = GENERAL, requires = "hideUI", added = "0.8.0" },
{ key = "noHDR", name = L.AUTOSCREENSHOT_NO_HDR, description = L.AUTOSCREENSHOT_NO_HDR_DESC,
section = GENERAL, added = "1.8.0" },
ns.ChatOption(L.AUTOSCREENSHOT_CHAT_DESC, GENERAL),
{ key = "levelUp", name = L.AUTOSCREENSHOT_LEVEL_UP, description = L.AUTOSCREENSHOT_LEVEL_UP_DESC,
section = EVENTS },
{ key = "playedTime", name = L.AUTOSCREENSHOT_PLAYED_TIME,
description = L.AUTOSCREENSHOT_PLAYED_TIME_DESC, section = EVENTS, requires = "levelUp",
added = "0.8.0" },
{ key = "achievement", name = L.AUTOSCREENSHOT_ACHIEVEMENT,
description = L.AUTOSCREENSHOT_ACHIEVEMENT_DESC, section = EVENTS },
{ key = "loot", name = L.AUTOSCREENSHOT_LOOT, description = L.AUTOSCREENSHOT_LOOT_DESC,
section = EVENTS },
{
key = "lootQuality",
name = L.AUTOSCREENSHOT_LOOT_QUALITY,
description = L.AUTOSCREENSHOT_LOOT_QUALITY_DESC,
section = EVENTS,
requires = "loot",
choices = {
{ "3", L.AUTOSCREENSHOT_QUALITY_RARE },
{ "4", L.AUTOSCREENSHOT_QUALITY_EPIC },
{ "5", L.AUTOSCREENSHOT_QUALITY_LEGENDARY },
},
},
{ key = "bossKill", name = L.AUTOSCREENSHOT_BOSS_KILL, description = L.AUTOSCREENSHOT_BOSS_KILL_DESC,
section = EVENTS },
{ key = "reputation", name = L.AUTOSCREENSHOT_REPUTATION,
description = L.AUTOSCREENSHOT_REPUTATION_DESC, section = EVENTS },
{ key = "pvpRank", name = L.AUTOSCREENSHOT_PVP_RANK, description = L.AUTOSCREENSHOT_PVP_RANK_DESC,
section = EVENTS },
{ key = "title", name = L.AUTOSCREENSHOT_NEW_TITLE, description = L.AUTOSCREENSHOT_NEW_TITLE_DESC,
section = EVENTS },
{ key = "battleground", name = L.AUTOSCREENSHOT_BATTLEGROUND,
description = L.AUTOSCREENSHOT_BATTLEGROUND_DESC, section = EVENTS },
{ key = "death", name = L.AUTOSCREENSHOT_DEATH, description = L.AUTOSCREENSHOT_DEATH_DESC,
section = EVENTS },
}
local DELAY = 1
local HIDE_WAIT = 0.1
local UI_BACK = 3
local HDR = "HDROutput"
local HDR_WAIT = 0.5
local PVP_RANK_FACTION = 2800
local timer = ns.Frames.Timer(module)
local reason
local hidden = false
local busy = false
local fallback = ns.Frames.Timer(module)
local showUI, onShot
local function finish()
module:Off("SCREENSHOT_SUCCEEDED", onShot)
module:Off("SCREENSHOT_FAILED", onShot)
fallback:Cancel()
busy = false
showUI()
ns.CVars.Restore(module.db.saved, HDR)
end
function onShot(event)
finish()
if event == "SCREENSHOT_SUCCEEDED" and reason then
module:Print(format(L.AUTOSCREENSHOT_TAKEN, reason))
end
end
function showUI()
if not hidden then
return
end
if InCombatLockdown() then
ns.AfterCombat(showUI)
return
end
hidden = false
module:Off("PLAYER_REGEN_DISABLED", showUI)
UIParent:SetAlpha(1)
end
local function take(why)
if busy then
return
end
busy = true
reason = why
module:On("SCREENSHOT_SUCCEEDED", onShot)
module:On("SCREENSHOT_FAILED", onShot)
fallback:Start(UI_BACK, finish)
local wait
if module.db.hideUI and not InCombatLockdown() and UIParent:IsShown() then
hidden = true
module:On("PLAYER_REGEN_DISABLED", showUI)
UIParent:SetAlpha(0)
wait = HIDE_WAIT
end
if module.db.noHDR and not InCombatLockdown() and ns.CVars.IsOn(HDR) then
ns.CVars.Set(module.db.saved, HDR, "0")
wait = HDR_WAIT
end
if wait then
C_Timer.After(wait, function()
if module.enabled then
Screenshot()
end
end)
else
Screenshot()
end
end
local function request(why)
if timer:IsPending() or not module.enabled then
return
end
timer:Start(DELAY, function()
take(why)
end)
end
local BUTTON_NAME = "MyForeverSuiteScreenshotButton"
local button
local boundKeys = ""
local bindPending = false
local function bindKeys()
if InCombatLockdown() then
if not bindPending then
bindPending = true
ns.AfterCombat(function()
bindPending = false
bindKeys()
end)
end
return
end
local keys = {}
if module.enabled and module.db.hideUI and module.db.hideOwn then
keys = { GetBindingKey("SCREENSHOT") }
end
local list = concat(keys, " ")
if list == boundKeys then
return
end
boundKeys = list
if button then
ClearOverrideBindings(button)
end
if #keys == 0 then
return
end
if not button then
button = CreateFrame("Button", BUTTON_NAME)
button:SetScript("OnClick", function()
take(nil)
end)
end
for _, key in ipairs(keys) do
SetOverrideBindingClick(button, false, key, BUTTON_NAME)
end
end
local function toPattern(text)
if type(text) ~= "string" then
return nil
end
return "^" .. ns.Text.FormatPattern(text, true) .. "$"
end
local lootPatterns
local function getLootPatterns()
if not lootPatterns then
lootPatterns = {}
for _, text in ipairs({ LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_SELF,
LOOT_ITEM_PUSHED_SELF_MULTIPLE, LOOT_ITEM_PUSHED_SELF }) do
lootPatterns[#lootPatterns + 1] = toPattern(text)
end
end
return lootPatterns
end
local standingPattern
local lowStandings
local function getStanding()
if standingPattern == nil then
standingPattern = toPattern(FACTION_STANDING_CHANGED) or false
lowStandings = {}
for i = 1, 4 do
for _, text in ipairs({ _G["FACTION_STANDING_LABEL" .. i],
_G["FACTION_STANDING_LABEL" .. i .. "_FEMALE"] }) do
lowStandings[text] = true
end
end
end
return standingPattern
end
local function onLoot(_, text)
if not readable(text) or type(text) ~= "string" then
return
end
for _, pattern in ipairs(getLootPatterns()) do
local link = text:match(pattern)
if link then
local item = link:match("|H(item:[^|]+)|h")
local quality = item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(item)
if readable(quality) and quality and quality >= (tonumber(module.db.lootQuality) or 4) then
request(L.AUTOSCREENSHOT_LOOT)
end
return
end
end
end
local function onStanding(_, text)
local pattern = getStanding()
if not (pattern and ns.IsText(text)) then
return
end
local standing = text:match(pattern)
if standing and not lowStandings[standing] then
request(L.AUTOSCREENSHOT_REPUTATION)
end
end
local TITLES_SETTLE = 10
local knownTitles = 0
local countedAt = 0
local function countTitles()
local count = 0
if GetNumTitles and IsTitleKnown then
for i = 1, GetNumTitles() do
if IsTitleKnown(i) then
count = count + 1
end
end
end
return count
end
local function onTitles(_, unit)
if unit ~= nil and not (readable(unit) and unit == "player") then
return
end
local count = countTitles()
if count > knownTitles and GetTime() - countedAt > TITLES_SETTLE then
request(L.AUTOSCREENSHOT_NEW_TITLE)
end
knownTitles = count
end
module:OnWhile("levelUp", { PLAYER_LEVEL_UP = function()
request(L.AUTOSCREENSHOT_LEVEL_UP)
end })
module:OnWhile("achievement", { ACHIEVEMENT_EARNED = function(_, _, alreadyEarned)
if not (readable(alreadyEarned) and alreadyEarned) then
request(L.AUTOSCREENSHOT_ACHIEVEMENT)
end
end })
module:OnWhile("loot", { CHAT_MSG_LOOT = onLoot })
module:OnWhile("bossKill", { ENCOUNTER_END = function(_, _, _, _, _, success)
if readable(success) and success == 1 then
request(L.AUTOSCREENSHOT_BOSS_KILL)
end
end })
module:OnWhile("reputation", {
CHAT_MSG_SYSTEM = onStanding,
CHAT_MSG_COMBAT_FACTION_CHANGE = onStanding,
})
module:OnWhile("pvpRank", { MAJOR_FACTION_RENOWN_LEVEL_CHANGED = function(_, factionID, new, old)
if readable(factionID) and readable(new) and readable(old)
and factionID == PVP_RANK_FACTION and new > old then
request(L.AUTOSCREENSHOT_PVP_RANK)
end
end })
module:OnWhile("title", { KNOWN_TITLES_UPDATE = onTitles })
module:OnWhile("battleground", { PVP_MATCH_COMPLETE = function()
request(L.AUTOSCREENSHOT_BATTLEGROUND)
end })
module:OnWhile("death", { PLAYER_DEAD = function()
request(L.AUTOSCREENSHOT_DEATH)
end })
module:OnWhile(function(db)
return db.playedTime and db.levelUp
end, { PLAYER_LEVEL_UP = function()
if RequestTimePlayed then
RequestTimePlayed()
end
end })
local function syncTitles()
if module.db.title then
if countedAt == 0 then
knownTitles = countTitles()
countedAt = GetTime()
end
else
countedAt = 0
end
end
function module:OnEnable()
ns.CVars.Restore(self.db.saved, HDR)
syncTitles()
bindKeys()
self:On("UPDATE_BINDINGS", bindKeys)
end
function module:OnDisable()
finish()
countedAt = 0
bindKeys()
end
function module:OnOptionChanged()
syncTitles()
bindKeys()
end
