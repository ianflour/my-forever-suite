local _, ns = ...
local ipairs, pairs, type, format, floor, max, min = ipairs, pairs, type, string.format, math.floor, math.max, math.min
local tinsert, tremove, date, time = table.insert, table.remove, date, time
local CreateFrame, UIParent, GameTooltip = CreateFrame, UIParent, GameTooltip
local L = ns.L
-- Battleground reputation: your standing with the battleground factions is noted when you enter
-- a battleground and compared when the match ends (and again when you leave, for late rep), then
-- shown with the progress to the next standing, today's totals, how many matches and hours that
-- still takes, your reputation and honor per hour in each battleground, and your recent matches.
local module = ns.NewModule("BattlegroundRep", L.BATTLEGROUNDREP_DESC, {
enabled = false,
window = true,
chat = true,
keep = 50,
history = {},
learned = {},
x = 0,
y = 120,
moved = false,
})
module.title = L.BATTLEGROUNDREP_TITLE
-- Loaded only in a battleground, or by /bgrep: see Packs.lua.
module.loadWhen = "battleground"
module.loadSlash = { "MFSBGREP", "/bgrep", "BATTLEGROUNDREP_SLASH_HELP" }
module.category = "character"
module.added = "1.12.0"
module.perCharacter = { history = true, learned = true }
module.options = {
{ key = "window", name = L.BATTLEGROUNDREP_WINDOW, description = L.BATTLEGROUNDREP_WINDOW_DESC },
{ key = "chat", name = L.BATTLEGROUNDREP_CHAT, description = L.BATTLEGROUNDREP_CHAT_DESC },
{ key = "keep", name = L.BATTLEGROUNDREP_KEEP, description = L.BATTLEGROUNDREP_KEEP_DESC,
min = 10, max = 200, step = 10, format = "%d" },
}

-- The battleground factions, by side, with each one's Mark of Honor (its icon). Forever's Darkspear
-- Islands factions (Faction.db2 2799/2798) are also found by name in your reputation list, and any
-- faction a match gives rep to is learned from the chat line.
local FACTIONS = {
Alliance = { { 890, 20558 }, { 509, 20559 }, { 730, 20560 }, { 2799, 274895 } },
Horde = { { 889, 20558 }, { 510, 20559 }, { 729, 20560 }, { 2798, 274895 } },
}
local BY_NAME = {
Alliance = { "Theramore Expeditionary Force" },
Horde = { "Darkspear Raiders" },
}
-- Which battleground a faction belongs to: names matches saved before the battleground's own name
-- was recorded (they saved the zone you queued from).
local BG_OF = {
[889] = "Warsong Gulch", [890] = "Warsong Gulch",
[509] = "Arathi Basin", [510] = "Arathi Basin",
[729] = "Alterac Valley", [730] = "Alterac Valley",
[2798] = "Darkspear Islands", [2799] = "Darkspear Islands",
}
local MARKS = { 20558, 20559, 20560, 274895 }
local MARK_OF = {}
for _, list in pairs(FACTIONS) do
for _, entry in ipairs(list) do
MARK_OF[entry[1]] = entry[2]
end
end

-- 12345 → "12,345"; seconds → "m:ss" or "h:mm:ss".
local function number(n)
local text = tostring(floor(math.abs(n) + 0.5))
local grouped = text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
return (n < 0 and "-" or "") .. grouped
end
local function clock(seconds)
seconds = max(0, floor(seconds))
local h, m, s = floor(seconds / 3600), floor(seconds / 60) % 60, seconds % 60
if h > 0 then
return format("%d:%02d:%02d", h, m, s)
end
return format("%d:%02d", m, s)
end
module.number, module.clock = number, clock
local function api(name)
return _G[name]
end
local function side()
local faction = UnitFactionGroup("player")
return FACTIONS[faction] and faction or "Alliance"
end

