local _, ns = ...
local _G, ipairs, pairs, type, format, concat, tonumber, floor, max, pcall = _G, ipairs, pairs, type, string.format,
table.concat, tonumber, math.floor, math.max, pcall
local L = ns.L
-- For twinks. Forever has no way to stop experience, so this guards every source it can see: it asks
-- before a quest turn-in at your cap, alerts on any experience gained there, warns on monsters that
-- would give experience, flags XP items and buffs, and warns as the bar fills. It records your
-- battleground wins and losses for the Rank Point estimate, keeps a roster of your twinks, and opens a
-- guide (Window.lua) with gear for every bracket, talents, enchants, consumables, Legacy, PvP and
-- preparation. Logic and data first written for the ForeverTwink addon (MIT License, Copyright (c) 2026
-- ForeverTwink contributors, see LICENSE-ForeverTwink.txt).
local module = ns.NewModule("TwinkHelper", L.TWINKHELPER_DESC, {
enabled = false,
cap = "auto",
quests = true,
questNote = true,
gain = true,
targets = true,
fill = 75,
itemWarn = true,
buffs = true,
tooltip = true,
pvpTrack = true,
pvpAnnounce = true,
roster = true,
window = {},
-- This character's: [source:bracket] = build name; the window's picks; battleground record; XP log;
-- the gear the roster counts; reputation goals.
build = {},
view = {},
pvp = {},
xpLog = {},
gearCache = {},
repGoals = {},
-- Every character: [name-realm] = what the Roster tab shows.
twinks = {},
-- This character's ForeverTwink data was copied in once.
importedFT = false,
})
module.perCharacter = { cap = true, build = true, view = true, pvp = true, xpLog = true, gearCache = true,
repGoals = true, roster = true, importedFT = true }
module.title = L.TWINKHELPER_TITLE
module.category = "character"
module.added = "1.12.0"
module.options = {
{ key = "cap", name = L.TWINKHELPER_CAP, description = L.TWINKHELPER_CAP_DESC, choices = {
{ "auto", L.TWINKHELPER_CAP_AUTO }, { "19", "19" }, { "20", L.TWINKHELPER_CAP_SUMMONER }, { "29", "29" }, { "39", "39" }, { "49", "49" }, { "59", "59" },
{ "off", L.TWINKHELPER_CAP_OFF },
} },
{ key = "quests", name = L.TWINKHELPER_QUESTS, description = L.TWINKHELPER_QUESTS_DESC,
section = L.TWINKHELPER_SECTION_GUARD },
{ key = "questNote", name = L.TWINKHELPER_QUEST_NOTE, description = L.TWINKHELPER_QUEST_NOTE_DESC, added = "1.18.0" },
{ key = "gain", name = L.TWINKHELPER_GAIN, description = L.TWINKHELPER_GAIN_DESC, added = "1.18.0" },
{ key = "targets", name = L.TWINKHELPER_TARGETS, description = L.TWINKHELPER_TARGETS_DESC, added = "1.18.0" },
{ key = "fill", name = L.TWINKHELPER_FILL, description = L.TWINKHELPER_FILL_DESC, min = 0, max = 95, step = 5,
format = "%d%%" },
{ key = "itemWarn", name = L.TWINKHELPER_ITEM_WARN, description = L.TWINKHELPER_ITEM_WARN_DESC, added = "1.18.0" },
{ key = "buffs", name = L.TWINKHELPER_BUFFS, description = L.TWINKHELPER_BUFFS_DESC, added = "1.18.0" },
{ key = "tooltip", name = L.TWINKHELPER_TOOLTIP, description = L.TWINKHELPER_TOOLTIP_DESC },
{ key = "pvpTrack", name = L.TWINKHELPER_PVP_TRACK, description = L.TWINKHELPER_PVP_TRACK_DESC,
section = L.TWINKHELPER_SECTION_PVP, added = "1.18.0" },
{ key = "pvpAnnounce", name = L.TWINKHELPER_PVP_ANNOUNCE, description = L.TWINKHELPER_PVP_ANNOUNCE_DESC,
requires = "pvpTrack", added = "1.18.0" },
{ key = "roster", name = L.TWINKHELPER_ROSTER, description = L.TWINKHELPER_ROSTER_DESC, added = "1.18.0" },
}
module.internal = { D = {} }
local internal = module.internal
local D = internal.D

