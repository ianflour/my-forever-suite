local _, ns = ...
local _G, ipairs, pairs, type, tostring = _G, ipairs, pairs, type, tostring
local format, concat, sort, max, min, floor, lower = string.format, table.concat, table.sort, math.max, math.min,
math.floor, string.lower
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local QuestieDB, WorldMap = ns.QuestieDB, ns.WorldMap
-- Quest Lines: every zone's quests for this character, as lines (each quest with everything it
-- needs first, in order, also from other zones), with what's done, in your log, open to pick up
-- now, or still locked and why. Quests, prerequisites, givers and zones from QuestieDB.
local module = ns.NewModule("QuestLines", L.QUESTLINES_DESC, {
enabled = false,
window = {},
-- Window state: the selected zone, folded groups and the filters.
view = { hideDoneLines = true },
})
module.title = L.QUESTLINES_TITLE
module.category = "quests"
module.added = "1.12.0"
module.internal = {}
local internal = module.internal

local function gray(text)
return "|cff9d9d9d" .. text .. "|r"
end
local function gold(text)
return "|cffffd200" .. text .. "|r"
end
local function green(text)
return "|cff40ff40" .. text .. "|r"
end
local MARK = {
done = "|cff40ff40[x]|r", ready = "|cff40ff40[!]|r", active = "|cffffd200[>]|r",
available = "|cffffff00[ ]|r", low = "|cffb0b0b0[ ]|r", locked = "|cff606060[ ]|r",
}

-- Quest state.
local function flagged(questID)
local Q = _G.C_QuestLog
return Q and Q.IsQuestFlaggedCompleted and ns.IsTrue(Q.IsQuestFlaggedCompleted(questID)) or false
end
internal.Flagged = flagged
local function logState(questID)
local Q = _G.C_QuestLog
local index = Q and Q.GetLogIndexForQuestID and Q.GetLogIndexForQuestID(questID)
if not ns.IsNumber(index) or index <= 0 then
return nil
end
if Q.ReadyForTurnIn and ns.IsTrue(Q.ReadyForTurnIn(questID)) or Q.IsComplete and ns.IsTrue(Q.IsComplete(questID)) then
return "ready"
end
return "active"
end
-- Whether a quest is one this character can ever do: its race and class, not repeatable, not a
-- leftover. Kept as true/false only, so the window doesn't hold every quest in memory.
local mine = {}
local function forMe(questID)
local known = mine[questID]
if known ~= nil then
return known
end
local quest = QuestieDB.Quest(questID)
local _, _, race = _G.UnitRace("player")
local _, _, class = _G.UnitClass("player")
known = quest ~= nil and not QuestieDB.Junk(quest.name) and not quest.repeatable
and not QuestieDB.Hidden(questID) and QuestieDB.Exists(questID, true) ~= false
and (not race or QuestieDB.HasRace(quest.races, race)) and (not class or QuestieDB.HasClass(quest.classes, class))
or false
mine[questID] = known
return known
end
internal.ForMe = forMe
-- One quest's state: "done", "ready", "active", "available", "low" or "locked", and for a locked
-- one why, as text.
function internal.State(questID, quest)
if flagged(questID) then
return "done"
end
local inLog = logState(questID)
if inLog then
return inLog
end
local kind, why, extra = QuestieDB.Availability(questID, quest)
if kind == "available" or kind == "repeatable" then
return "available"
elseif kind == "low" then
return "low"
end
if why == "level" then
return "locked", format(L.QUESTLINES_NEEDS_LEVEL, extra or 0)
elseif why == "prerequisite" then
local before = extra and QuestieDB.Quest(extra)
return "locked", format(L.QUESTLINES_NEEDS_QUEST, extra and (ns.Quests.Title(extra) or before and before.name)
or "?")
elseif why == "skill" then
return "locked", L.QUESTLINES_NEEDS_SKILL
elseif why == "excluded" then
return "locked", L.QUESTLINES_EXCLUDED
elseif why == "maxLevel" then
return "locked", L.QUESTLINES_TOO_HIGH
end
return "locked", nil
end

