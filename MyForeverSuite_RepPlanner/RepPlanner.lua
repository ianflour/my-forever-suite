local _, ns = ...
-- Reputation Planner: for each faction, where you stand, how far it is to the next standing and to
-- Exalted, the ways to farm it from community guides (with what your bags already hold), and from
-- QuestieDB the quests that give it: in your log, ready to pick up now, and those for later.
local _G, pairs, ipairs, type, format, floor, ceil, min, max, sort, concat = _G, pairs, ipairs, type,
string.format, math.floor, math.ceil, math.min, math.max, table.sort, table.concat
local CreateFrame, C_Timer = CreateFrame, C_Timer
local L = ns.L
local QuestieDB = ns.QuestieDB
local module = ns.NewModule("RepPlanner", L.REPPLANNER_DESC, {
enabled = false,
window = {},
view = {},
})
module.title = L.REPPLANNER_TITLE
module.category = "quests"
module.added = "1.12.0"
module.perCharacter = { view = true }
QuestieDB.Require(module)
module.internal = {}
local internal = module.internal

-- Standings: the client's reaction 1 (Hated) to 8 (Exalted), and where each starts.
local STANDING_START = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
local EXALTED_START = 42000
internal.STANDING_START = STANDING_START
local function standingName(reaction)
local name = _G["FACTION_STANDING_LABEL" .. (reaction or 4)]
return type(name) == "string" and name or L["REPPLANNER_STANDING_" .. (reaction or 4)]
end
internal.standingName = standingName
-- Factions only one side can raise (those not listed are open to both or follow your race).
local SIDE = {
[72] = "Alliance", [47] = "Alliance", [69] = "Alliance", [54] = "Alliance", [730] = "Alliance", [890] = "Alliance",
[509] = "Alliance", [589] = "Alliance", [471] = "Alliance", [2586] = "Alliance", [2740] = "Alliance",
[2779] = "Alliance", [2799] = "Alliance", [2826] = "Alliance",
[76] = "Horde", [68] = "Horde", [81] = "Horde", [530] = "Horde", [729] = "Horde", [889] = "Horde", [510] = "Horde",
[630] = "Horde", [2587] = "Horde", [2787] = "Horde", [2778] = "Horde", [2798] = "Horde", [2782] = "Horde",
}
-- Rows of the reputation list that aren't factions you raise.
local SKIP = { [67] = true, [469] = true, [891] = true, [892] = true, [169] = true, [709] = true, [2800] = true,
[2801] = true, [2802] = true, [2807] = true }
local NEW_FROM = 2586