local function safe(v)
if v == nil or not ns.IsReadable(v) then
return nil
end
return v
end
internal.safe = safe

-- Brackets and your cap: the one picked, or the bracket you're in (the next cap at or above your level).
function internal.BracketInfo(cap)
for _, b in ipairs(D.Brackets) do
if b.cap == cap then
return b
end
end
end
function internal.BracketCap(level)
for _, b in ipairs(D.Brackets) do
if level <= b.cap then
return b.cap
end
end
end
function internal.Cap(level)
local db = module.db
if db.cap == "off" then
return nil
end
local picked = tonumber(db.cap)
if picked then
return picked
end
level = level or _G.UnitLevel("player")
if not ns.IsNumber(level) then
return nil
end
return internal.BracketCap(level)
end
-- Your experience against your cap: nil when there's no cap. state: LEVELING, CAP or OVER.
function internal.XPState()
local level = _G.UnitLevel("player")
local cap = internal.Cap(level)
if not (cap and ns.IsNumber(level)) then
return nil
end
local xp, most = _G.UnitXP("player"), _G.UnitXPMax("player")
if not (ns.IsNumber(xp) and ns.IsNumber(most)) then
return nil
end
local s = { level = level, cap = cap, xp = xp, max = most, remaining = max(0, most - xp), guard = true,
fill = most > 0 and xp / most or 0 }
s.state = level > cap and "OVER" or level == cap and "CAP" or "LEVELING"
return s
end
-- For XP Bar Text: your cap state while Twink Helper is on.
function module.XPState()
if module.enabled then
return internal.XPState()
end
end
function internal.AtCap()
local s = internal.XPState()
return s and s.level >= s.cap or false
end
-- Would gaining `gain` experience take you past the cap?
function internal.WouldPass(gain, level, xp, most, cap)
if not (cap and ns.IsNumber(gain) and gain > 0) then
return false
end
return level >= cap and xp + gain >= most
end
-- The highest level of monster that's gray (no experience) to you.
function internal.GrayLevel(level)
if level <= 5 then
return 0
elseif level <= 39 then
return level - 5 - floor(level / 10)
elseif level <= 59 then
return level - 1 - floor(level / 5)
end
return level - 9
end
local function number(n)
return _G.BreakUpLargeNumbers and _G.BreakUpLargeNumbers(n) or tostring(n)
end
internal.number = number

local function warn(text, loud)
module:Print("|cffff4040" .. text .. "|r")
if not loud then
return
end
local notice = _G.RaidNotice_AddMessage
if notice and _G.RaidWarningFrame then
notice(_G.RaidWarningFrame, text, _G.ChatTypeInfo and _G.ChatTypeInfo.RAID_WARNING or { r = 1, g = 0.2, b = 0.2 })
end
if _G.PlaySound and _G.SOUNDKIT then
_G.PlaySound(_G.SOUNDKIT.RAID_WARNING or 8959, "Master")
end
end
internal.warn = warn

-- Experience: the log of gains, the alert at your cap, and the warning as the bar fills.
local lastXP, lastLevel, lastSource, warnedAt
local function logGain(amount)
local log = module.db.xpLog
table.insert(log, 1, { t = _G.time(), xp = amount, level = _G.UnitLevel("player"), src = lastSource })
while #log > 25 do
table.remove(log)
end
end
function internal.OnXP()
local s = internal.XPState()
if not s then
return
end
if lastLevel == s.level and lastXP and s.xp > lastXP then
logGain(s.xp - lastXP)
if module.db.gain and s.level >= s.cap then
warn(format(L.TWINKHELPER_GAIN_WARN, s.xp - lastXP, s.remaining, s.level + 1), true)
end
end
lastSource, lastXP, lastLevel = nil, s.xp, s.level
local db = module.db
if db.fill > 0 and s.state == "CAP" then
local share = floor(s.fill * 100)
if share >= db.fill and (not warnedAt or share >= warnedAt + 5) then
warnedAt = share
warn(format(L.TWINKHELPER_FILL_WARN, share, s.cap))
end
elseif s.state ~= "CAP" then
warnedAt = nil
end
internal.Changed()
end
local function onLevelUp(_, level)
local cap = internal.Cap(level)
lastLevel, warnedAt = level, nil
if cap and module.db.gain then
if level > cap then
warn(format(L.TWINKHELPER_OVER, level, cap), true)
elseif level == cap then
warn(format(L.TWINKHELPER_REACHED, cap), true)
end
end
internal.Changed()
end
local function onSystem(_, text)
text = safe(text)
if type(text) == "string" and text:lower():find("discovered", 1, true) then
lastSource = L.TWINKHELPER_EXPLORATION
end
end