-- Zones: every area with quests, grouped by continent. Built once QuestieDB's area index is.
local zones
local function continentOf(uiMapID)
local found
local continent = _G.Enum and _G.Enum.UIMapType and _G.Enum.UIMapType.Continent or 2
for mapID, info in WorldMap.Up(uiMapID) do
if info and info.mapType == continent then
found = { mapID, info.name }
end
end
return found
end
function internal.Zones()
if zones then
return zones
end
if not (QuestieDB.IsReady() and QuestieDB.AreasIndexed()) then
return nil
end
local dungeonName = {}
for _, d in ipairs(QuestieDB.Dungeons()) do
dungeonName[d.areaID] = d.name
end
zones = {}
local continents = {}
for _, area in ipairs(QuestieDB.Areas()) do
local map = QuestieDB.UiMapID(area)
local name = dungeonName[area] or map and WorldMap.MapName(map)
if not ns.IsText(name) and _G.C_Map and _G.C_Map.GetAreaInfo then
name = _G.C_Map.GetAreaInfo(area)
end
if ns.IsText(name) then
local continent = not dungeonName[area] and map and continentOf(map) or nil
local group = continent and ("c" .. continent[1]) or "other"
continents[group] = continent and continent[2] or L.QUESTLINES_GROUP_OTHER
zones[#zones + 1] = { areaID = area, name = name, uiMapID = map, group = group }
end
end
for _, z in ipairs(zones) do
z.groupName = continents[z.group]
end
sort(zones, function(a, b)
if a.group ~= b.group then
if a.group == "other" or b.group == "other" then
return b.group == "other"
end
return a.groupName < b.groupName
end
return a.name < b.name
end)
return zones
end
function internal.ZoneByArea(areaID)
for _, z in ipairs(internal.Zones() or {}) do
if z.areaID == areaID then
return z
end
end
end
-- The zone you're in, from the map you're on.
function internal.HereArea()
local map = _G.C_Map and _G.C_Map.GetBestMapForUnit and _G.C_Map.GetBestMapForUnit("player")
for _, z in ipairs(internal.Zones() or {}) do
if map and z.uiMapID == map then
return z.areaID
end
end
local zone = map and WorldMap.Zone(map)
for _, z in ipairs(internal.Zones() or {}) do
if zone and z.uiMapID == zone then
return z.areaID
end
end
local name = _G.GetRealZoneText and _G.GetRealZoneText()
for _, z in ipairs(internal.Zones() or {}) do
if ns.IsText(name) and lower(z.name) == lower(name) then
return z.areaID
end
end
end

-- Counting: which of each zone's quests are this character's, a few at a time.
local counting
local countZone, countQuest = 1, 1
local function counted()
return zones and countZone > #zones
end
internal.Counted = counted
local function countAll(z)
z.quests = {}
for _, questID in ipairs(QuestieDB.QuestsInArea(z.areaID)) do
if forMe(questID) then
z.quests[#z.quests + 1] = questID
end
end
z.counted = true
end
internal.CountZone = countAll
-- The selected zone first (whole), then the rest in order.
function internal.CountStep(budget, first)
if not zones then
return false
end
if first and not first.counted then
countAll(first)
end
local spent = 0
while countZone <= #zones and spent < budget do
local z = zones[countZone]
if z.counted then
countZone, countQuest = countZone + 1, 1
else
local quests = QuestieDB.QuestsInArea(z.areaID)
z.quests = z.quests or {}
while countQuest <= #quests and spent < budget do
local questID = quests[countQuest]
if forMe(questID) then
z.quests[#z.quests + 1] = questID
end
countQuest = countQuest + 1
spent = spent + 1
end
if countQuest > #quests then
z.counted = true
countZone, countQuest = countZone + 1, 1
end
end
end
return counted()
end
-- Done and all of a zone's quests for this character (nil while not counted yet).
function internal.ZoneProgress(z)
if not z.counted then
return nil
end
local got = 0
for _, questID in ipairs(z.quests) do
if flagged(questID) then
got = got + 1
end
end
return got, #z.quests
end
-- Lines: each quest with everything it needs first; the "any one of" prerequisites follow the
-- one you did, or else the first you can do. A quest that's a step of a longer line isn't a line
-- of its own.
local MAX_STEPS = 40
function internal.Chain(questID)
local out, seen = {}, {}
local function visit(q, depth)
if seen[q] or depth > MAX_STEPS or #out >= MAX_STEPS then
return
end
seen[q] = true
local info = QuestieDB.Quest(q)
if not info then
return
end
for _, before in ipairs(info.prerequisites.all) do
visit(before, depth + 1)
end
local pick
for _, before in ipairs(info.prerequisites.any) do
if flagged(before) then
pick = before
break
end
end
if not pick then
for _, before in ipairs(info.prerequisites.any) do
if forMe(before) then
pick = before
break
end
end
end
if pick then
visit(pick, depth + 1)
end
out[#out + 1] = q
end
visit(questID, 0)
return out
end
-- A zone's lines: { steps = { questIDs }, last, got, done, level }, longest-running first by level.
function internal.Lines(z)
local lines, inner = {}, {}
for _, questID in ipairs(z.quests or {}) do
local steps = internal.Chain(questID)
lines[#lines + 1] = { steps = steps, last = questID }
for i = 1, #steps - 1 do
inner[steps[i]] = true
end
end
local out = {}
for _, line in ipairs(lines) do
if not inner[line.last] then
local got = 0
for _, q in ipairs(line.steps) do
if flagged(q) then
got = got + 1
end
end
local first = QuestieDB.Quest(line.steps[1])
line.got, line.done = got, got == #line.steps
line.level = first and first.level or 0
out[#out + 1] = line
end
end
sort(out, function(a, b)
if a.level ~= b.level then
return a.level < b.level
end
return a.last < b.last
end)
return out
end

-- Who gives a quest (or takes it in), and where: text and a waypoint { map, x, y, name } (0-1).
local function placeOf(list, kind)
for _, entityID in ipairs(list) do
local e = kind == "npc" and QuestieDB.Npc(entityID) or QuestieDB.Object(entityID)
if e and e.name then
local spot = e.spawns and e.spawns[1]
local zone = spot and WorldMap.MapName(spot.uiMapID)
local where = spot and format("%s (%.1f, %.1f)", zone or "?", spot.x * 100, spot.y * 100)
or (e.instances and e.instances[1] and L.QUESTLINES_INSIDE) or nil
return e.name .. (where and gray(" - " .. where) or ""),
spot and { spot.uiMapID, spot.x, spot.y, e.name } or nil
end
end
end
local function giver(quest)
local text, at = placeOf(quest.starters.npcs, "npc")
if text then
return text, at
end
text, at = placeOf(quest.starters.objects, "object")
if text then
return text, at
end
for _, itemID in ipairs(quest.starters.items) do
local name = _G.C_Item and _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(itemID)
return format(L.QUESTLINES_FROM_ITEM, ns.IsText(name) and name or ("#" .. itemID)), nil
end
end
local function taker(quest)
local text, at = placeOf(quest.finishers.npcs, "npc")
if text then
return text, at
end
return placeOf(quest.finishers.objects, "object")
end
local STATE_TEXT = {
done = L.QUESTLINES_STATE_DONE, ready = L.QUESTLINES_STATE_READY, active = L.QUESTLINES_STATE_ACTIVE,
available = L.QUESTLINES_STATE_AVAILABLE, low = L.QUESTLINES_STATE_LOW,
}
local function zoneName(areaID)
local z = internal.ZoneByArea(areaID)
return z and z.name or L.QUESTLINES_ELSEWHERE
end
-- The cards of one step: { title, body, target }.
local function stepCard(questID, number, z, showDone)
local quest = QuestieDB.Quest(questID)
if not quest then
return nil
end
local state, why = internal.State(questID, quest)
local name = ns.Quests.Title(questID) or quest.name or ("#" .. questID)
local outside = quest.areaID ~= z.areaID and gray("  " .. format(L.QUESTLINES_OUTSIDE,
quest.areaID and zoneName(quest.areaID) or L.QUESTLINES_ELSEWHERE)) or ""
local title = format("%s %s%s %s%s", MARK[state], number and (number .. ". ") or "",
state == "done" and gray(name) or name, gray(format(L.QUESTLINES_LEVEL, quest.level or 0)), outside)
local lines, target = {}, nil
local status = why or STATE_TEXT[state]
if status then
lines[#lines + 1] = (state == "locked" and "|cffff8040" or state == "done" and "|cff40ff40" or "|cffffd200")
.. status .. "|r"
end
if state == "ready" then
local text, at = taker(quest)
if text then
lines[#lines + 1] = gold(L.QUESTLINES_TURN_IN) .. " " .. text
target = at
end
else
local text, at = giver(quest)
if text then
lines[#lines + 1] = gold(L.QUESTLINES_GIVER) .. " " .. text
if state ~= "done" and state ~= "active" then
target = at
end
end
end
local objective = quest.objectivesText and concat(quest.objectivesText, " ")
if objective and objective ~= "" and state ~= "done" then
lines[#lines + 1] = "|cffd8d8d8" .. objective .. "|r"
end
return {
title = title,
body = (state ~= "done" or showDone) and concat(lines, "\n") or nil,
target = target,
quest = questID,
}
end
-- The cards of a zone: a heading per line, then its steps; single quests together at the end.
function internal.ZoneCards(z, view)
local cards = {}
local lines = internal.Lines(z)
local singles, singlesDone = {}, 0
local shownLines = 0
for _, line in ipairs(lines) do
if #line.steps == 1 then
singles[#singles + 1] = line
if line.done then
singlesDone = singlesDone + 1
end
elseif not (line.done and view.hideDoneLines) then
shownLines = shownLines + 1
local last = QuestieDB.Quest(line.last)
local name = ns.Quests.Title(line.last) or last and last.name or "?"
cards[#cards + 1] = { title = gold(line.done and format(L.QUESTLINES_LINE_DONE, name)
or format(L.QUESTLINES_LINE, name, line.got, #line.steps)), heading = true }
for i, questID in ipairs(line.steps) do
cards[#cards + 1] = stepCard(questID, i, z, view.showDone)
end
end
end
local openSingles = #singles - singlesDone
if #singles > 0 and (openSingles > 0 or not view.hideDoneLines) then
cards[#cards + 1] = { title = gold(format(L.QUESTLINES_SINGLES, singlesDone, #singles)), heading = true }
for _, line in ipairs(singles) do
if not (line.done and view.hideDoneLines) then
cards[#cards + 1] = stepCard(line.last, nil, z, view.showDone)
end
end
end
if #lines == 0 then
cards[#cards + 1] = { title = gray(L.QUESTLINES_NO_QUESTS) }
elseif shownLines == 0 and (openSingles == 0 or #singles == 0) and view.hideDoneLines then
cards[#cards + 1] = { title = green(L.QUESTLINES_ALL_DONE) }
end
local linesDone = 0
for _, line in ipairs(lines) do
if line.done then
linesDone = linesDone + 1
end
end
local got, of = internal.ZoneProgress(z)
return cards, got and format(L.QUESTLINES_SUMMARY, got, of, linesDone, #lines) or ""
end

-- The list on the left: continents that fold, and their zones.
-- { kind = "group", key, name, count, collapsed } / { kind = "entry", key, name, sub, done }
function internal.NavItems()
local view = module.db.view
view.collapsed = type(view.collapsed) == "table" and view.collapsed or {}
local items = {}
local here = internal.HereArea()
local byGroup, order = {}, {}
for _, z in ipairs(internal.Zones() or {}) do
local got, of = internal.ZoneProgress(z)
if of == nil or of > 0 then
local done = of ~= nil and got == of
if not (done and view.hideDoneZones) or z.areaID == view.selected then
local list = byGroup[z.group]
if not list then
list = { name = z.groupName, entries = {}, got = 0, of = 0 }
byGroup[z.group] = list
order[#order + 1] = z.group
end
list.of = list.of + 1
if done then
list.got = list.got + 1
end
list.entries[#list.entries + 1] = {
kind = "entry", key = z.areaID, done = done,
name = (z.areaID == here and "|cffffd200>|r " or "") .. z.name,
sub = of and format("%d/%d", got, of) or gray("..."),
}
end
end
end
for _, group in ipairs(order) do
local list = byGroup[group]
local collapsed = view.collapsed[group] and true or false
items[#items + 1] = { kind = "group", key = group, name = list.name, collapsed = collapsed,
count = format("%d/%d", list.got, list.of) }
if not collapsed then
for _, e in ipairs(list.entries) do
items[#items + 1] = e
end
end
end
return items
end

-- Index QuestieDB's quests by zone, then count this character's, a bit at a time.
local ticker, ticks, shownCounted = nil, 0, false
local function startWork()
if ticker or counted() or not QuestieDB.IsReady() then
return
end
ticker = _G.C_Timer.NewTicker(0.02, function()
if _G.InCombatLockdown() then
return
end
if not QuestieDB.AreasIndexed() then
QuestieDB.IndexAreas(400)
return
end
internal.Zones()
local finished = internal.CountStep(150, module.db.view.selected and internal.ZoneByArea(module.db.view.selected))
if finished then
ticker:Cancel()
ticker = nil
end
ticks = ticks + 1
local z = module.db.view.selected and internal.ZoneByArea(module.db.view.selected)
local justCounted = z and z.counted and not shownCounted
if internal.Redraw and (finished or justCounted or ticks % 25 == 0) then
internal.Redraw(justCounted or finished)
end
end)
end
internal.StartWork = startWork

-- The window.
local NAV_WIDTH, NAV_ROW = 240, 18
local window
local navRows, cards = {}, {}
local navOffset = 0
local drawNav, drawDetail
local function onNavClick(row)
shownCounted = false
local item = row.item
if not item then
return
end
local view = module.db.view
if item.kind == "group" then
view.collapsed[item.key] = not view.collapsed[item.key] or nil
else
view.selected = item.key
drawDetail()
end
drawNav()
end
local function newNavRow(i)
local row = CreateFrame("Button", nil, window.nav)
row:SetHeight(NAV_ROW)
row:SetPoint("TOPLEFT", 0, -(i - 1) * NAV_ROW)
row:SetPoint("RIGHT", window.nav, "RIGHT", 0, 0)
row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
row.mark = row:CreateTexture(nil, "BACKGROUND")
row.mark:SetAllPoints()
row.mark:SetColorTexture(1, 0.82, 0, 0.18)
row.fold = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
row.fold:SetPoint("LEFT", 2, 0)
row.fold:SetWidth(12)
row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.sub:SetPoint("RIGHT", -4, 0)
row.sub:SetJustifyH("RIGHT")
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.text:SetPoint("RIGHT", row.sub, "LEFT", -4, 0)
row.text:SetJustifyH("LEFT")
row.text:SetWordWrap(false)
row:SetScript("OnClick", onNavClick)
return row
end
function drawNav()
if not (window and window:IsShown()) then
return
end
local items = internal.NavItems()
local shown = max(1, floor((window.nav:GetHeight() or 0) / NAV_ROW))
navOffset = max(0, min(navOffset, #items - shown))
local current = module.db.view.selected
for i = 1, max(shown, #navRows) do
local row = navRows[i]
if not row and i <= shown then
row = newNavRow(i)
navRows[i] = row
end
local item = i <= shown and items[navOffset + i] or nil
if row then
row.item = item
row:SetShown(item and true or false)
if item then
local isGroup = item.kind == "group"
row.fold:SetText(isGroup and (item.collapsed and "+" or "-") or "")
row.text:SetFontObject(isGroup and "GameFontNormal" or "GameFontHighlightSmall")
row.text:SetPoint("LEFT", isGroup and 16 or 26, 0)
row.text:SetText(isGroup and item.name or (item.done and green(item.name) or item.name))
row.sub:SetText(isGroup and gray(item.count) or item.sub or "")
row.mark:SetShown(not isGroup and item.key == current)
end
end
end
end
local function onCardClick(c)
if _G.IsAltKeyDown() and ns.Quests.ShowInCompletao(c.quest) then
return
end
if c.target and not WorldMap.SetWaypoint(c.target[1], c.target[2], c.target[3], c.target[4]) then
module:Print(L.QUESTLINES_NO_WAYPOINT)
end
end
local function onCardEnter(c)
local inCompletao = ns.Quests.InCompletao(c.quest)
if not (c.target or inCompletao) then
return
end
GameTooltip:SetOwner(c, "ANCHOR_CURSOR")
if c.target then
GameTooltip:SetText(format(L.QUESTLINES_CLICK_WAYPOINT, c.target[4] or "?"), 1, 1, 1, 1, true)
else
GameTooltip:SetText(L.QUESTS_ALT_COMPLETAO, 1, 1, 1, 1, true)
end
if c.target and inCompletao then
GameTooltip:AddLine(L.QUESTS_ALT_COMPLETAO, 0.6, 0.6, 0.6, true)
end
GameTooltip:Show()
end
local function card(i)
local c = cards[i]
if not c then
c = CreateFrame("Button", nil, window.child)
c:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
c.title = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
c.title:SetPoint("TOPLEFT", 4, -4)
c.title:SetPoint("RIGHT", -4, 0)
c.title:SetJustifyH("LEFT")
c.body = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
c.body:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 26, -3)
c.body:SetPoint("RIGHT", -4, 0)
c.body:SetJustifyH("LEFT")
c.body:SetSpacing(2)
c:SetScript("OnClick", onCardClick)
c:SetScript("OnEnter", onCardEnter)
c:SetScript("OnLeave", function() GameTooltip:Hide() end)
cards[i] = c
end
return c
end
-- The heading stays on one line inside the window (nav, gaps and the scroll bar take NAV_WIDTH + 52):
-- the title takes what it needs, the line after it gets the rest and ends in "...".
local function fitHead()
local room = window:GetWidth() - NAV_WIDTH - 52
local head, sub = window.head, window.headSub
head:SetWidth(max(1, min(ns.Text.Width(head) + 1, room)))
sub:SetWidth(max(1, min(ns.Text.Width(sub) + 1, room - head:GetWidth() - 10)))
end
local function layoutCards(list)
-- every detail page ends here, right after its heading is set
fitHead()
local y, width = 0, max(200, window.child:GetWidth() or 200)
for i, entry in ipairs(list) do
local c = card(i)
c:ClearAllPoints()
c:SetPoint("TOPLEFT", 0, -(y + (entry.heading and i > 1 and 8 or 0)))
if entry.heading and i > 1 then
y = y + 8
end
c:SetWidth(width)
c.title:SetFontObject(entry.heading and "GameFontNormalMed2" or "GameFontNormal")
c.title:SetText(entry.title)
local body = entry.body or ""
c.body:SetText(body)
c.body:SetShown(body ~= "")
c.target = entry.target
c.quest = entry.quest
c:EnableMouse((entry.target or ns.Quests.InCompletao(entry.quest)) and true or false)
local h = 8 + (c.title:GetStringHeight() or 12)
if body ~= "" then
h = h + (c.body:GetStringHeight() or 0) + 4
end
c:SetHeight(h)
c:Show()
y = y + h + 4
end
for i = #list + 1, #cards do
cards[i]:Hide()
end
window.child:SetHeight(max(10, y))
end
function drawDetail()
if not (window and window:IsShown()) then
return
end
local view = module.db.view
if not QuestieDB.IsAvailable() then
window.head:SetText(L.QUESTLINES_WINDOW)
window.headSub:SetText("")
layoutCards({ { title = gray(L.QUESTLINES_NO_QUESTIE) } })
return
end
if not internal.Zones() then
window.head:SetText(L.QUESTLINES_WINDOW)
window.headSub:SetText("")
layoutCards({ { title = gray(L.QUESTLINES_INDEXING) } })
return
end
local z = view.selected and internal.ZoneByArea(view.selected)
if not z then
window.head:SetText(L.QUESTLINES_WINDOW)
window.headSub:SetText("")
layoutCards({ { title = gray(L.QUESTLINES_PICK) } })
return
end
window.head:SetText(z.name)
if internal.ZoneProgress(z) == nil then
window.headSub:SetText("")
layoutCards({ { title = gray(L.QUESTLINES_COUNTING) } })
return
end
local list, summary = internal.ZoneCards(z, view)
window.headSub:SetText(summary)
layoutCards(list)
end
-- While counting: the list every so often, the zone page once its zone is counted.
internal.Redraw = function(detail)
drawNav()
local z = module.db.view.selected and internal.ZoneByArea(module.db.view.selected)
local now = z and z.counted or false
if detail or now ~= shownCounted then
shownCounted = now
drawDetail()
end
end
local refresh = ns.Frames.Coalesce(function()
if window and window:IsShown() then
drawNav()
drawDetail()
end
end, 0.5, module)
local function selectHere()
local here = internal.HereArea()
if here then
module.db.view.selected = here
local z = internal.ZoneByArea(here)
if z then
module.db.view.collapsed[z.group] = nil
end
end
end
local function checkbox(text, key)
local view = module.db.view
local box = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
box:SetSize(22, 22)
local label = box.Text or box.text
if label then
label:SetText(text)
label:SetFontObject("GameFontHighlightSmall")
end
box:SetScript("OnShow", function(self) self:SetChecked(view[key] and true or false) end)
box:SetScript("OnClick", function(self)
view[key] = self:GetChecked() and true or false
drawNav()
drawDetail()
end)
return box
end
local function makeWindow()
local view = module.db.view
view.collapsed = type(view.collapsed) == "table" and view.collapsed or {}
window = ns.Frames.PortraitWindow("MyForeverSuiteQuestLines", L.QUESTLINES_WINDOW, {
width = 820, height = 560, resize = { 600, 340, 1400, 1100 },
layout = function() return module.db.window end,
})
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
window.here = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
window.here:SetSize(110, 22)
window.here:SetPoint("BOTTOMRIGHT", window.navInset, "TOPRIGHT", 0, 4)
window.here:SetText(L.QUESTLINES_HERE)
window.here:SetScript("OnClick", function()
selectHere()
drawNav()
drawDetail()
end)
window.head = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
window.head:SetPoint("TOPLEFT", window.navInset, "TOPRIGHT", 12, -2)
window.headSub = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
window.headSub:SetPoint("LEFT", window.head, "RIGHT", 10, 0)
window.head:SetWordWrap(false)
window.headSub:SetWordWrap(false)
local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", window.navInset, "TOPRIGHT", 8, -26)
scroll:SetPoint("BOTTOMRIGHT", -30, 34)
window.scroll = scroll
window.child = CreateFrame("Frame", nil, scroll)
window.child:SetSize(400, 10)
scroll:SetScrollChild(window.child)
scroll:SetScript("OnSizeChanged", function(_, width)
if ns.IsNumber(width) then
window.child:SetWidth(width)
drawDetail()
end
end)
window.hideZones = checkbox(L.QUESTLINES_HIDE_DONE_ZONES, "hideDoneZones")
window.hideZones:SetPoint("BOTTOMLEFT", 12, 6)
window.hideLines = checkbox(L.QUESTLINES_HIDE_DONE_LINES, "hideDoneLines")
window.hideLines:SetPoint("BOTTOMLEFT", window.navInset, "BOTTOMRIGHT", 8, -28)
window.showDone = checkbox(L.QUESTLINES_SHOW_DONE, "showDone")
window.showDone:SetPoint("LEFT", window.hideLines, "RIGHT", 150, 0)
window.source = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
window.source:SetPoint("BOTTOMRIGHT", -24, 12)
-- at narrow widths the note ends in "..." instead of running over the checkbox's label
local doneLabel = window.showDone.Text or window.showDone.text
if doneLabel then
window.source:SetPoint("LEFT", doneLabel, "RIGHT", 12, 0)
end
window.source:SetJustifyH("RIGHT")
window.source:SetWordWrap(false)
window.source:SetText(L.QUESTLINES_SOURCE)
window:SetScript("OnShow", function()
QuestieDB.OnReady(startWork)
QuestieDB.OnQuestsChecked(function()
if module.enabled and internal.Redraw then
internal.Redraw()
end
end)
if internal.Zones() then
selectHere()
end
navOffset = 0
shownCounted = false
drawNav()
drawDetail()
end)
window:SetScript("OnSizeChanged", function()
if window:IsShown() then
drawNav()
drawDetail()
end
end)
window:Hide()
end
function module.Toggle()
if not window then
makeWindow()
end
window:SetShown(not window:IsShown())
end
-- Selecting the zone you're in once the zone list is ready, if nothing was picked.
local firstSelect = internal.Redraw
internal.Redraw = function(finished)
local view = module.db.view
if internal.Zones() and not (view.selected and internal.ZoneByArea(view.selected)) then
selectHere()
end
firstSelect(finished)
end
module.actions = {
{ name = L.QUESTLINES_OPEN, button = L.QUESTLINES_OPEN_BUTTON, description = L.QUESTLINES_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.QUESTLINES_MACRO_WHAT, "Quest Lines - MFS", "INV_Misc_Book_08", "/questlines"),
}
function module:OnEnable()
self:On("QUEST_TURNED_IN", refresh)
self:On("QUEST_ACCEPTED", refresh)
self:On("QUEST_REMOVED", refresh)
self:On("QUEST_LOG_UPDATE", refresh)
self:On("PLAYER_LEVEL_UP", refresh)
self:On("ZONE_CHANGED_NEW_AREA", refresh)
ns.Slash.Add("MFSQUESTLINES", "/questlines", module.Toggle, L.QUESTLINES_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSQUESTLINES", "/questlines")
QuestieDB.Cancel(startWork)
if ticker then
ticker:Cancel()
ticker = nil
end
if window then
window:Hide()
end
end
