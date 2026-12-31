local _, ns = ...
local _G, ipairs, pairs, type, format, floor, max, min, tonumber = _G, ipairs, pairs, type, string.format,
math.floor, math.max, math.min, tonumber
local ceil = math.ceil
local CreateFrame, UIParent, InCombatLockdown = CreateFrame, UIParent, InCombatLockdown
local L = ns.L
-- A small panel in a battleground: the countdown to the spirit healer's next resurrection while
-- you're dead, the time left on each base, tower or graveyard being captured, when the Warsong
-- Gulch flags come back after a capture, and in Arathi Basin who wins and with what score at the
-- current pace. Captures are read from the battleground's own messages and timed with the
-- battleground's usual capture time; a timer the map itself gives wins, and every capture that
-- completes teaches the real time for the next one (Forever can change them).
local module = ns.NewModule("BattlegroundTimers", L.BATTLEGROUNDTIMERS_DESC, {
enabled = false,
spirit = true,
captures = true,
predict = true,
flags = true,
announce = false,
durations = {},
rates = {},
x = 260,
y = 160,
scale = 100,
})
module.title = L.BATTLEGROUNDTIMERS_TITLE
module.category = "units"
module.added = "1.29.0"
module.loadWhen = "battleground"
module.options = {
{ key = "spirit", name = L.BATTLEGROUNDTIMERS_SPIRIT, description = L.BATTLEGROUNDTIMERS_SPIRIT_DESC },
{ key = "captures", name = L.BATTLEGROUNDTIMERS_CAPTURES, description = L.BATTLEGROUNDTIMERS_CAPTURES_DESC },
{ key = "predict", name = L.BATTLEGROUNDTIMERS_PREDICT, description = L.BATTLEGROUNDTIMERS_PREDICT_DESC },
{ key = "flags", name = L.BATTLEGROUNDTIMERS_FLAGS, description = L.BATTLEGROUNDTIMERS_FLAGS_DESC },
{ key = "announce", name = L.BATTLEGROUNDTIMERS_ANNOUNCE, description = L.BATTLEGROUNDTIMERS_ANNOUNCE_DESC },
}
module.internal = {}
local internal = module.internal

-- Usual capture times, in seconds, until a capture has been measured.
-- Alterac Valley takes about 301 seconds on Forever (Capping measures the same).
local DEFAULT_CAPTURE = { ["Alterac Valley"] = 301 }
local CAPTURE = 60
-- Warsong Gulch: the flags come back this long after a capture.
local FLAG_RESPAWN = 23
-- Arathi Basin resources a second by bases held, until measured.
local DEFAULT_RATES = { [0] = 0, 10 / 12, 10 / 9, 10 / 6, 10 / 3, 30 }
local SIDE_COLOR = { Alliance = "|cff4da6ff", Horde = "|cffff4d4d" }

local function now()
return _G.GetTime()
end
internal.now = now
local function battleground()
local ok, name, kind = pcall(_G.GetInstanceInfo)
if ok and kind == "pvp" and ns.IsText(name, true) then
return name
end
end
internal.battleground = battleground
local function clock(seconds)
seconds = max(0, floor(seconds + 0.5))
return format("%d:%02d", floor(seconds / 60), seconds % 60)
end
internal.clock = clock