-- Quests: ask before a turn-in that gives experience at your cap, and show the reward near it.
local bypass
local function rewardXP()
return safe(_G.GetRewardXP and _G.GetRewardXP()) or 0
end
function internal.NeedsAsking()
if bypass or not module.db.quests then
return false
end
local s = internal.XPState()
local xp = rewardXP()
if not s or xp <= 0 or s.level < s.cap then
return false
end
return true, xp, s
end
local hookedButton, originalClick
local function onCompleteClick(button, ...)
local ask, xp, s = internal.NeedsAsking()
if not ask then
return originalClick(button, ...)
end
local after = s.xp + xp
local detail = after >= s.max and format(L.TWINKHELPER_ASK_DING, s.cap, s.level + 1)
or format(L.TWINKHELPER_ASK_LEFT, s.cap, number(s.max - after))
local args = { ... }
ns.Confirm("MFS_TWINK_QUEST", format(L.TWINKHELPER_ASK, number(xp), detail), function()
bypass = true
pcall(originalClick, button, _G.unpack(args))
bypass = false
end)
end
local function hookComplete()
local button = _G.QuestFrameCompleteQuestButton
if hookedButton or not button then
return
end
originalClick = button:GetScript("OnClick")
if not originalClick then
return
end
hookedButton = button
button:SetScript("OnClick", onCompleteClick)
end
local function unhookComplete()
if hookedButton and originalClick then
hookedButton:SetScript("OnClick", originalClick)
end
hookedButton, originalClick = nil, nil
end
local note
local function updateNote()
local frame = _G.QuestFrame
if not frame then
return
end
if not note then
note = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
note:SetPoint("BOTTOM", frame, "BOTTOM", 0, 32)
note:SetWidth(300)
end
local xp, s = rewardXP(), internal.XPState()
if module.db.questNote and s and xp > 0 and s.level >= s.cap - 1 then
local danger = s.level >= s.cap or xp >= s.remaining
note:SetText((danger and "|cffff2020" or "|cffffd100") .. format(L.TWINKHELPER_NOTE_TEXT, xp, s.remaining) .. "|r")
note:Show()
else
note:Hide()
end
end
local function onQuestShown()
hookComplete()
updateNote()
end
local function onQuestDone()
if note then
note:Hide()
end
end

-- Targets: a monster that isn't gray, with no one in the group 13 or more levels above it, gives experience.
local function highestInGroup()
local best = 0
local count = _G.GetNumGroupMembers and _G.GetNumGroupMembers() or 0
local prefix = _G.IsInRaid and _G.IsInRaid() and "raid" or "party"
for i = 1, count do
local unit = prefix .. i
if _G.UnitExists(unit) and not _G.UnitIsUnit(unit, "player") then
local level = safe(_G.UnitLevel(unit))
if level and level > best then
best = level
end
end
end
return best
end
-- The level a monster gives experience from: nil when it gives none to you.
function internal.TargetGivesXP(mob, level, helper)
if not (mob and level) then
return nil
end
if mob == -1 then
mob = level + 10
end
if mob <= internal.GrayLevel(level) or helper >= mob + 13 then
return nil
end
return mob
end
local warnedGUID
local function onTarget()
if not module.db.targets then
return
end
local unit = "target"
if not _G.UnitExists(unit) or _G.UnitIsPlayer(unit) or _G.UnitIsDead(unit) or not _G.UnitCanAttack("player", unit) then
return
end
local s = internal.XPState()
if not (s and s.level >= s.cap) then
return
end
local mob = internal.TargetGivesXP(safe(_G.UnitLevel(unit)), s.level, highestInGroup())
local guid = safe(_G.UnitGUID(unit))
if mob and guid and guid ~= warnedGUID then
warnedGUID = guid
warn(format(L.TWINKHELPER_TARGET_WARN, mob, internal.GrayLevel(s.level), mob + 13))
end
end