-- A faction's standing: name, reaction, value (total), from and to (the bar).
function internal.Info(factionID)
local R = _G.C_Reputation
if R and R.GetFactionDataByID then
local ok, data = pcall(R.GetFactionDataByID, factionID)
if ok and type(data) == "table" and ns.IsText(data.name, true) then
return { id = factionID, name = data.name, reaction = data.reaction or 4, value = data.currentStanding or 0,
from = data.currentReactionThreshold or 0, to = data.nextReactionThreshold or 0 }
end
end
-- One you haven't met yet: the game has nothing on it, so Neutral from the start.
local name = internal.NAMES and internal.NAMES[factionID]
if name then
return { id = factionID, name = name, reaction = 4, value = 0, from = 0, to = 3000, unmet = true }
end
return nil
end
-- How far: to the next standing and to Exalted.
function internal.Distance(info)
local toNext = info.reaction < 8 and max(0, (info.to or 0) - info.value) or 0
local toExalted = max(0, EXALTED_START - info.value)
return toNext, toExalted
end
local function mySide()
local side = UnitFactionGroup and UnitFactionGroup("player")
return side == "Horde" and "Horde" or "Alliance"
end
function internal.ForMe(factionID)
local side = SIDE[factionID]
return not side or side == mySide()
end
-- The factions to list: those with guide methods and those QuestieDB has quests for.
function internal.Factions()
local seen, list = {}, {}
local function add(factionID)
if not seen[factionID] and not SKIP[factionID] and internal.ForMe(factionID) then
seen[factionID] = true
local info = internal.Info(factionID)
if info then
info.new = factionID >= NEW_FROM
list[#list + 1] = info
end
end
end
for factionID in pairs(internal.METHODS or {}) do
add(factionID)
end
for _, factionID in ipairs(QuestieDB.ReputationFactions()) do
add(factionID)
end
sort(list, function(a, b)
if a.new ~= b.new then
return a.new
end
return a.name < b.name
end)
return list
end

-- Items by name (from QuestieDB), counted in your bags and bank.
local itemIDs = {}
function internal.ItemCount(name)
local ids = itemIDs[name]
if not ids then
ids = QuestieDB.IdsByName("Item", name) or {}
itemIDs[name] = ids
end
local count = 0
local C_Item = _G.C_Item
local get = C_Item and C_Item.GetItemCount or _G.GetItemCount
for _, itemID in ipairs(ids) do
local n = get and get(itemID, true)
count = count + (ns.IsNumber(n) and n or 0)
end
return count, #ids > 0
end
-- The lowest auction price of an item by name (any of its ids), or nil.
function internal.ItemPrice(name)
internal.ItemCount(name)
local best
for _, itemID in ipairs(itemIDs[name] or {}) do
local each = ns.Prices.Auction(itemID)
if each and (not best or each < best) then
best = each
end
end
return best
end
-- What a turn-in method adds up to: what your items are worth now, and how many it takes to the
-- next standing and to Exalted (or to its cap).
function internal.TurnIns(method, info)
if not (method.amount and method.per and method.item) then
return nil
end
local have = internal.ItemCount(method.item)
local ready = floor(have / method.per)
local toNext, toExalted = internal.Distance(info)
if method.cap then
toExalted = max(0, STANDING_START[method.cap] - info.value)
if info.reaction >= method.cap then
toNext = 0
end
end
local function turns(points)
return ceil(points / method.amount)
end
local sums = { have = have, ready = ready, worth = ready * method.amount, nextTurns = turns(toNext),
nextItems = turns(toNext) * method.per, allTurns = turns(toExalted), allItems = turns(toExalted) * method.per }
-- At auction prices: copper per reputation, and what buying the rest costs (soulbound items have none).
local each = internal.ItemPrice(method.item)
if each then
sums.each = each
sums.perRep = each * method.per / method.amount
sums.buyNext = max(0, sums.nextItems - have) * each
sums.buyAll = max(0, sums.allItems - have) * each
end
return sums
end
local function stopped(method, info)
return method.cap ~= nil and info.reaction >= method.cap
end
internal.Stopped = stopped

-- QuestieDB quests for a faction, sorted: in your log, now, later.
local REASON_TEXT = {
level = "REPPLANNER_LATER_LEVEL", prerequisite = "REPPLANNER_LATER_BEFORE", skill = "REPPLANNER_LATER_SKILL",
}
function internal.Quests(factionID)
local entries = QuestieDB.ReputationQuests(factionID)
if not entries then
return nil
end
local out = { log = {}, now = {}, later = {}, done = 0, nowTotal = 0, laterTotal = 0, logTotal = 0 }
for _, entry in ipairs(entries) do
local quest = QuestieDB.Quest(entry.quest)
if quest then
local kind, why, detail = QuestieDB.Availability(entry.quest, quest)
local item = { id = entry.quest, quest = quest, amount = entry.amount, kind = kind, why = why, detail = detail }
if why == "log" then
out.log[#out.log + 1] = item
out.logTotal = out.logTotal + entry.amount
elseif kind then
out.now[#out.now + 1] = item
out.nowTotal = out.nowTotal + entry.amount
elseif REASON_TEXT[why] then
out.later[#out.later + 1] = item
out.laterTotal = out.laterTotal + entry.amount
elseif why == "done" then
out.done = out.done + 1
end
end
end
local function byAmount(a, b)
if a.amount ~= b.amount then
return a.amount > b.amount
end
return a.id < b.id
end
sort(out.log, byAmount)
sort(out.now, byAmount)
sort(out.later, function(a, b)
local la, lb = a.quest.requiredLevel or 0, b.quest.requiredLevel or 0
if la ~= lb then
return la < lb
end
return byAmount(a, b)
end)
return out
end
-- Where a quest starts: the giver's name and a spot (the one in your zone when it has one).
function internal.Giver(quest)
local here = _G.C_Map.GetBestMapForUnit and _G.C_Map.GetBestMapForUnit("player")
local function spotOf(entity, kind)
if not entity then
return nil
end
local pick
for _, spot in ipairs(entity.spawns or {}) do
if spot.uiMapID == here then
pick = spot
break
end
pick = pick or spot
end
return { name = entity.name or "?", kind = kind, map = pick and pick.uiMapID, x = pick and pick.x, y = pick and pick.y }
end
local starters = quest.starters or {}
if starters.npcs and starters.npcs[1] then
return spotOf(QuestieDB.Npc(starters.npcs[1]), "npc")
end
if starters.objects and starters.objects[1] then
return spotOf(QuestieDB.Object(starters.objects[1]), "object")
end
if starters.items and starters.items[1] then
local item = QuestieDB.Item(starters.items[1])
return { name = item and item.name or "?", kind = "item" }
end
return nil
end
local function mapName(mapID)
local info = mapID and _G.C_Map.GetMapInfo(mapID)
return info and info.name or nil
end
local function questLine(item)
local quest = item.quest
local title = ns.Quests.Title(item.id) or quest.name or ("#" .. item.id)
local level = quest.level
local text = format("|cff40ff40+%s|r  %s%s", ns.Text.Number(item.amount),
level and level > 0 and (ns.Quests.LevelTag(item.id, level) .. " ") or "", title)
if item.kind == "repeatable" then
text = text .. " " .. L.REPPLANNER_REPEATABLE
end
local buy = internal.QuestItemPrices(quest)
if buy then
text = text .. "  |cffffd100" .. buy .. "|r"
end
return text
end
internal.QuestLine = questLine
-- The items a quest asks for that sell at auction, with their price each (QuestieDB doesn't say
-- how many it wants): "AH: Linen Cloth 12s, ...", or nil.
function internal.QuestItemPrices(quest)
local parts = {}
for _, objective in ipairs(quest.objectives or {}) do
if objective.kind == "item" and objective.id then
local each = ns.Prices.Auction(objective.id)
if each then
local name = _G.C_Item.GetItemNameByID(objective.id)
parts[#parts + 1] = format("%s %s", ns.IsText(name, true) and name or ("item:" .. objective.id),
ns.Money(floor(each)))
end
end
end
if #parts == 0 then
return nil
end
return format(L.REPPLANNER_QUEST_AH, concat(parts, ", "))
end
local function laterNote(item)
if item.why == "level" then
return format(L.REPPLANNER_LATER_LEVEL, item.detail or 0)
elseif item.why == "prerequisite" then
local before = item.detail and QuestieDB.Quest(item.detail)
return format(L.REPPLANNER_LATER_BEFORE, before and before.name or ("#" .. tostring(item.detail)))
end
return L.REPPLANNER_LATER_SKILL
end
internal.LaterNote = laterNote

-- The detail lines for one faction: { text, font?, color?, indent?, click? } in order.
local MAX_NOW, MAX_LATER = 40, 15
local KIND = {
kill = "REPPLANNER_KIND_KILL", turnin = "REPPLANNER_KIND_TURNIN", raid = "REPPLANNER_KIND_RAID",
battleground = "REPPLANNER_KIND_BATTLEGROUND", writ = "REPPLANNER_KIND_WRIT", quests = "REPPLANNER_KIND_QUESTS",
other = "REPPLANNER_KIND_OTHER",
}
internal.SOURCE_ORDER = { "CC", "ZK", "WM", "BT", "SC", "LP" }
local GRAY, ORANGE, GREEN, WHITE = { 0.55, 0.55, 0.55 }, { 1, 0.6, 0.2 }, { 0.25, 1, 0.25 }, { 0.9, 0.9, 0.9 }
local GOLD = { 1, 0.82, 0 }
internal.COLORS = { GRAY = GRAY, ORANGE = ORANGE, GREEN = GREEN, WHITE = WHITE, GOLD = GOLD }
function internal.Lines(info)
local lines = {}
local function add(text, color, indent, click, font)
lines[#lines + 1] = { text = text, color = color, indent = indent or 0, click = click, font = font }
end
local toNext, toExalted = internal.Distance(info)
if info.reaction >= 8 then
add(L.REPPLANNER_EXALTED_DONE, GREEN)
else
add(format(L.REPPLANNER_TO_NEXT, ns.Text.Number(toNext), standingName(info.reaction + 1),
ns.Text.Number(toExalted)), WHITE)
end
-- Guide methods.
local methods = internal.METHODS and internal.METHODS[info.id]
if methods then
add(L.REPPLANNER_HEAD_GUIDES, nil, 0, nil, "GameFontNormalLarge")
for _, method in ipairs(methods) do
if not method.side or method.side == mySide() then
local tag = L[KIND[method.kind] or KIND.other]
local text = tag .. method.text
if method.item and method.amount and method.per then
text = format("%s %s", text, format(L.REPPLANNER_TURNIN_RATE, ns.Text.Number(method.amount), method.per,
method.item))
end
local color = WHITE
if stopped(method, info) then
text = text .. " " .. format(L.REPPLANNER_STOPPED, standingName(method.cap))
color = GRAY
elseif method.cap then
text = text .. " " .. format(L.REPPLANNER_STOPS_AT, standingName(method.cap))
end
if method.unsure then
text = text .. " " .. L.REPPLANNER_UNSURE
end
add(text, color, 8)
local sums = not stopped(method, info) and info.reaction < 8 and internal.TurnIns(method, info)
if sums then
add(format(L.REPPLANNER_TURNIN_HAVE, sums.have, method.item, sums.ready, ns.Text.Number(sums.worth)),
GREEN, 24)
add(format(L.REPPLANNER_TURNIN_NEED, sums.nextTurns, sums.nextItems, standingName(info.reaction + 1),
sums.allTurns, sums.allItems, standingName(method.cap or 8)), WHITE, 24)
if sums.each then
add(format(L.REPPLANNER_TURNIN_PRICE, ns.Money(floor(sums.each)), ns.Money(floor(sums.perRep + 0.5)),
ns.Money(floor(sums.buyNext)), standingName(info.reaction + 1), ns.Money(floor(sums.buyAll))), GOLD, 24)
end
end
add(format(L.REPPLANNER_SOURCE, method.src), GRAY, 24, nil, "GameFontDisableSmall")
end
end
end
local guides = {}
for _, key in ipairs(internal.SOURCE_ORDER) do
local source = internal.SOURCES and internal.SOURCES[key]
if source then
for _, method in ipairs(methods or {}) do
if method.src and method.src:find(key, 1, true) then
guides[#guides + 1] = format("%s = %s, %s (%s)", key, source[1], source[2], source[3])
break
end
end
end
end
if #guides > 0 then
add(format(L.REPPLANNER_GUIDES_FROM, concat(guides, "; ")), GRAY, 8, nil, "GameFontDisableSmall")
end
if internal.SupplyLines then
internal.SupplyLines(info, add)
end
-- QuestieDB quests.
local quests = internal.Quests(info.id)
if not quests then
add(L.REPPLANNER_INDEXING, GRAY)
return lines
end
add(format(L.REPPLANNER_HEAD_QUESTS, ns.Text.Number(quests.nowTotal), #quests.now,
ns.Text.Number(quests.laterTotal), #quests.later, quests.done), nil, 0, nil, "GameFontNormalLarge")
if #quests.log > 0 then
add(L.REPPLANNER_HEAD_LOG, ORANGE, 4)
for _, item in ipairs(quests.log) do
add(questLine(item), WHITE, 12, item)
end
end
if #quests.now > 0 then
add(L.REPPLANNER_HEAD_NOW, ORANGE, 4)
for i = 1, min(#quests.now, MAX_NOW) do
local item = quests.now[i]
local giver = internal.Giver(item.quest)
local where = giver and (giver.name .. (mapName(giver.map) and (", " .. mapName(giver.map)) or "")) or nil
add(questLine(item) .. (where and ("  |cff999999" .. where .. "|r") or ""), WHITE, 12, item)
end
if #quests.now > MAX_NOW then
add(format(L.REPPLANNER_MORE, #quests.now - MAX_NOW), GRAY, 12)
end
end
if #quests.later > 0 then
add(L.REPPLANNER_HEAD_LATER, ORANGE, 4)
for i = 1, min(#quests.later, MAX_LATER) do
local item = quests.later[i]
add(questLine(item) .. "  |cff999999" .. laterNote(item) .. "|r", GRAY, 12, item)
end
if #quests.later > MAX_LATER then
add(format(L.REPPLANNER_MORE, #quests.later - MAX_LATER), GRAY, 12)
end
end
if #quests.log + #quests.now + #quests.later == 0 then
add(L.REPPLANNER_NO_QUESTS, GRAY, 12)
end
return lines
end

-- QuestieDB's reputation index builds a few hundred quests a frame the first time it's needed.
local STEP = 400
local indexing
local progress = 0
local redraw
function internal.Index()
if indexing then
return
end
local done, part = QuestieDB.IndexReputation(STEP)
if done then
return
end
progress = part or 0
indexing = C_Timer.NewTicker(0, function(ticker)
local finished, fraction = QuestieDB.IndexReputation(STEP)
progress = fraction or progress
if finished or not module.enabled then
ticker:Cancel()
indexing = nil
end
if redraw then
redraw()
end
end)
end
function internal.Progress()
return indexing and progress or nil
end

-- The window.
local window
local NAV_WIDTH, ROW = 230, 18
local navRows, detailRows = {}, {}
local navOffset = 0
local factions = {}
local function selectedFaction()
local view = module.db.view
for _, info in ipairs(factions) do
if info.id == view.selected then
return info
end
end
return factions[1]
end
local function navRow(i)
local row = navRows[i]
if not row then
row = CreateFrame("Button", nil, window.nav)
row:SetHeight(ROW)
row:SetPoint("LEFT", 2, 0)
row:SetPoint("RIGHT", -2, 0)
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.name:SetPoint("LEFT", 4, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.standing = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
row.standing:SetPoint("RIGHT", -4, 0)
row.name:SetPoint("RIGHT", row.standing, "LEFT", -4, 0)
row.selected = row:CreateTexture(nil, "BACKGROUND")
row.selected:SetAllPoints()
row.selected:SetColorTexture(1, 0.82, 0, 0.15)
local hover = row:CreateTexture(nil, "HIGHLIGHT")
hover:SetAllPoints()
hover:SetColorTexture(1, 1, 1, 0.08)
row:SetScript("OnClick", function(self)
if self.info then
module.db.view.selected = self.info.id
redraw()
end
end)
navRows[i] = row
end
return row
end
local function standingColor(reaction)
local colors = _G.FACTION_BAR_COLORS
local color = colors and colors[reaction]
if color then
return color.r, color.g, color.b
end
return 0.8, 0.8, 0.8
end
local function drawNav()
local view = module.db.view
local shown = {}
local lastNew
for _, info in ipairs(factions) do
if not (view.hideExalted and info.reaction >= 8) then
if lastNew ~= info.new then
lastNew = info.new
shown[#shown + 1] = { header = info.new and L.REPPLANNER_GROUP_NEW or L.REPPLANNER_GROUP_CLASSIC }
end
shown[#shown + 1] = info
end
end
local fits = max(1, floor((window.nav:GetHeight() or 300) / ROW))
navOffset = max(0, min(navOffset, #shown - fits))
local current = selectedFaction()
for i = 1, fits do
local entry = shown[navOffset + i]
local row = navRow(i)
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 2, -(i - 1) * ROW)
row:SetPoint("TOPRIGHT", -2, -(i - 1) * ROW)
if entry then
row:Show()
if entry.header then
row.info = nil
row.name:SetText("|cffffd100" .. entry.header .. "|r")
row.standing:SetText("")
row.selected:Hide()
else
row.info = entry
row.name:SetText(entry.name)
row.standing:SetText(entry.unmet and L.REPPLANNER_UNMET or standingName(entry.reaction))
row.standing:SetTextColor(standingColor(entry.reaction))
row.selected:SetShown(current and current.id == entry.id or false)
end
else
row:Hide()
row.info = nil
end
end
for i = fits + 1, #navRows do
navRows[i]:Hide()
end
end
local function onDetailClick(row)
local item = row.item
local giver = item and item.quest and internal.Giver(item.quest)
if giver and giver.map then
ns.WorldMap.SetWaypoint(giver.map, giver.x, giver.y, giver.name)
end
end
local function onDetailEnter(row)
local item = row.item
if not item then
return
end
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
local link = _G.GetQuestLink and _G.GetQuestLink(item.id)
if link then
GameTooltip:SetHyperlink(link)
else
GameTooltip:SetText(item.quest.name or ("#" .. item.id))
end
local giver = internal.Giver(item.quest)
if giver then
GameTooltip:AddLine(format(L.REPPLANNER_GIVER, giver.name, mapName(giver.map) or "?"), 1, 1, 1, true)
if giver.map then
GameTooltip:AddLine(L.REPPLANNER_CLICK_WAYPOINT, 0.25, 1, 0.25)
end
end
GameTooltip:Show()
end
local function detailRow(i)
local row = detailRows[i]
if not row then
row = CreateFrame("Button", nil, window.child)
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
row.text:SetPoint("TOPLEFT", 0, 0)
row.text:SetJustifyH("LEFT")
row.text:SetWordWrap(true)
row:SetScript("OnClick", onDetailClick)
row:SetScript("OnEnter", onDetailEnter)
row:SetScript("OnLeave", function() GameTooltip:Hide() end)
detailRows[i] = row
end
return row
end
-- The heading stays on one line inside the window (nav, gaps and the scroll bar take NAV_WIDTH + 52):
-- the title takes what it needs, the line after it gets the rest and ends in "...".
local function fitHead()
local room = window:GetWidth() - NAV_WIDTH - 52
local head, sub = window.head, window.headSub
head:SetWidth(max(1, min(ns.Text.Width(head) + 1, room)))
sub:SetWidth(max(1, min(ns.Text.Width(sub) + 1, room - head:GetWidth() - 10)))
end
local function drawDetail()
local info = selectedFaction()
local width = (window.child:GetWidth() or 400) - 8
local y = 0
local count = 0
if info then
window.head:SetText(info.name)
local r, g, b = standingColor(info.reaction)
local bar = info.reaction < 8 and format(" %s / %s", ns.Text.Number(info.value - (info.from or 0)),
ns.Text.Number((info.to or 0) - (info.from or 0))) or ""
window.headSub:SetText(info.unmet and L.REPPLANNER_UNMET or (standingName(info.reaction) .. bar))
window.headSub:SetTextColor(r, g, b)
local progressNow = internal.Progress()
local lines = internal.Lines(info)
if progressNow then
lines[#lines + 1] = { text = format(L.REPPLANNER_INDEXING_AT, floor(progressNow * 100)), color = GRAY,
indent = 0 }
end
for _, line in ipairs(lines) do
count = count + 1
local row = detailRow(count)
row.item = line.click
row:ClearAllPoints()
row:SetPoint("TOPLEFT", line.indent, -y)
row:SetWidth(width - line.indent)
row.text:SetFontObject(line.font or "GameFontHighlight")
row.text:SetWidth(width - line.indent)
row.text:SetText(line.text)
local color = line.color
if color then
row.text:SetTextColor(color[1], color[2], color[3])
else
row.text:SetTextColor(1, 0.82, 0)
end
row:EnableMouse(line.click ~= nil)
local height = max(14, row.text:GetStringHeight() or 14) + (line.font == "GameFontNormalLarge" and 8 or 3)
row:SetHeight(height)
row:Show()
y = y + height
end
else
window.head:SetText(L.REPPLANNER_TITLE)
window.headSub:SetText("")
end
fitHead()
for i = count + 1, #detailRows do
detailRows[i]:Hide()
detailRows[i].item = nil
end
window.child:SetHeight(max(10, y))
end
function redraw()
if not (window and window:IsShown()) then
return
end
factions = internal.Factions()
drawNav()
drawDetail()
end
internal.Redraw = function() redraw() end
local function checkbox(text, get, set)
local box = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
box:SetSize(22, 22)
local label = box.Text or box.text
if label then
label:SetText(text)
label:SetFontObject("GameFontHighlightSmall")
end
box:SetScript("OnShow", function(self) self:SetChecked(get() and true or false) end)
box:SetScript("OnClick", function(self)
set(self:GetChecked() and true or nil)
redraw()
end)
return box
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteRepPlanner", L.REPPLANNER_TITLE, {
width = 820, height = 540, resize = { 600, 320, 1400, 1100 },
layout = function() return module.db.window end,
})
local view = module.db.view
window.navInset = ns.Frames.Inset(window)
window.navInset:SetPoint("TOPLEFT", 10, -64)
window.navInset:SetPoint("BOTTOMLEFT", 10, 34)
window.navInset:SetWidth(NAV_WIDTH)
window.nav = CreateFrame("Frame", nil, window.navInset)
window.nav:SetPoint("TOPLEFT", 4, -4)
window.nav:SetPoint("BOTTOMRIGHT", -4, 4)
window.nav:EnableMouseWheel(true)
window.nav:SetScript("OnMouseWheel", function(_, delta)
navOffset = navOffset - delta * 3
drawNav()
end)
window.head = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
window.head:SetPoint("TOPLEFT", window.navInset, "TOPRIGHT", 12, -2)
window.headSub = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
window.headSub:SetPoint("LEFT", window.head, "RIGHT", 10, 0)
window.head:SetWordWrap(false)
window.headSub:SetWordWrap(false)
local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", window.navInset, "TOPRIGHT", 8, -26)
scroll:SetPoint("BOTTOMRIGHT", -30, 34)
window.child = CreateFrame("Frame", nil, scroll)
window.child:SetSize(400, 10)
scroll:SetScrollChild(window.child)
scroll:SetScript("OnSizeChanged", function(_, width)
if ns.IsNumber(width) then
window.child:SetWidth(width)
drawDetail()
end
end)
window.hideExalted = checkbox(L.REPPLANNER_HIDE_EXALTED, function() return view.hideExalted end,
function(v) view.hideExalted = v end)
window.hideExalted:SetPoint("BOTTOMLEFT", 12, 6)
window.source = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
window.source:SetPoint("BOTTOMRIGHT", -24, 12)
window.source:SetPoint("LEFT", window.hideExalted, "RIGHT", 160, 0)
window.source:SetJustifyH("RIGHT")
window.source:SetText(L.REPPLANNER_FOOTER)
window:SetScript("OnShow", function()
QuestieDB.OnReady(internal.Index)
redraw()
end)
window:SetScript("OnSizeChanged", function()
if window:IsShown() then
redraw()
end
end)
window:Hide()
end
function module.Toggle()
if not window then
makeWindow()
end
if window:IsShown() then
window:Hide()
else
window:Show()
end
end
local redrawSoon = ns.Frames.Coalesce(function() redraw() end, 0.5, module)
module.actions = {
{ name = L.REPPLANNER_OPEN, button = L.REPPLANNER_OPEN_BUTTON, description = L.REPPLANNER_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.REPPLANNER_MACRO_WHAT, "Reps - MFS", "Achievement_Reputation_01", "/reps"),
}
function module:OnEnable()
self:On("UPDATE_FACTION", redrawSoon)
self:On("QUEST_TURNED_IN", redrawSoon)
self:On("QUEST_ACCEPTED", redrawSoon)
self:On("BAG_UPDATE_DELAYED", redrawSoon)
self:On("PLAYER_LEVEL_UP", redrawSoon)
ns.Slash.Add("MFSREPS", "/reps", function() module.Toggle() end, L.REPPLANNER_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSREPS", "/reps")
if window then
window:Hide()
end
end