-- Captures under way: node (lower case) -> { name, side, ends, started }.
local frame, lines = nil, {}
local captures, flagsBack = {}, nil
internal.captures = captures
local function captureTime()
local where = battleground() or ""
return module.db.durations[where] or DEFAULT_CAPTURE[where] or CAPTURE
end
-- Posting in instance chat, the way BigWigs does it: only while the game allows addon chat
-- (C_ChatInfo.InChatMessagingLockdown says when it doesn't; sending then is blocked, and so is a line an
-- addon puts in the chat box). Captures are posted on their own when allowed: long ones only (Alterac
-- Valley's minutes, not Arathi Basin's one-minute assaults), once, a moment later and only if nobody
-- posted that node already. Clicking a capture posts it too, or while chat is locked shows its line,
-- selected, in a small box under the panel to copy and paste (text you paste counts as yours).
local ANNOUNCE_MIN, ANNOUNCE_HEARD = 120, 20
local heard = {} -- node (lower case) -> when someone's instance chat named it
internal.heard = heard
local function locked()
local chat = _G.C_ChatInfo
local check = chat and chat.InChatMessagingLockdown
if not check then
return false
end
local ok, yes = pcall(check)
return not ok or yes and true or false
end
internal.locked = locked
local function serverClock(seconds)
local ok, hour, minute = pcall(_G.GetGameTime)
if not (ok and ns.IsNumber(hour) and ns.IsNumber(minute)) then
return nil
end
local total = (hour * 60 + minute + ceil(seconds / 60)) % (24 * 60)
return format("%02d:%02d", floor(total / 60), total % 60)
end
function internal.AnnounceText(capture, t)
local left = capture.ends - t
local side = capture.side == "Alliance" and _G.FACTION_ALLIANCE or capture.side == "Horde" and _G.FACTION_HORDE
local at = serverClock(left)
local text = format(L.BATTLEGROUNDTIMERS_ANNOUNCE_LINE, capture.name,
ns.IsText(side, true) and side or capture.side or "?", clock(left))
return at and (text .. format(L.BATTLEGROUNDTIMERS_ANNOUNCE_AT, at)) or text
end
local function send(text)
if locked() then
return false
end
local chat = _G.C_ChatInfo
local fn = chat and chat.SendChatMessage or _G.SendChatMessage
return fn and pcall(fn, text, "INSTANCE_CHAT") or false
end
local copyBox
local function showCopy(text)
if not frame then
return
end
if not copyBox then
copyBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
copyBox:SetHeight(20)
copyBox:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 6, -2)
copyBox:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -2, -2)
copyBox:SetAutoFocus(false)
copyBox:SetFontObject(_G.ChatFontNormal)
-- read-only: typing puts the line back; Escape, Enter or clicking elsewhere closes it
copyBox:SetScript("OnTextChanged", function(self, user)
if user then
self:SetText(self.line or "")
self:HighlightText()
end
end)
local function close(self)
self:ClearFocus()
self:Hide()
end
copyBox:SetScript("OnEscapePressed", close)
copyBox:SetScript("OnEnterPressed", close)
copyBox:SetScript("OnEditFocusLost", function(self) self:Hide() end)
end
copyBox.line = "/i " .. text
copyBox:SetText(copyBox.line)
copyBox:Show()
copyBox:SetFocus()
copyBox:HighlightText()
return true
end
internal.copyLine = function() return copyBox and copyBox:IsShown() and copyBox.line end
-- clicked: posted (or shown to copy while chat is locked) whatever its length and whoever posted it
local function announce(key, clicked)
local capture = captures[key]
local t = now()
if not (module.enabled and module.db.announce and capture and capture.ends > t) then
return
end
local text = internal.AnnounceText(capture, t)
if clicked then
capture.announced = true
if not send(text) then
showCopy(text)
end
return
end
if capture.announced or capture.ends - capture.started < ANNOUNCE_MIN or capture.ends - t < 10 then
return
end
capture.announced = true
local last = heard[key]
if last and t - last < ANNOUNCE_HEARD then
return
end
send(text)
end
internal.announce = announce
-- The Post button: a secure macro button, so pressing it sends "/i ..." like a macro you made,
-- which works while the game blocks addon chat (all through a battleground). Its text can only
-- change out of combat, so it names when each capture falls (server time), not a countdown.
local MAX_POSTED = 3
function internal.PostText(t)
t = t or now()
local list = {}
for _, capture in pairs(captures) do
if capture.ends - capture.started >= ANNOUNCE_MIN and capture.ends - t >= 10 then
list[#list + 1] = capture
end
end
table.sort(list, function(a, b) return a.ends < b.ends end)
local out = {}
for i = 1, min(#list, MAX_POSTED) do
local capture = list[i]
local side = capture.side == "Alliance" and _G.FACTION_ALLIANCE or capture.side == "Horde" and _G.FACTION_HORDE
side = ns.IsText(side, true) and side or capture.side or "?"
local at = serverClock(capture.ends - t)
out[#out + 1] = "/i " .. (at and format(L.BATTLEGROUNDTIMERS_POST_LINE, capture.name, side, at)
or internal.AnnounceText(capture, t))
end
return table.concat(out, "\n"), list
end
local post, postText
local function refreshPost()
if not post or InCombatLockdown() then
return
end
local text = module.db.announce and internal.PostText() or ""
if text ~= postText then
postText = text
post:SetAttribute("macrotext", text)
end
end
internal.refreshPost = refreshPost
-- Shown in a battleground while posting is on; placed by the panel, out of combat only.
local function placePost()
if not post or InCombatLockdown() then
return
end
local show = module.enabled and module.db.announce and battleground() and frame and frame:IsShown()
if show and frame:GetLeft() then
local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
post:ClearAllPoints()
post:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", frame:GetLeft() * scale, frame:GetTop() * scale + 2)
end
post:SetShown(show and true or false)
refreshPost()
end
internal.placePost = placePost
local function buildPost()
post = CreateFrame("Button", "MyForeverSuiteBattlegroundTimersPost", UIParent,
"SecureActionButtonTemplate,UIPanelButtonTemplate")
post:SetSize(60, 20)
post:SetText(L.BATTLEGROUNDTIMERS_POST)
post:SetAttribute("type", "macro")
post:SetAttribute("macrotext", "")
post:RegisterForClicks("AnyUp", "AnyDown")
post:SetFrameStrata("MEDIUM")
post:HookScript("PostClick", function()
local _, list = internal.PostText()
for _, capture in ipairs(list) do
capture.announced = true
end
end)
post:Hide()
end
local function startCapture(node, side)
local key = node:lower()
local t = now()
captures[key] = { key = key, name = node, side = side, started = t, ends = t + captureTime() }
if module.db.announce and _G.C_Timer then
-- a short, random wait: of several players with this module, one posts and the others see it
_G.C_Timer.After(1 + math.random() * 2, function() announce(key) end)
end
end
-- A capture that went through: the time it took is the battleground's capture time from now on.
-- Only when the side that started it took it: a node the defenders win back ("X was taken by the
-- Alliance" while the Horde was capturing it) ends sooner and says nothing about the capture time,
-- nor does one only seen on the map (its start isn't known).
local function finishCapture(node, taken, side)
local key = node:lower()
local capture = captures[key]
captures[key] = nil
if not (capture and taken and side and capture.side == side and not capture.fromMap) then
return
end
local took = now() - capture.started
local where = battleground()
if where and took >= 20 and took <= 600 then
module.db.durations[where] = floor(took + 0.5)
end
end
local function sideWord(word)
word = (word or ""):lower()
if word:find("alliance") or word:find("stormpike") then
return "Alliance"
elseif word:find("horde") or word:find("frostwolf") then
return "Horde"
end
end
-- One battleground message. side is who sent it (the chat type), when the text doesn't say.
function internal.Message(text, side)
if not ns.IsText(text, true) then
return
end
local lower = text:lower()
-- Arathi Basin style: "X has assaulted the stables!", "X has claimed the mine!"
local node = lower:match("has assaulted the (.-)!") or lower:match("has claimed the (.-)!")
if node then
startCapture(node, side)
return "start"
end
-- Alterac Valley style: "X is under attack! If left unchecked, the Horde will capture it!"
local what, who = text:match("^(.-) is under attack!.-[Tt]he (%a+) will")
if what then
local name = what:gsub("^[Tt]he ", "")
startCapture(name, sideWord(who) or side)
return "start"
end
node = lower:match("has taken the (.-)!")
if node then
finishCapture(node, true, sideWord(lower:match("^the (%a+) has taken")) or side)
return "taken"
end
node = lower:match("has defended the (.-)!")
if node then
finishCapture(node, false)
return "defended"
end
local by
what, by = text:match("^(.-) was taken by the (%a+)")
if not what then
what, by = text:match("^(.-) was destroyed by the (%a+)")
end
if what then
finishCapture((what:gsub("^[Tt]he ", "")), true, sideWord(by) or side)
return "taken"
end
-- Warsong Gulch: a capture sends both flags back after a short while.
if lower:find("captured the %a+ flag") then
flagsBack = now() + FLAG_RESPAWN
return "flag"
end
if lower:find("flags are now placed at their bases") then
flagsBack = nil
return "flagsback"
end
end
internal.flagsBack = function() return flagsBack end
-- Alterac Valley's map icons: a tower, bunker or graveyard being captured shows its "In Conflict"
-- icon (one per node and side, from the client's AreaPOI table). The capture timer starts when a
-- node's icon turns to one of these, and ends when it turns back.
local CONFLICT = {
[1353] = "Alliance", [1354] = "Horde", [1356] = "Alliance", [1357] = "Horde", -- Dun Baldar bunkers
[1381] = "Alliance", [1382] = "Horde", [1390] = "Alliance", [1391] = "Horde", -- Icewing, Stonehearth Bunker
[1378] = "Horde", [1379] = "Alliance", [1406] = "Horde", [1407] = "Alliance", -- Iceblood Tower, Tower Point
[1529] = "Horde", [1530] = "Alliance", [1363] = "Alliance", [1364] = "Horde", -- Frostwolf towers
[1396] = "Alliance", [1397] = "Horde", [1399] = "Alliance", [1400] = "Horde", -- Stormpike Aid Station, Graveyard
[1393] = "Alliance", [1394] = "Horde", [1387] = "Horde", [1388] = "Alliance", -- Stonehearth, Snowfall Graveyard
[1375] = "Alliance", [1376] = "Horde", [1369] = "Alliance", [1370] = "Horde", -- Iceblood, Frostwolf Graveyard
[1372] = "Horde", [1373] = "Alliance", -- Frostwolf Relief Hut
}
internal.CONFLICT = CONFLICT
-- node (lower case) -> side capturing it as the map showed it last; nil until the map was read once
-- in this battleground (a capture already running then has no known start: it gets no timer).
local mapState
local function nodeKey(name)
return (name:gsub("^[Tt]he ", "")):lower()
end
local function mapTimers()
if not battleground() then
mapState = nil
return
end
local P, M = _G.C_AreaPoiInfo, _G.C_Map
if not (P and P.GetAreaPOIForMap and P.GetAreaPOIInfo and M and M.GetBestMapForUnit) then
return
end
local okMap, map = pcall(M.GetBestMapForUnit, "player")
if not (okMap and ns.IsNumber(map)) then
return
end
local ok, pois = pcall(P.GetAreaPOIForMap, map)
if not (ok and type(pois) == "table") then
return
end
local first, seen = mapState == nil, {}
mapState = mapState or {}
for _, poi in ipairs(pois) do
local okI, info = pcall(P.GetAreaPOIInfo, map, poi)
local name = okI and type(info) == "table" and info.name
if ns.IsText(name, true) then
local key = nodeKey(name)
local side = CONFLICT[ns.IsNumber(info.areaPoiID) and info.areaPoiID or poi]
seen[key] = true
local left
if P.GetAreaPOISecondsLeft then
local okS, value = pcall(P.GetAreaPOISecondsLeft, poi)
left = okS and ns.IsNumber(value) and value > 0 and value <= 600 and value or nil
end
local capture = captures[key]
if left then
-- the map's own countdown, where the client gives one, beats ours
if capture then
capture.ends = now() + left
else
captures[key] = { name = (name:gsub("^[Tt]he ", "")), side = side, started = now(), ends = now() + left,
fromMap = true }
end
elseif side and mapState[key] ~= side and not first then
-- just turned to "In Conflict": a capture starts now (unless a message started it already)
if not (capture and capture.side == side) then
startCapture((name:gsub("^[Tt]he ", "")), side)
end
elseif not side and mapState[key] and capture then
-- the icon turned back: taken or defended; the messages tell which, the timer ends either way
captures[key] = nil
end
mapState[key] = side or false
end
end
for key in pairs(mapState) do
if not seen[key] then
mapState[key] = nil
end
end
end
internal.mapTimers = mapTimers

-- Arathi Basin's score from the widgets at the top of the screen: bases and resources per side.
local function widgetTexts()
local W = _G.C_UIWidgetManager
if not (W and W.GetTopCenterWidgetSetID and W.GetAllWidgetsBySetID) then
return {}
end
local okSet, set = pcall(W.GetTopCenterWidgetSetID)
local ok, widgets = pcall(W.GetAllWidgetsBySetID, okSet and set or nil)
if not (ok and type(widgets) == "table") then
return {}
end
table.sort(widgets, function(a, b)
return (a.orderIndex or a.widgetID or 0) < (b.orderIndex or b.widgetID or 0)
end)
local texts = {}
for _, w in ipairs(widgets) do
local get = W.GetIconAndTextWidgetVisualizationInfo
local okI, info = pcall(get, w.widgetID)
if okI and type(info) == "table" and ns.IsText(info.text, true) then
texts[#texts + 1] = { text = info.text, tooltip = ns.IsText(info.tooltip) and info.tooltip or "" }
end
end
return texts
end
-- "Bases: 3  Resources: 1120/2000" -> 3, 1120, 2000. The first such line is the Alliance's,
-- the second the Horde's, unless a line names its side.
function internal.ParseScores(texts)
local sides, order = {}, { "Alliance", "Horde" }
local n = 0
for _, entry in ipairs(texts) do
local bases, res, cap = entry.text:match("(%d+)%D+(%d+)%s*/%s*(%d+)")
if bases then
n = n + 1
local side = sideWord(entry.text) or sideWord(entry.tooltip) or order[n]
if side and not sides[side] then
sides[side] = { bases = tonumber(bases), res = tonumber(res), cap = tonumber(cap) }
end
end
end
if sides.Alliance and sides.Horde then
return sides
end
end
-- Resources a second for a number of bases: measured in this battleground, or the usual.
local function rate(bases)
local where = battleground() or "?"
local learned = module.db.rates[where]
return learned and learned[bases] or DEFAULT_RATES[bases] or 0
end
internal.rate = rate
-- Who wins at this pace, when, and the score then.
function internal.Predict(scores)
if not scores then
return nil
end
local times = {}
for side, s in pairs(scores) do
local r = rate(min(s.bases, 5))
times[side] = r > 0 and max(0, (s.cap - s.res) / r) or math.huge
end
local winner = times.Alliance <= times.Horde and "Alliance" or "Horde"
local t = times[winner]
if t == math.huge then
return nil
end
local loser = winner == "Alliance" and "Horde" or "Alliance"
local l = scores[loser]
local final = min(l.cap - 1, floor(l.res + rate(min(l.bases, 5)) * t))
return winner, t, scores[winner].cap, final
end
-- Learns the resource rates: the change over at least 15 seconds while the bases held stayed put.
local watch = {}
local function learnRates(scores)
if not scores then
return
end
local where = battleground()
if not where then
return
end
local t = now()
for side, s in pairs(scores) do
local w = watch[side]
if not w or w.bases ~= s.bases or s.res < w.res then
watch[side] = { bases = s.bases, res = s.res, at = t }
elseif t - w.at >= 15 and s.res > w.res and s.bases > 0 then
local r = (s.res - w.res) / (t - w.at)
module.db.rates[where] = module.db.rates[where] or {}
module.db.rates[where][min(s.bases, 5)] = r
watch[side] = { bases = s.bases, res = s.res, at = t }
end
end
end
internal.learnRates = learnRates

-- The panel.
local function spiritLeft()
if not (_G.UnitIsDeadOrGhost and _G.UnitIsDeadOrGhost("player")) then
return nil
end
local ok, left = pcall(_G.GetAreaSpiritHealerTime)
if ok and ns.IsNumber(left) and left > 0 then
return left
end
end
-- The lines to show now.
function internal.Lines()
local db, out, t = module.db, {}, now()
if db.spirit then
local left = spiritLeft()
if left then
out[#out + 1] = format(L.BATTLEGROUNDTIMERS_SPIRIT_LINE, clock(left))
end
end
if db.captures then
local list = {}
for key, c in pairs(captures) do
if c.ends > t - 5 then
list[#list + 1] = c
else
captures[key] = nil
end
end
table.sort(list, function(a, b) return a.ends < b.ends end)
for _, c in ipairs(list) do
local name = c.name:gsub("^%l", string.upper)
out[#out + 1] = format("%s%s|r  %s", SIDE_COLOR[c.side] or "|cffffffff", name, clock(c.ends - t))
out.keys = out.keys or {}
out.keys[#out] = c.key
end
end
if db.flags and flagsBack then
if flagsBack > t then
out[#out + 1] = format(L.BATTLEGROUNDTIMERS_FLAGS_LINE, clock(flagsBack - t))
else
flagsBack = nil
end
end
if db.predict then
local scores = internal.ParseScores(widgetTexts())
learnRates(scores)
local winner, left, score, final = internal.Predict(scores)
if winner then
out[#out + 1] = format(L.BATTLEGROUNDTIMERS_PREDICT_LINE, SIDE_COLOR[winner],
winner == "Alliance" and (_G.FACTION_ALLIANCE or "Alliance") or (_G.FACTION_HORDE or "Horde"),
clock(left), score, final)
end
end
return out
end
local function draw()
if not frame then
return
end
local out = internal.Lines()
local widest = 0
for i, text in ipairs(out) do
local line = lines[i]
if not line then
-- a button, so a capture line can be clicked to post it
line = CreateFrame("Button", nil, frame.content)
line:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 16)
line:SetHeight(16)
line.text = line:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
line.text:SetPoint("LEFT")
line.text:SetJustifyH("LEFT")
line:SetScript("OnClick", function(self) announce(self.key, true) end)
lines[i] = line
end
line.text:SetText(text)
line.key = out.keys and out.keys[i] or nil
line:EnableMouse(module.db.announce and line.key ~= nil or false)
local width = ns.Text.Width(line.text)
line:SetWidth(max(1, width))
line:Show()
widest = max(widest, width)
end
for i = #out + 1, #lines do
lines[i]:Hide()
end
-- Wider for long base names or other languages; 230 stays the smallest width, and rounding
-- up to 10 keeps the box from twitching as the timers count down.
frame:SetSize(max(230, ceil((widest + 12) / 10) * 10), max(24, 12 + #out * 16))
frame.box:SetShown(#out > 0)
refreshPost()
end
internal.draw = draw
local function layout()
if not frame or InCombatLockdown() then
return
end
frame:SetScale(module.db.scale / 100)
ns.EditMode.Place(frame, module.db.x, module.db.y)
placePost()
end
local function build()
frame = CreateFrame("Frame", "MyForeverSuiteBattlegroundTimers", UIParent)
frame:SetSize(230, 24)
frame:SetFrameStrata("MEDIUM")
frame.box = ns.Frames.StyledBox(frame)
frame.box:SetAllPoints()
ns.Frames.StyleBox(frame.box, true, 70)
-- The lines go on a layer above the box: drawn on the frame itself, the box covers them.
-- inside the box, so the box's background never draws over it when the game re-levels the frame
frame.content = CreateFrame("Frame", nil, frame.box)
frame.content:SetFrameLevel(frame.box:GetFrameLevel() + 10)
frame.content:SetAllPoints(frame)
frame:SetScript("OnUpdate", ns.Frames.Throttled(0.2, draw))
buildPost()
end
internal.build = build

-- Someone posted in instance chat: note which capture they named, so it isn't posted twice.
local function onInstanceChat(_, text)
if not ns.IsText(text, true) then
return
end
local lower = text:lower()
for key in pairs(captures) do
if lower:find(key, 1, true) then
heard[key] = now()
end
end
end
local function onChat(event, text)
local side = event:find("ALLIANCE") and "Alliance" or event:find("HORDE") and "Horde" or nil
internal.Message(text, side)
draw()
end
local function onWorld()
ns.AfterCombat(placePost)
mapState = nil
if battleground() then
mapTimers()
else
for key in pairs(captures) do
captures[key] = nil
end
flagsBack = nil
for side in pairs(watch) do
watch[side] = nil
end
end
end
function module:OnEnable()
for _, event in ipairs({ "CHAT_MSG_BG_SYSTEM_ALLIANCE", "CHAT_MSG_BG_SYSTEM_HORDE", "CHAT_MSG_BG_SYSTEM_NEUTRAL",
"CHAT_MSG_MONSTER_YELL", "CHAT_MSG_RAID_BOSS_EMOTE" }) do
self:On(event, onChat)
end
self:On("CHAT_MSG_INSTANCE_CHAT", onInstanceChat)
self:On("CHAT_MSG_INSTANCE_CHAT_LEADER", onInstanceChat)
self:On("AREA_POIS_UPDATED", mapTimers)
self:On("PLAYER_ENTERING_WORLD", onWorld)
self:On("ZONE_CHANGED_NEW_AREA", onWorld)
self:On("PLAYER_REGEN_ENABLED", placePost)
ns.AfterCombat(function()
if not module.enabled then
return
end
if not frame then
build()
end
layout()
frame:Show()
ns.EditMode.RegisterModule(module, frame, L.BATTLEGROUNDTIMERS_TITLE, layout)
draw()
end)
end
function module:OnDisable()
ns.AfterCombat(function()
if frame and not module.enabled then
frame:Hide()
placePost()
ns.EditMode.Unregister(frame)
end
end)
end
function module:OnOptionChanged()
draw()
ns.AfterCombat(placePost)
end