-- XP buffs on you.
local checkedBuffs, warnedBuffs = {}, {}
local function buffIsXP(aura)
local id = safe(aura.spellId)
if id and D.XPBuffSpells[id] then
return D.XPBuffSpells[id]
end
if id and checkedBuffs[id] ~= nil then
return checkedBuffs[id] or nil
end
local hit = false
local T = _G.C_TooltipInfo
if T and T.GetUnitBuffByAuraInstanceID and aura.auraInstanceID then
local data = T.GetUnitBuffByAuraInstanceID("player", aura.auraInstanceID)
for _, line in ipairs(data and data.lines or {}) do
local text = safe(line.leftText)
if type(text) == "string" and text:lower():find("experience", 1, true) then
hit = safe(aura.name) or true
break
end
end
end
if id then
checkedBuffs[id] = hit
end
return hit or nil
end
function internal.XPBuff()
local A = _G.C_UnitAuras
if not (A and A.GetAuraDataByIndex) then
return nil
end
for i = 1, 40 do
local aura = A.GetAuraDataByIndex("player", i, "HELPFUL")
if not aura then
break
end
local hit = buffIsXP(aura)
if hit then
return hit
end
end
end
local function scanBuffs()
if not (module.db.buffs and internal.AtCap()) then
return
end
local ok, hit = pcall(internal.XPBuff)
local name = ok and hit and (type(hit) == "string" and hit or "?")
if name and not warnedBuffs[name] then
warnedBuffs[name] = true
warn(format(L.TWINKHELPER_BUFF_WARN, name), true)
end
end

-- Tooltips: at your cap, items that give experience; and the builds of yours that use an item.
function internal.ItemXPReason(lines)
for i, line in ipairs(lines or {}) do
local text = safe(line.leftText)
if type(text) == "string" then
if i == 1 and D.XPItems[text] then
return D.XPItems[text]
end
if _G.ITEM_STARTS_QUEST and text == _G.ITEM_STARTS_QUEST then
return L.TWINKHELPER_ITEM_STARTS
end
if i > 1 and text:lower():find("experience", 1, true) then
return L.TWINKHELPER_ITEM_XP
end
end
end
end
local function onTooltip(tooltip, data)
if not module.enabled then
return
end
if module.db.itemWarn and internal.AtCap() then
local reason = internal.ItemXPReason(data and data.lines)
if reason then
ns.ItemTooltip.AddInfo(tooltip, format(L.TWINKHELPER_ITEM_LINE, internal.Cap(), reason), "", "right",
{ 1, 0.15, 0.15 })
end
end
if module.db.tooltip and internal.BuildsUsing then
local item = ns.ItemTooltip.ItemID(data)
local names, cap = internal.BuildsUsing(item)
if names and #names > 0 then
ns.ItemTooltip.AddInfo(tooltip, format(L.TWINKHELPER_TOOLTIP_LINE, cap), concat(names, ", "), "right", "green")
end
end
end

-- Battlegrounds: wins and losses, and the Rank Points they're worth.
local function weekNumber()
return floor(_G.time() / (7 * 24 * 3600))
end
function internal.PvP()
local p = module.db.pvp
p.wins, p.losses = p.wins or 0, p.losses or 0
if p.week ~= weekNumber() then
p.week, p.weekWins, p.weekLosses = weekNumber(), 0, 0
end
return p
end
function internal.EstimatedRP()
local p = internal.PvP()
return p.wins * D.RankRP.win + p.losses * D.RankRP.loss
end
function internal.Record(won)
if not module.db.pvpTrack then
return
end
local p = internal.PvP()
if won then
p.wins, p.weekWins = p.wins + 1, p.weekWins + 1
else
p.losses, p.weekLosses = p.losses + 1, p.weekLosses + 1
end
if module.db.pvpAnnounce then
module:Print(format(L.TWINKHELPER_PVP_RESULT, won and L.TWINKHELPER_WIN or L.TWINKHELPER_LOSS, p.wins, p.losses,
number(internal.EstimatedRP())))
end
internal.Changed()
end
local recorded
local function checkWinner()
if recorded or not _G.GetBattlefieldWinner then
return
end
local winner = safe(_G.GetBattlefieldWinner())
if winner == nil then
return
end
recorded = true
internal.Record(winner == (_G.UnitFactionGroup("player") == "Horde" and 0 or 1))
end
function internal.Honor()
local C = _G.C_CurrencyInfo
local info = C and C.GetCurrencyInfo and C.GetCurrencyInfo(1792)
local n = info and safe(info.quantity)
return ns.IsNumber(n) and n or nil
end
function internal.ClientRank()
if not (_G.UnitPVPRank and _G.GetPVPRankInfo) then
return nil
end
local ok, id = pcall(_G.UnitPVPRank, "player")
if ok and ns.IsNumber(id) and id >= 5 then
local name, rank = _G.GetPVPRankInfo(id)
return { name = name, rank = rank }
end
end