-- A faction's standing: name, standing (1 Hated .. 8 Exalted), and the bar: value, from, to.
local function info(id)
local R = _G.C_Reputation
if R and R.GetFactionDataByID then
local ok, data = pcall(R.GetFactionDataByID, id)
if ok and type(data) == "table" and ns.IsText(data.name) then
return { id = id, name = data.name, standing = data.reaction, value = data.currentStanding,
from = data.currentReactionThreshold, to = data.nextReactionThreshold }
end
end
local GetFactionInfoByID = api("GetFactionInfoByID")
if GetFactionInfoByID then
local ok, name, _, standing, from, to, value = pcall(GetFactionInfoByID, id)
if ok and ns.IsText(name) and ns.IsNumber(value) then
return { id = id, name = name, standing = standing, value = value, from = from, to = to }
end
end
end
module.info = info
-- A faction's id from its name, in your reputation list as it's open.
local function findByName(name)
local lower = name:lower()
local R = _G.C_Reputation
local count = R and R.GetNumFactions and R.GetNumFactions() or (api("GetNumFactions") and api("GetNumFactions")())
for i = 1, ns.IsNumber(count) and count or 0 do
local id, label
if R and R.GetFactionDataByIndex then
local data = R.GetFactionDataByIndex(i)
if type(data) == "table" then
id, label = data.factionID, data.name
end
elseif api("GetFactionInfo") then
local values = { api("GetFactionInfo")(i) }
id, label = values[14], values[1]
end
if ns.IsText(label) and label:lower() == lower and ns.IsNumber(id) then
return id
end
end
end
-- Every faction a match is counted for: your side's, Forever's by name, and those learned.
local function tracked()
local ids, seen = {}, {}
local function add(id)
if ns.IsNumber(id) and not seen[id] then
seen[id] = true
ids[#ids + 1] = id
end
end
for _, entry in ipairs(FACTIONS[side()]) do
add(entry[1])
end
for _, name in ipairs(BY_NAME[side()]) do
add(findByName(name))
end
for id in pairs(module.db.learned) do
add(id)
end
return ids
end
local function snapshot(ids)
local values = {}
for _, id in ipairs(ids) do
local now = info(id)
if now then
values[id] = now.value
end
end
return values
end
-- Reputation gained between two snapshots, by faction (only the ones that changed).
function module.Gains(before, after)
local gains = {}
for id, value in pairs(after) do
local was = before[id]
if was and value ~= was then
gains[id] = value - was
end
end
return gains
end
local function total(gains)
local sum = 0
for _, amount in pairs(gains or {}) do
sum = sum + amount
end
return sum
end
module.Total = total

-- Today's matches: how many, the time spent, and the rep gained per faction.
function module.Today(history, now)
local day = date("%Y-%m-%d", now or time())
local today = { matches = 0, seconds = 0, gains = {} }
for _, match in ipairs(history) do
if match.start and date("%Y-%m-%d", match.start) == day then
today.matches = today.matches + 1
today.seconds = today.seconds + (match.seconds or 0)
for id, amount in pairs(match.gains or {}) do
today.gains[id] = (today.gains[id] or 0) + amount
end
end
end
return today
end
-- The battleground a saved match was in. Older matches saved the zone you queued from: theirs
-- is guessed from the battleground faction that gained the most.
function module.Where(m)
if m.bg and ns.IsText(m.zone, true) then
return m.zone
end
local best, most
for id, amount in pairs(m.gains or {}) do
if BG_OF[id] and (not most or amount > most) then
best, most = BG_OF[id], amount
end
end
return best or L.BATTLEGROUNDREP_UNKNOWN
end
-- Per battleground: matches, wins, time and reputation, the best reputation per hour first.
-- Rates count the whole time a match costs, not just the time inside: the match plus the time
-- until you entered it (queue, travel, loading). That gap is measured from your own history, from
-- the end of one match to the start of the next; a gap over GAP_MAX is a break, and a match without
-- a usable gap gets the median gap seen in that battleground (else in any, else DEFAULT_GAP).
-- Only the newest RECENT matches of each battleground count, so the rate follows hotfixes and
-- your current premade or win rate instead of the whole saved history.
local RECENT, GAP_MAX, DEFAULT_GAP, MIN_SECONDS = 20, 20 * 60, 120, 60
local function median(list)
if #list == 0 then
return nil
end
table.sort(list)
local mid = (#list + 1) / 2
return (list[floor(mid)] + list[math.ceil(mid)]) / 2
end
-- Each usable match with its battleground name and the gap before it (nil: not measured).
local function cycles(history)
local out, prevEnd = {}, nil
for _, m in ipairs(history) do
local seconds = m.seconds or 0
-- a match left in under a minute (deserter, crash) says nothing about the rate
if seconds >= MIN_SECONDS then
local gap
if m.start and prevEnd then
local g = m.start - prevEnd
if g >= 0 and g <= GAP_MAX then
gap = g
end
end
out[#out + 1] = { match = m, name = module.Where(m), seconds = seconds, gap = gap }
end
-- without a start time the next gap can't be measured
prevEnd = m.start and m.start + seconds or nil
end
return out
end
-- The typical gap per battleground name, and over all of them.
local function typicalGaps(list)
local byName, all = {}, {}
for _, c in ipairs(list) do
if c.gap then
byName[c.name] = byName[c.name] or {}
tinsert(byName[c.name], c.gap)
all[#all + 1] = c.gap
end
end
local out = {}
for name, gaps in pairs(byName) do
out[name] = median(gaps)
end
return out, median(all) or DEFAULT_GAP
end
local function cost(c, gaps, fallback)
return c.seconds + (c.gap or gaps[c.name] or fallback)
end
function module.ByBattleground(history)
local list = cycles(history)
local gaps, fallback = typicalGaps(list)
local by, out = {}, {}
-- newest first, so each battleground keeps its RECENT newest matches
for i = #list, 1, -1 do
local c = list[i]
local entry = by[c.name]
if not entry then
entry = { name = c.name, matches = 0, wins = 0, seconds = 0, matchSeconds = 0, rep = 0, honor = 0, hks = 0,
honorSeconds = 0, xp = 0, xpSeconds = 0 }
by[c.name] = entry
out[#out + 1] = entry
end
if entry.matches < RECENT then
local m, spent = c.match, cost(c, gaps, fallback)
entry.matches = entry.matches + 1
entry.wins = entry.wins + (m.result == "win" and 1 or 0)
entry.seconds = entry.seconds + spent
entry.matchSeconds = entry.matchSeconds + c.seconds
entry.rep = entry.rep + total(m.gains)
-- Matches saved before honor was recorded don't count toward its rate.
if m.honor then
entry.honor = entry.honor + m.honor
entry.hks = entry.hks + (m.hks or 0)
entry.honorSeconds = entry.honorSeconds + spent
end
if m.xp then
entry.xp = entry.xp + m.xp
entry.xpSeconds = entry.xpSeconds + spent
end
end
end
for _, entry in ipairs(out) do
entry.perHour = entry.seconds > 0 and entry.rep / (entry.seconds / 3600) or 0
entry.honorPerHour = entry.honorSeconds > 0 and entry.honor / (entry.honorSeconds / 3600) or nil
entry.xpPerHour = entry.xpSeconds > 0 and entry.xp / (entry.xpSeconds / 3600) or nil
entry.gap = gaps[entry.name] or fallback
end
table.sort(out, function(a, b)
if a.perHour ~= b.perHour then
return a.perHour > b.perHour
end
return a.name < b.name
end)
return out
end
-- One faction's rep per hour, over the newest RECENT matches that gave it rep, with the same
-- full-cost time as above. nil without such matches.
function module.FactionRate(id, history)
local list = cycles(history)
local gaps, fallback = typicalGaps(list)
local rep, seconds, count = 0, 0, 0
for i = #list, 1, -1 do
local c = list[i]
local amount = c.match.gains and c.match.gains[id]
if amount and amount > 0 then
rep, seconds, count = rep + amount, seconds + cost(c, gaps, fallback), count + 1
if count >= RECENT then
break
end
end
end
return seconds > 0 and rep / (seconds / 3600) or nil, count
end
-- XP still needed to the next level, and roughly how many matches (average XP of the last matches
-- that gave XP) and hours (full-cost XP rate over the newest RECENT of them).
function module.XPOutlook(now, history)
if not now then
return nil
end
local left = now.max - now.xp
local list = cycles(history)
local gaps, fallback = typicalGaps(list)
local xp, seconds, count = 0, 0, 0
for i = #list, 1, -1 do
local c = list[i]
if c.match.xp then
xp, seconds, count = xp + c.match.xp, seconds + cost(c, gaps, fallback), count + 1
if count >= RECENT then
break
end
end
end
if count == 0 or xp <= 0 then
return left
end
return left, math.ceil(left / (xp / count)), left / (xp / (seconds / 3600))
end
-- What a faction still needs to its next standing, and roughly how many matches (from the
-- average gain of the last matches that gave it rep) and hours (from its full-cost rate; today's
-- in-match pace only when no saved match gave it rep).
function module.Outlook(id, value, to, history, today)
if not (value and to) or value >= to then
return nil
end
local left = to - value
local sum, count = 0, 0
for i = #history, max(1, #history - 9), -1 do
local amount = history[i].gains and history[i].gains[id]
if amount and amount > 0 then
sum, count = sum + amount, count + 1
end
end
local matches = count > 0 and sum > 0 and math.ceil(left / (sum / count)) or nil
local hours
local rate = module.FactionRate(id, history)
if rate and rate > 0 then
hours = left / rate
else
local gained = today and today.gains[id]
if gained and gained > 0 and today.seconds > 0 then
hours = left / (gained / (today.seconds / 3600))
end
end
return left, matches, hours
end

-- The window.
local window, rows, recentRows, perRows
-- the window grows from WIDTH to fit its longest line, up to MAX_WIDTH; past that lines end in "..."
local ROW, WIDTH, MAX_WIDTH = 46, 340, 600
local function savePosition()
local x, y = window:GetCenter()
local ux, uy = UIParent:GetCenter()
if ns.IsNumber(x) and ns.IsNumber(ux) then
module.db.x, module.db.y, module.db.moved = floor(x - ux + 0.5), floor(y - uy + 0.5), true
end
end
local function standingName(standing)
return _G["FACTION_STANDING_LABEL" .. tostring(standing)] or tostring(standing or "?")
end
local function newFactionRow(parent)
local row = CreateFrame("Frame", nil, parent)
row:SetSize(WIDTH - 24, ROW)
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(32, 32)
row.icon:SetPoint("TOPLEFT", 0, -2)
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, 0)
row.gain = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
row.gain:SetPoint("TOPRIGHT", 0, -2)
-- a long faction name ends in "..." before the gain instead of running under it
row.name:SetPoint("TOPRIGHT", row.gain, "TOPLEFT", -6, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.bar = CreateFrame("StatusBar", nil, row)
row.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
row.bar:SetStatusBarColor(0, 0.6, 0.1)
row.bar:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
row.bar:SetPoint("RIGHT", row, "RIGHT", 0, 0)
row.bar:SetHeight(12)
row.bar.back = row.bar:CreateTexture(nil, "BACKGROUND")
row.bar.back:SetAllPoints()
row.bar.back:SetColorTexture(0, 0, 0, 0.5)
row.bar.text = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.bar.text:SetPoint("CENTER")
row.note = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.note:SetTextColor(0.8, 0.8, 0.8)
row.note:SetPoint("TOPLEFT", row.bar, "BOTTOMLEFT", 0, -2)
row.note:SetPoint("RIGHT", row, "RIGHT", 0, 0)
row.note:SetJustifyH("LEFT")
row.note:SetWordWrap(false)
return row
end
local function makeWindow()
local f = CreateFrame("Frame", "MyForeverSuiteBattlegroundRep", UIParent)
f:SetSize(WIDTH, 200)
f:SetFrameStrata("HIGH")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(self)
self:StopMovingOrSizing()
savePosition()
end)
f.box = ns.Frames.StyledBox(f)
f.box:SetAllPoints()
ns.Frames.StyleBox(f.box, true, 92)
-- Everything shown goes on a frame inside the box, so it always draws above the box's background. (A
-- sibling one level up lost that when the game re-leveled the window on raising it: the background
-- then covered every text and the window looked empty.)
f.content = CreateFrame("Frame", nil, f.box)
f.content:SetFrameLevel(f.box:GetFrameLevel() + 10)
f.content:SetAllPoints(f)
f.title = f.content:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
f.title:SetPoint("TOPLEFT", 12, -10)
f.title:SetPoint("TOPRIGHT", -28, -10)
f.title:SetJustifyH("LEFT")
f.title:SetWordWrap(false)
f.close = CreateFrame("Button", nil, f.content, "UIPanelCloseButton")
f.close:SetPoint("TOPRIGHT", 2, 2)
-- The game's close button hides its parent, which is the text layer here: close the whole window.
f.close:SetScript("OnClick", function()
f:Hide()
end)
f.summary = f.content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.summary:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -4)
f.summary:SetPoint("RIGHT", -12, 0)
f.summary:SetJustifyH("LEFT")
f.summary:SetWordWrap(false)
f.recentTitle = f.content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
f.recentTitle:SetText(L.BATTLEGROUNDREP_RECENT)
f.marks = f.content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.marks:SetJustifyH("LEFT")
f:Hide()
table.insert(_G.UISpecialFrames, "MyForeverSuiteBattlegroundRep")
f.perTitle = f.content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
f.level = f.content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.level:SetJustifyH("LEFT")
f.level:SetWordWrap(false)
f.perTitle:SetText(L.BATTLEGROUNDREP_PER_BG)
rows, recentRows, perRows = {}, {}, {}
return f
end
local function resultText(result)
if result == "win" then
return "|cff40ff40" .. L.BATTLEGROUNDREP_WIN .. "|r"
elseif result == "loss" then
return "|cffff4040" .. L.BATTLEGROUNDREP_LOSS .. "|r"
elseif result == "draw" then
return L.BATTLEGROUNDREP_DRAW
elseif result == "playing" then
return "|cffffd200" .. L.BATTLEGROUNDREP_PLAYING .. "|r"
end
return ""
end
local function itemIcon(item)
local C = _G.C_Item
local icon = C and C.GetItemIconByID and C.GetItemIconByID(item)
return icon or "Interface\\Icons\\INV_BannerPVP_0" .. (side() == "Horde" and "1" or "2")
end
local function signed(n)
return (n > 0 and "+" or "") .. number(n)
end
-- Shows a match (or, with none, just your standings).
local function show(match)
window = window or makeWindow()
local history = module.db.history
local today = module.Today(history)
if match then
window.title:SetText(format("%s  %s", module.Where(match), resultText(match.result)))
window.summary:SetText(format(L.BATTLEGROUNDREP_SUMMARY, clock(match.seconds or 0),
signed(total(match.gains)), today.matches, signed(total(today.gains))))
else
window.title:SetText(L.BATTLEGROUNDREP_TITLE)
window.summary:SetText(format(L.BATTLEGROUNDREP_TODAY, today.matches, signed(total(today.gains))))
end
local y = -48
local shown = 0
local where = match and module.Where(match)
-- Every line stays on one line; the window grows to the widest of them (see the end).
local widest = 12 + ns.Text.Width(window.summary)
for _, id in ipairs(tracked()) do
local now = info(id)
local gain = match and match.gains and match.gains[id]
-- After a match only that battleground's faction (and any other that gained) is listed, which keeps
-- the window small; opened by hand it lists them all.
if now and (gain or not match or BG_OF[id] == where) then
shown = shown + 1
local row = rows[shown] or newFactionRow(window.content)
rows[shown] = row
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 12, y)
row.icon:SetTexture(itemIcon(MARK_OF[id] or MARKS[1]))
row.name:SetText(format("%s  |cffffffff%s|r", now.name, standingName(now.standing)))
row.gain:SetText(gain and signed(gain) or "")
local from, to = now.from or 0, now.to or (now.value + 1)
row.bar:SetMinMaxValues(0, max(1, to - from))
row.bar:SetValue(max(0, now.value - from))
row.bar.text:SetText(format("%s / %s", number(now.value - from), number(to - from)))
local left, matches, hours = module.Outlook(id, now.value, now.to, history, today)
local parts = {}
if today.gains[id] and not match then
parts[#parts + 1] = format(L.BATTLEGROUNDREP_TODAY_GAIN, signed(today.gains[id]))
end
if left then
parts[#parts + 1] = format(L.BATTLEGROUNDREP_LEFT, number(left))
if matches then
parts[#parts + 1] = format(L.BATTLEGROUNDREP_MATCHES, matches)
end
if hours then
parts[#parts + 1] = format(L.BATTLEGROUNDREP_HOURS, hours)
end
end
row.note:SetText(table.concat(parts, "  ·  "))
-- the note starts after the 32 px icon and its 6 px gap, inside the 12 px window margin
widest = max(widest, 12 + 38 + ns.Text.Width(row.note), 12 + 38 + ns.Text.Width(row.name) + 6
+ ns.Text.Width(row.gain))
row:Show()
y = y - ROW - 4
end
end
for i = shown + 1, #rows do
rows[i]:Hide()
end
-- Marks of Honor.
local counts = {}
local GetItemCount = _G.C_Item and _G.C_Item.GetItemCount or api("GetItemCount")
for _, item in ipairs(MARKS) do
local count = GetItemCount and GetItemCount(item, true) or 0
counts[#counts + 1] = format("|T%s:14|t %d", itemIcon(item), ns.IsNumber(count) and count or 0)
end
window.marks:ClearAllPoints()
window.marks:SetPoint("TOPLEFT", 12, y - 2)
window.marks:SetPoint("TOPRIGHT", -12, y - 2)
window.marks:SetWordWrap(false)
window.marks:SetText(L.BATTLEGROUNDREP_MARKS .. "  " .. table.concat(counts, "   "))
widest = max(widest, 12 + ns.Text.Width(window.marks))
y = y - 22
-- The next level, once matches with XP are saved (module.xpNow: defined further down).
local xpLeft, xpMatches, xpHours = module.XPOutlook(module.xpNow and module.xpNow(), history)
window.level:SetShown(xpMatches ~= nil)
if xpMatches then
window.level:ClearAllPoints()
window.level:SetPoint("TOPLEFT", 12, y + 4)
window.level:SetPoint("TOPRIGHT", -12, y + 4)
window.level:SetText(format(L.BATTLEGROUNDREP_LEVEL, number(xpLeft), xpMatches, xpHours))
widest = max(widest, 12 + ns.Text.Width(window.level))
y = y - 16
end
-- Reputation per battleground.
local per = module.ByBattleground(history)
window.perTitle:ClearAllPoints()
window.perTitle:SetPoint("TOPLEFT", 12, y)
window.perTitle:SetShown(#per > 0)
if #per > 0 then
y = y - 16
end
local used = 0
local function perLine(text, indent)
used = used + 1
local line = perRows[used] or window.content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
perRows[used] = line
line:ClearAllPoints()
line:SetPoint("TOPLEFT", indent, y)
line:SetPoint("TOPRIGHT", -12, y)
line:SetJustifyH("LEFT")
line:SetWordWrap(false)
line:SetText(text)
widest = max(widest, indent + ns.Text.Width(line))
line:Show()
y = y - 14
end
-- one line per battleground: rep and honor per hour, wins
for _, entry in ipairs(per) do
perLine(format(L.BATTLEGROUNDREP_PER_LINE, entry.name, number(entry.perHour), entry.wins, entry.matches)
.. (entry.honorPerHour and format(L.BATTLEGROUNDREP_PER_HONOR, number(entry.honorPerHour)) or "")
.. (entry.xpPerHour and format(L.BATTLEGROUNDREP_PER_XP, number(entry.xpPerHour)) or ""), 16)
end
for i = used + 1, #perRows do
perRows[i]:Hide()
end
if #per > 0 then
y = y - 6
end
-- Recent matches.
window.recentTitle:ClearAllPoints()
window.recentTitle:SetPoint("TOPLEFT", 12, y)
y = y - 16
local recent = 0
-- the last 5; today's show the time, older ones the date
local todayKey = date("%d.%m.")
for i = #history, max(1, #history - 4), -1 do
local m = history[i]
recent = recent + 1
local line = recentRows[recent] or window.content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
recentRows[recent] = line
line:ClearAllPoints()
line:SetPoint("TOPLEFT", 16, y)
line:SetPoint("TOPRIGHT", -12, y)
line:SetJustifyH("LEFT")
line:SetWordWrap(false)
local day = date("%d.%m.", m.start or 0)
line:SetText(format("%s  %s  %s  %s  %s", day == todayKey and date("%H:%M", m.start or 0) or day, module.Where(m),
resultText(m.result), clock(m.seconds or 0), signed(total(m.gains)))
.. (m.honor and format(L.BATTLEGROUNDREP_RECENT_HONOR, number(m.honor)) or ""))
widest = max(widest, 16 + ns.Text.Width(line))
line:Show()
y = y - 14
end
for i = recent + 1, #recentRows do
recentRows[i]:Hide()
end
window.recentTitle:SetShown(recent > 0)
window:SetHeight(-y + 12)
local width = min(MAX_WIDTH, max(WIDTH, widest + 12))
window:SetWidth(width)
for i = 1, shown do
rows[i]:SetWidth(width - 24)
end
window:ClearAllPoints()
window:SetPoint("CENTER", UIParent, "CENTER", module.db.x or 0, module.db.y or 120)
window:Show()
window.content:Show()
-- The background template has frames of its own (border, fill) that can share the text's frame level
-- and then draw over it, leaving the window empty: keep the text well above them, each time it opens.
window.content:SetFrameLevel(window.box:GetFrameLevel() + 10)
end
module.show = show

-- The battleground's own name, from the instance (the zone text can still be the one you queued
-- from while the battleground loads).
local function battlegroundName()
local GetInstanceInfo = api("GetInstanceInfo")
if GetInstanceInfo then
local ok, name, kind = pcall(GetInstanceInfo)
if ok and kind == "pvp" and ns.IsText(name, true) then
return name
end
end
local zone = GetRealZoneText()
return ns.IsText(zone, true) and zone or nil
end
module.battlegroundName = battlegroundName
-- Honor and honorable kills: your line on the scoreboard, else today's totals then against now.
local function sessionHonor()
local GetPVPSessionStats = api("GetPVPSessionStats")
if not GetPVPSessionStats then
return nil
end
local ok, hks, honor = pcall(GetPVPSessionStats)
if ok and ns.IsNumber(hks) and ns.IsNumber(honor) then
return { hks = hks, honor = honor }
end
end
local function scoreboardHonor()
local C = _G.C_PvP
local guid = _G.UnitGUID and _G.UnitGUID("player")
if not (C and C.GetScoreInfoByPlayerGuid and ns.IsText(guid, true)) then
return nil
end
local ok, info = pcall(C.GetScoreInfoByPlayerGuid, guid)
if ok and type(info) == "table" and ns.IsNumber(info.honorGained) then
return { honor = info.honorGained, hks = ns.IsNumber(info.honorableKills) and info.honorableKills or nil }
end
end
function module.HonorGained(before, after, board)
local honor, hks
if before and after and after.honor >= before.honor then
honor, hks = after.honor - before.honor, after.hks - before.hks
end
if board then
honor = max(honor or 0, board.honor)
hks = board.hks or hks
end
return honor, hks
end
-- Experience: level, XP and the level's XP need, read at the start and end of a match.
local function xpNow()
local UnitLevel, UnitXP, UnitXPMax = api("UnitLevel"), api("UnitXP"), api("UnitXPMax")
if not (UnitLevel and UnitXP and UnitXPMax) then
return nil
end
local level, xp, need = UnitLevel("player"), UnitXP("player"), UnitXPMax("player")
if ns.IsNumber(level) and ns.IsNumber(xp) and ns.IsNumber(need) and need > 0 then
return { level = level, xp = xp, max = need }
end
end
module.xpNow = xpNow
-- XP earned between two snapshots, across at most one level-up; nil when it can't be told.
function module.XPGained(before, after)
if not (before and after) then
return nil
end
if after.level == before.level and after.xp >= before.xp then
return after.xp - before.xp
end
if after.level == before.level + 1 then
return before.max - before.xp + after.xp
end
end
-- Matches.
local match
local function inBattleground()
local inside, kind = IsInInstance()
return ns.IsTrue(inside) and kind == "pvp"
end
local function winner()
local GetBattlefieldWinner = api("GetBattlefieldWinner")
if not GetBattlefieldWinner then
return nil
end
local ok, side = pcall(GetBattlefieldWinner)
if not ok or side == nil then
return nil
end
if side == 255 then
return "draw"
end
local mine = UnitFactionGroup("player") == "Horde" and 0 or 1
return side == mine and "win" or "loss"
end
local function say(record)
if not module.db.chat then
return
end
local parts = {}
for id, amount in pairs(record.gains) do
local now = info(id)
if now then
parts[#parts + 1] = format("%s %s (%s)", signed(amount), now.name, standingName(now.standing))
end
end
module:Print(format(L.BATTLEGROUNDREP_CHAT_LINE, module.Where(record), resultText(record.result),
#parts > 0 and table.concat(parts, ", ") or L.BATTLEGROUNDREP_NO_REP))
end
-- Saves the match (once: a later call brings the same entry up to date) and shows it.
local function finish(leaving)
if not match then
return
end
local history = module.db.history
local record = match.record
if not record then
record = { zone = match.zone, bg = true, start = match.start }
match.record = record
tinsert(history, record)
while #history > module.db.keep do
tremove(history, 1)
end
end
record.zone = match.zone or record.zone
record.result = match.result or winner() or record.result
record.seconds = (match.finish or time()) - (match.start or time())
record.gains = module.Gains(match.before, snapshot(tracked()))
local honor, hks = module.HonorGained(match.honorBefore, sessionHonor(), scoreboardHonor())
if honor then
record.honor, record.hks = honor, hks
end
-- XP only when some was earned: twinks with XP off and level 60 have nothing to rate
local xp = module.XPGained(match.xpBefore, xpNow())
if xp and xp > 0 then
record.xp = xp
end
local sum = total(record.gains)
local changed = not match.shown or sum ~= match.total
match.total = sum
if leaving and not changed then
return
end
if not match.shown then
say(record)
end
if module.db.window then
show(record)
end
match.shown = true
end
module.finish = finish
local function ended()
if not match or match.ended then
return
end
match.ended = true
match.zone = battlegroundName() or match.zone
match.result = winner()
match.finish = time()
-- The win bonus can come a moment after the match ends.
C_Timer.After(4, function() finish(false) end)
end
local function onWorld()
if inBattleground() then
if not match then
match = { zone = battlegroundName(), start = time(), before = snapshot(tracked()), honorBefore = sessionHonor(),
xpBefore = xpNow() }
else
match.zone = battlegroundName() or match.zone
end
elseif match then
finish(true)
match = nil
end
end
-- "Reputation with X increased by N.": a faction not tracked yet is learned, with where it
-- stood before this gain.
local GAIN
local function gainPattern()
if not GAIN then
local text = _G.FACTION_STANDING_INCREASED
if not ns.IsText(text) then
text = "Reputation with %s increased by %d."
end
text = text:gsub("([%%%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
GAIN = "^" .. text:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)") .. "$"
end
return GAIN
end
module.gainPattern = gainPattern
local function onFactionChange(_, message)
if not (match and ns.IsText(message)) then
return
end
local name, amount = message:match(gainPattern())
amount = tonumber(amount)
if name and amount then
local id = findByName(name)
if id and match.before[id] == nil then
local now = info(id)
if now then
match.before[id] = now.value - amount
module.db.learned[id] = true
end
end
end
if match.shown and window and window:IsShown() then
finish(false)
end
end
function module.Toggle()
if not module.enabled then
return
end
if window and window:IsShown() then
window:Hide()
return
end
if match then
local gains = module.Gains(match.before, snapshot(tracked()))
show({ zone = battlegroundName() or match.zone, bg = true, result = "playing", seconds = time() - match.start, gains = gains })
else
show(module.db.history[#module.db.history])
end
end
local function slash(text)
if ns.IsText(text) and text:lower():match("^%s*reset") then
wipe(module.db.history)
module:Print(L.BATTLEGROUNDREP_CLEARED)
return
end
module.Toggle()
end

module.actions = {
{ name = L.BATTLEGROUNDREP_OPEN, button = L.BATTLEGROUNDREP_OPEN_BUTTON, description = L.BATTLEGROUNDREP_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.BATTLEGROUNDREP_MACRO_WHAT, "BG Rep - MFS", "INV_BannerPVP_02", "/bgrep"),
{ name = L.BATTLEGROUNDREP_RESET, button = L.BATTLEGROUNDREP_RESET_BUTTON, description = L.BATTLEGROUNDREP_RESET_DESC,
confirm = L.BATTLEGROUNDREP_RESET_CONFIRM, fn = function() slash("reset") end },
}
function module:OnEnable()
self:On("PLAYER_ENTERING_WORLD", onWorld)
if ns.HasEvent("PVP_MATCH_COMPLETE") then
self:On("PVP_MATCH_COMPLETE", ended)
end
self:On("UPDATE_BATTLEFIELD_STATUS", function()
if match and winner() then
ended()
end
end)
self:On("CHAT_MSG_COMBAT_FACTION_CHANGE", onFactionChange)
ns.Slash.Add("MFSBGREP", "/bgrep", slash, L.BATTLEGROUNDREP_SLASH_HELP)
onWorld()
end
function module:OnDisable()
ns.Slash.Remove("MFSBGREP", "/bgrep")
if window then
window:Hide()
end
end