-- Reputation: the standing you have with a faction, and what your gear needs.
local STANDING = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
internal.STANDING = STANDING
local FACTION_IDS = { ["Silverwing Sentinels"] = 890, ["Warsong Outriders"] = 889, ["League of Arathor"] = 509,
Defilers = 510 }
local function fromData(d)
if type(d) == "table" and d.name then
return { name = d.name, reaction = d.reaction, value = (d.currentStanding or 0) - (d.currentReactionThreshold or 0),
max = (d.nextReactionThreshold or 0) - (d.currentReactionThreshold or 0) }
end
end
function internal.Faction(name)
local R = _G.C_Reputation
if not R then
return nil
end
local id = FACTION_IDS[name]
if id and R.GetFactionDataByID then
local found = fromData(R.GetFactionDataByID(id))
if found and found.name == name then
return found
end
end
if R.GetNumFactions and R.GetFactionDataByIndex then
local count = R.GetNumFactions()
for i = 1, ns.IsNumber(count) and count or 0 do
local found = fromData(R.GetFactionDataByIndex(i))
if found and found.name == name then
return found
end
end
end
end
-- The factions a list of gear rows needs: { faction, need, items }, the Warsong Gulch one always.
function internal.RepGoals(rows, faction)
local goals, order = {}, {}
local rank = { Friendly = 5, Honored = 6, Revered = 7, Exalted = 8 }
for _, r in ipairs(rows) do
local name, need = (r.source or ""):match("^(.-) (%a+), vendor")
if name and rank[need] then
local goal = goals[name]
if not goal then
goal = { faction = name, need = need, items = {} }
goals[name], order[#order + 1] = goal, goal
end
if rank[need] > rank[goal.need] then
goal.need = need
end
goal.items[#goal.items + 1] = r.name .. " (" .. need .. ")"
end
end
local wsg = faction == "Horde" and "Warsong Outriders" or "Silverwing Sentinels"
if not goals[wsg] then
table.insert(order, 1, { faction = wsg, need = "Honored", items = { L.TWINKHELPER_REP_WSG } })
end
return order
end
-- For Rep Bar Text: this character's goal with a faction: { faction, need, items }.
function module.RepGoalFor(name)
if not (module.enabled and name) then
return nil
end
for _, goal in ipairs(module.db.repGoals) do
if goal.faction == name then
return goal
end
end
if not module.db.repGoals[1] then
for _, goal in ipairs(internal.RepGoals({}, _G.UnitFactionGroup("player"))) do
if goal.faction == name then
return { faction = goal.faction, need = goal.need, items = concat(goal.items, ", ") }
end
end
end
end

-- Roster: every character with Twink Helper on, for the Roster tab.
function internal.Key()
local name, realm = _G.UnitFullName("player")
realm = realm or (_G.GetRealmName and _G.GetRealmName()) or ""
return (name or "?") .. "-" .. realm:gsub("%s", "")
end
function internal.UpdateRoster()
if not (module.enabled and module.db.roster) then
return
end
local s = internal.XPState()
local _, class = _G.UnitClass("player")
local key = internal.Key()
local e = module.db.twinks[key] or {}
e.name, e.class, e.faction = _G.UnitName("player"), class, _G.UnitFactionGroup("player")
e.race = select(2, _G.UnitRace("player"))
e.level = _G.UnitLevel("player")
e.cap, e.remaining, e.state = s and s.cap, s and s.remaining, s and s.state
local progress = internal.CachedProgress and internal.CachedProgress()
if progress then
e.gearHave, e.gearTotal, e.enchants = progress.have, progress.total, progress.enchants
e.build, e.bracket, e.source = progress.build, progress.bracket, progress.source
end
local p = internal.PvP()
e.wins, e.losses, e.rp = p.wins, p.losses, internal.EstimatedRP()
e.updated = _G.time()
module.db.twinks[key] = e
end
function internal.RosterList()
local me, list = internal.Key(), {}
for key, e in pairs(module.db.twinks) do
list[#list + 1] = { key = key, e = e }
end
table.sort(list, function(a, b)
if (a.key == me) ~= (b.key == me) then
return a.key == me
end
if (a.e.level or 0) ~= (b.e.level or 0) then
return (a.e.level or 0) > (b.e.level or 0)
end
return a.key < b.key
end)
return list, me
end

-- Something changed: the roster soon, and the window if it's open.
local rosterSoon = ns.Frames.Coalesce(function()
internal.UpdateRoster()
if internal.Refresh then
internal.Refresh()
end
end, 1, module)
function internal.Changed()
rosterSoon()
end

module.actions = {
{ name = L.TWINKHELPER_OPEN, button = L.TWINKHELPER_OPEN_BUTTON, description = L.TWINKHELPER_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.TWINKHELPER_MACRO_WHAT, "Twink - MFS", "INV_Sword_04", "/twink"),
}
function module.Toggle(tab)
if internal.Toggle then
internal.Toggle(tab)
end
end
-- Once per character, while the ForeverTwink addon is still loaded: its roster, cap, battleground
-- record, XP log and gear cache.
function internal.ImportForeverTwink(account, char)
if module.db.importedFT or type(account) ~= "table" then
return false
end
module.db.importedFT = true
for key, e in pairs(type(account.roster) == "table" and account.roster or {}) do
if type(e) == "table" and not module.db.twinks[key] then
module.db.twinks[key] = e
end
end
if type(char) == "table" then
if char.guard == false then
module.db.cap = "off"
elseif type(char.cap) == "number" then
module.db.cap = tostring(char.cap)
end
for _, k in ipairs({ "pvp", "xpLog", "gearCache", "repGoals" }) do
if type(char[k]) == "table" and next(char[k]) ~= nil then
module.db[k] = char[k]
end
end
end
return true
end
-- ForeverTwink's data: its own while it's loaded, else the copy the core kept while it ran.
function internal.ImportFT()
local stash = type(ns.db) == "table" and type(ns.db.foreverTwink) == "table" and ns.db.foreverTwink
local account = _G.ForeverTwinkDB or (stash and { roster = stash.roster })
local char = _G.ForeverTwinkCharDB or (stash and stash.chars and stash.chars[internal.Key()])
if internal.ImportForeverTwink(account, char) then
module:Print(L.TWINKHELPER_IMPORTED)
if stash and stash.chars then
stash.chars[internal.Key()] = nil
end
end
end
function module:OnEnable()
internal.ImportFT()
self:On("PLAYER_ENTERING_WORLD", internal.ImportFT)
local s = internal.XPState()
lastXP, lastLevel = s and s.xp, s and s.level
self:On("PLAYER_XP_UPDATE", internal.OnXP)
self:On("PLAYER_LEVEL_UP", onLevelUp)
self:On("CHAT_MSG_SYSTEM", onSystem)
self:On("QUEST_COMPLETE", onQuestShown)
self:On("QUEST_DETAIL", onQuestShown)
self:On("QUEST_FINISHED", onQuestDone)
self:On("PLAYER_TARGET_CHANGED", onTarget)
self:On("GROUP_ROSTER_UPDATE", onTarget)
self:On("UNIT_AURA", function(_, unit)
if unit == "player" then
scanBuffs()
end
end)
self:On("PLAYER_ENTERING_WORLD", function()
recorded = false
scanBuffs()
rosterSoon()
end)
self:On("UPDATE_BATTLEFIELD_SCORE", function() pcall(checkWinner) end)
self:On("UPDATE_BATTLEFIELD_STATUS", function() pcall(checkWinner) end)
self:On("PLAYER_EQUIPMENT_CHANGED", rosterSoon)
self:On("BAG_UPDATE_DELAYED", function()
if internal.Refresh then
internal.Refresh()
end
end)
self:On("GET_ITEM_INFO_RECEIVED", function()
if internal.Refresh then
internal.Refresh()
end
end)
self:On("PLAYER_LOGOUT", internal.UpdateRoster)
ns.ItemTooltip.OnInfo(onTooltip, self)
ns.Slash.Add("MFSTWINK", "/twink", function() module.Toggle() end, L.TWINKHELPER_SLASH_HELP)
hookComplete()
rosterSoon()
end
function module:OnDisable()
ns.Slash.Remove("MFSTWINK", "/twink")
unhookComplete()
onQuestDone()
if internal.Hide then
internal.Hide()
end
end
function module:OnOptionChanged()
internal.Changed()
if ns.StatusBars then
ns.StatusBars.Refresh()
end
end
