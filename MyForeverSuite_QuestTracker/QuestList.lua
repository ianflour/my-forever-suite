local _, ns = ...
-- The suite's own quest list: your quests grouped under their zones, current zone first, with
-- zones and quests that fold, a mouse wheel and a draggable bar for long lists, and the same
-- text size, font and background settings as the tracker. Blizzard's tracker can't scroll or
-- fold its quests without addon code tainting its secure quest item buttons, so this list is a
-- frame of the suite's own that never touches them (Quest Item Button gives the item a button).
local pairs, ipairs, type, min, max, floor, sort, format = pairs, ipairs, type, math.min, math.max,
math.floor, table.sort, string.format
local CreateFrame, CreateFont, UIParent, GameTooltip = CreateFrame, CreateFont, UIParent, GameTooltip
local C_QuestLog, InCombatLockdown, GetRealZoneText = C_QuestLog, InCombatLockdown, GetRealZoneText
local L = ns.L
local Quests = ns.Quests
local module = ns.modules.QuestTracker
local internal = module.internal
local PAD = 6
local HEADER = 20
local GUTTER = 10
local ICON = 12
local GAP = 1
local INDENT = { zone = 0, quest = 8, line = 24 }
local SIZES = { zone = 13, quest = 12, line = 11 }
local STEP = 40
local DEFAULT_MAX = 25
local list = {}
internal.list = list
local function on()
local db = module.db
return module.enabled and db.list and true or false
end
list.On = on

-- Data
local function turnInName(questID)
local DB = ns.QuestieDB
if not (DB and DB.IsReady and DB.IsReady()) then
return nil
end
local quest = DB.Quest(questID)
local npc = quest and quest.finishers and quest.finishers.npcs[1]
local info = npc and DB.Npc(npc)
if info and type(info.name) == "string" and info.name ~= "" then
return info.name
end
local object = quest and quest.finishers and quest.finishers.objects[1]
info = object and DB.Object(object)
return info and type(info.name) == "string" and info.name ~= "" and info.name or nil
end
local function objectiveText(questID)
local DB = ns.QuestieDB
if not (DB and DB.IsReady and DB.IsReady()) then
return nil
end
local quest = DB.Quest(questID)
local texts = quest and quest.objectivesText
local text = type(texts) == "table" and texts[1] or texts
return type(text) == "string" and text ~= "" and Quests.Text(text) or nil
end
local function questEntry(info, watched)
local id = info.questID
local level = info.difficultyLevel or info.level
local quest = {
id = id,
title = ns.IsText(info.title, true) and info.title or Quests.Title(id, "?"),
level = type(level) == "number" and level > 0 and level or nil,
complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) and true or false,
failed = C_QuestLog.IsFailed and C_QuestLog.IsFailed(id) and true or false,
watched = watched[id] and true or false,
lines = {},
}
for _, objective in ipairs(C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(id) or {}) do
if type(objective) == "table" and ns.IsText(objective.text, true) then
quest.lines[#quest.lines + 1] = {
text = objective.text,
done = ns.IsTrue(objective.finished),
have = objective.numFulfilled,
need = objective.numRequired,
}
end
end
if quest.complete then
quest.turnIn = turnInName(id)
elseif #quest.lines == 0 then
quest.note = objectiveText(id)
end
return quest
end
-- Groups of quests by the quest log's zone headers: the zone you're in first, then the log's
-- order. Shows the tracked quests, or every quest in the log.
function list.Data()
local db = module.db
local all = db.listShows == "all"
local watched = internal.watchedQuests()
local groups, byName, header = {}, {}, nil
local count = 0
for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
local info = C_QuestLog.GetInfo(i)
if type(info) == "table" then
if info.isHeader then
header = ns.IsText(info.title, true) and info.title or nil
elseif type(info.questID) == "number" and info.questID > 0 and not info.isHidden
and (all or watched[info.questID]) then
local name = header or L.QUESTTRACKER_LIST_OTHER
local group = byName[name]
if not group then
group = { name = name, key = "z:" .. name, order = #groups + 1, quests = {} }
groups[#groups + 1] = group
byName[name] = group
end
local quest = questEntry(info, watched)
quest.order = #group.quests + 1
group.quests[#group.quests + 1] = quest
count = count + 1
end
end
end
local here = GetRealZoneText()
here = type(here) == "string" and here:lower() or ""
for _, group in ipairs(groups) do
group.here = group.name:lower() == here
end
sort(groups, function(a, b)
if a.here ~= b.here then
return a.here
end
return a.order < b.order
end)
local order = db.sort
if order == "low" or order == "high" then
for _, group in ipairs(groups) do
sort(group.quests, function(a, b)
local la, lb = a.level or 0, b.level or 0
if la ~= lb then
if order == "high" then
return la > lb
end
return la < lb
end
return a.order < b.order
end)
end
end
return groups, count
end
function list.Folded(key)
return module.db.folded[key] == true
end
function list.SetFolded(key, folded)
module.db.folded[key] = folded and true or nil
end
-- Forget folded quests that left the log.
function list.Prune(groups)
local present = {}
for _, group in ipairs(groups) do
for _, quest in ipairs(group.quests) do
present["q:" .. quest.id] = true
end
end
for key in pairs(module.db.folded) do
if key:sub(1, 2) == "q:" and not present[key] and not C_QuestLog.GetLogIndexForQuestID(tonumber(key:sub(3))) then
module.db.folded[key] = nil
end
end
end

-- Fonts
local fonts = {}
local function font(kind)
local object = fonts[kind]
if not object then
object = CreateFont("MyForeverSuiteQuestList" .. kind:gsub("^%l", string.upper) .. "Font")
object:SetShadowOffset(1, -1)
object:SetShadowColor(0, 0, 0, 1)
fonts[kind] = object
end
return object
end
local function styleFonts()
local db = module.db
local file = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
if db.font ~= "default" and ns.Fonts.CanChange() then
file = db.font
end
local flags = ns.Fonts.Flags("", db.outline, db.smooth)
for kind, size in pairs(SIZES) do
font(kind):SetFont(file, floor(size * (db.textScale or 100) / 100 + 0.5), flags)
end
end
list.StyleFonts = styleFonts

-- Frame
local frame, scroll, child, bar, thumb, headerText, headerCount, foldButton
local rows, used = {}, 0
local scrollOffset, contentHeight, viewHeight = 0, 0, 0
local refresh
local function trackerRect()
local tracker = ObjectiveTrackerFrame
local right, top = tracker and tracker:GetRight(), tracker and tracker:GetTop()
if not (right and top) then
return UIParent:GetWidth() - 60, UIParent:GetHeight() - 260
end
local ratio = tracker:GetEffectiveScale() / UIParent:GetEffectiveScale()
return right * ratio, top * ratio
end
local function place()
if not frame then
return
end
local db = module.db
local scale = (db.listScale or 100) / 100
frame:SetScale(scale)
local right, top = db.listRight, db.listTop
if not (right and top) then
right, top = trackerRect()
end
frame:ClearAllPoints()
frame:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right / scale, top / scale)
if list.SyncItems then
list.SyncItems()
end
end
list.Place = place
local function onMoved()
local right, top = frame:GetRight(), frame:GetTop()
if right and top then
local scale = frame:GetScale()
module.db.listRight, module.db.listTop = right * scale, top * scale
place()
end
end
local function setScroll(offset)
local range = max(0, contentHeight - viewHeight)
scrollOffset = max(0, min(floor(offset + 0.5), range))
if scroll then
scroll:SetVerticalScroll(scrollOffset)
end
if thumb and range > 0 then
local track = bar:GetHeight()
local size = max(16, track * viewHeight / contentHeight)
thumb:SetHeight(size)
thumb:ClearAllPoints()
thumb:SetPoint("TOP", bar, "TOP", 0, -(track - size) * scrollOffset / range)
end
if list.SyncItems then
list.SyncItems()
end
end
list.SetScroll = setScroll
function list.Scroll()
return scrollOffset, max(0, contentHeight - viewHeight)
end
local function onWheel(_, delta)
setScroll(scrollOffset - delta * STEP)
end
local function onThumbUpdate(self)
local _, y = GetCursorPosition()
y = y / self:GetEffectiveScale()
local range = max(0, contentHeight - viewHeight)
local free = bar:GetHeight() - self:GetHeight()
if free > 0 then
setScroll(self.startOffset + (self.startY - y) * range / free)
end
end
local function questLink(questID)
return GetQuestLink and GetQuestLink(questID) or nil
end
-- Shows the quest log's detail popup without the UI panel manager: QuestLogPopupDetailFrame_Show
-- and ToggleQuestLog go through ShowUIPanel, which, called from addon code, taints the panel
-- manager; the world map then opens tainted and its quest pins are blocked in combat.
local function showDetails(questID)
return ns.Quests.OpenDetails(questID)
end
local function openLog(questID)
if not showDetails(questID) then
ns.Print(L.QUESTTRACKER_LIST_OPEN_LOG)
end
end
local function focus(questID)
if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
if Quests.Selected() == questID then
C_SuperTrack.SetSuperTrackedQuestID(0)
else
C_SuperTrack.SetSuperTrackedQuestID(questID)
end
end
end
local function setWatch(questID, watch)
if watch then
C_QuestLog.AddQuestWatch(questID)
else
C_QuestLog.RemoveQuestWatch(questID)
end
end
local function share(questID)
if C_QuestLog.SetSelectedQuest and QuestLogPushQuest then
C_QuestLog.SetSelectedQuest(questID)
QuestLogPushQuest()
end
end
local function canShare(questID)
return IsInGroup and IsInGroup() and C_QuestLog.IsPushableQuest and C_QuestLog.IsPushableQuest(questID)
and QuestLogPushQuest ~= nil
end
local lastGroups = {}
local function foldAll(folded, except)
for _, group in ipairs(lastGroups) do
list.SetFolded(group.key, folded and group.key ~= except)
end
refresh()
end
local function foldQuests(folded)
for _, group in ipairs(lastGroups) do
for _, quest in ipairs(group.quests) do
list.SetFolded("q:" .. quest.id, folded)
end
end
refresh()
end
local function headerMenu(owner)
ns.Menus.Open(owner, function(_, root)
root:CreateTitle(L.QUESTTRACKER_LIST_TITLE)
root:CreateButton(L.QUESTTRACKER_LIST_UNFOLD_ALL, function() foldAll(false) foldQuests(false) end)
root:CreateButton(L.QUESTTRACKER_LIST_FOLD_ZONES, function() foldAll(true) end)
root:CreateButton(L.QUESTTRACKER_LIST_FOLD_QUESTS, function() foldQuests(true) end)
root:CreateDivider()
root:CreateRadio(L.QUESTTRACKER_LIST_SHOWS_WATCHED, function() return module.db.listShows ~= "all" end,
function() ns.SetOption(module.name, "listShows", "watched") end)
root:CreateRadio(L.QUESTTRACKER_LIST_SHOWS_ALL, function() return module.db.listShows == "all" end,
function() ns.SetOption(module.name, "listShows", "all") end)
root:CreateDivider()
root:CreateCheckbox(L.QUESTTRACKER_HIDE_BLIZZARD, function() return module.db.hideBlizzard end,
function() ns.SetOption(module.name, "hideBlizzard", not module.db.hideBlizzard) end)
end)
end
local function zoneMenu(owner, group)
ns.Menus.Open(owner, function(_, root)
root:CreateTitle(group.name)
root:CreateButton(L.QUESTTRACKER_LIST_ONLY_THIS, function() foldAll(true, group.key) end)
root:CreateButton(L.QUESTTRACKER_LIST_UNFOLD_ALL, function() foldAll(false) end)
root:CreateDivider()
root:CreateButton(L.QUESTTRACKER_LIST_TRACK_ZONE, function()
for _, quest in ipairs(group.quests) do
setWatch(quest.id, true)
end
end)
root:CreateButton(L.QUESTTRACKER_LIST_UNTRACK_ZONE, function()
for _, quest in ipairs(group.quests) do
setWatch(quest.id, false)
end
end)
end)
end
local function questMenu(owner, quest)
ns.Menus.Open(owner, function(_, root)
root:CreateTitle(quest.title)
root:CreateButton(L.QUESTTRACKER_LIST_OPEN, function() openLog(quest.id) end)
root:CreateButton(Quests.Selected() == quest.id and L.QUESTTRACKER_LIST_UNFOCUS or L.QUESTTRACKER_LIST_FOCUS,
function() focus(quest.id) end)
root:CreateButton(quest.watched and L.QUESTTRACKER_LIST_UNTRACK or L.QUESTTRACKER_LIST_TRACK,
function() setWatch(quest.id, not quest.watched) end)
local link = questLink(quest.id)
if link then
root:CreateButton(L.QUESTTRACKER_LIST_LINK, function()
if ChatFrameUtil and ChatFrameUtil.InsertLink then
ChatFrameUtil.InsertLink(link)
elseif ChatEdit_InsertLink and not ChatEdit_InsertLink(link) and ChatFrame_OpenChat then
ChatFrame_OpenChat(link)
end
end)
end
if canShare(quest.id) then
root:CreateButton(L.QUESTTRACKER_LIST_SHARE, function() share(quest.id) end)
end
if Quests.InCompletao(quest.id) then
root:CreateButton(L.QUESTS_SHOW_COMPLETAO, function() Quests.ShowInCompletao(quest.id) end)
end
end)
end
local function insertLink(link)
if not link then
return false
end
if ChatFrameUtil and ChatFrameUtil.InsertLink then
return ChatFrameUtil.InsertLink(link) and true or false
end
return ChatEdit_InsertLink and ChatEdit_InsertLink(link) and true or false
end
local function onRowClick(row, button)
local data = row.data
if row.kind == "zone" then
if button == "RightButton" then
zoneMenu(row, data)
else
list.SetFolded(data.key, not list.Folded(data.key))
refresh()
end
elseif row.kind == "quest" or row.kind == "line" then
local quest = data
if button == "RightButton" then
questMenu(row, quest)
elseif _G.IsAltKeyDown() and Quests.ShowInCompletao(quest.id) then
return
elseif _G.IsShiftKeyDown() then
if not insertLink(questLink(quest.id)) then
setWatch(quest.id, not quest.watched)
end
elseif _G.IsControlKeyDown() then
focus(quest.id)
elseif row.kind == "quest" then
local key = "q:" .. quest.id
list.SetFolded(key, not list.Folded(key))
refresh()
else
openLog(quest.id)
end
end
end
local function onRowEnter(row)
local data = row.data
GameTooltip:SetOwner(row, "ANCHOR_NONE")
GameTooltip:ClearAllPoints()
GameTooltip:SetPoint("TOPRIGHT", frame, "TOPLEFT", -8, 0)
if row.kind == "zone" then
GameTooltip:SetText(data.name)
GameTooltip:AddLine(format(L.QUESTTRACKER_LIST_ZONE_COUNT, #data.quests), 1, 1, 1)
GameTooltip:AddLine(L.QUESTTRACKER_LIST_ZONE_HINT, 0.6, 0.6, 0.6, true)
else
local link = module.db.tooltip and questLink(data.id)
if link then
GameTooltip:SetHyperlink(link)
else
GameTooltip:SetText(data.title)
end
GameTooltip:AddLine(row.kind == "quest" and L.QUESTTRACKER_LIST_QUEST_HINT or L.QUESTTRACKER_LIST_LINE_HINT,
0.6, 0.6, 0.6, true)
if Quests.InCompletao(data.id) then
GameTooltip:AddLine(L.QUESTS_ALT_COMPLETAO, 0.6, 0.6, 0.6, true)
end
end
GameTooltip:Show()
end
local function onRowLeave()
GameTooltip:Hide()
end
local function newRow()
local row = CreateFrame("Button", nil, child)
row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
row:SetScript("OnClick", onRowClick)
row:SetScript("OnEnter", onRowEnter)
row:SetScript("OnLeave", onRowLeave)
row:SetScript("OnMouseWheel", onWheel)
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(ICON - 2, ICON - 2)
row.icon:SetPoint("TOPLEFT", 0, -2)
row.text = row:CreateFontString(nil, "ARTWORK")
row.text:SetJustifyH("LEFT")
row.text:SetJustifyV("TOP")
row.text:SetWordWrap(true)
row.mark = row:CreateTexture(nil, "BACKGROUND")
row.mark:SetAllPoints()
row.mark:SetColorTexture(1, 0.82, 0, 0.12)
row.hover = row:CreateTexture(nil, "HIGHLIGHT")
row.hover:SetAllPoints()
row.hover:SetColorTexture(1, 1, 1, 0.06)
return row
end
local PLUS = "Interface\\Buttons\\UI-PlusButton-Up"
local MINUS = "Interface\\Buttons\\UI-MinusButton-Up"
local function acquire()
used = used + 1
local row = rows[used]
if not row then
row = newRow()
rows[used] = row
end
row:Show()
return row
end
local function releaseFrom(index)
for i = index, #rows do
local row = rows[i]
row:Hide()
row.data = nil
end
end
local function difficulty(level)
if level and GetQuestDifficultyColor then
local color = GetQuestDifficultyColor(level)
if type(color) == "table" and color.r then
return color.r, color.g, color.b
end
end
return 1, 0.82, 0
end
local GREEN = { 0.25, 1, 0.25 }
local LINE = { 0.85, 0.85, 0.85 }
local RED = { 1, 0.3, 0.3 }
local width, y
local function addRow(kind, data, text, r, g, b, icon)
local row = acquire()
local indent = INDENT[kind]
row.kind, row.data = kind, data
row:ClearAllPoints()
row:SetPoint("TOPLEFT", child, "TOPLEFT", indent, -y)
row:SetWidth(width - indent)
row.text:SetFontObject(font(kind))
row.text:ClearAllPoints()
local textLeft = icon ~= nil and ICON + 2 or 0
row.text:SetPoint("TOPLEFT", textLeft, 0)
row.text:SetWidth(width - indent - textLeft)
row.text:SetText(text)
row.text:SetTextColor(r, g, b)
row.text:SetAlpha(1)
if icon then
row.icon:SetTexture(icon)
row.icon:Show()
else
row.icon:Hide()
end
row.mark:Hide()
local _, size = font(kind):GetFont()
local height = max(row.text:GetStringHeight() or 0, size or 12) + 2
row:SetHeight(height)
y = y + height + GAP
return row
end
local function lineColor(line)
local db = module.db
if line.done then
return GREEN[1], GREEN[2], GREEN[3]
end
if db.progress and internal.progressColor then
local r, g, b = internal.progressColor({ numFulfilled = line.have, numRequired = line.need })
if r then
return r, g, b
end
end
return LINE[1], LINE[2], LINE[3]
end
local function drawQuest(quest)
local key = "q:" .. quest.id
local folded = list.Folded(key)
local r, g, b = difficulty(quest.level)
local title = quest.title
if quest.level then
title = Quests.LevelTag(quest.id, quest.level) .. " " .. title
end
local suffix = ""
if quest.complete then
suffix = " |cff40ff40(" .. L.QUESTTRACKER_LIST_DONE .. ")|r"
elseif quest.failed then
suffix = " |cffff5050(" .. L.QUESTTRACKER_LIST_FAILED .. ")|r"
elseif folded and #quest.lines > 0 then
local done = 0
for _, line in ipairs(quest.lines) do
if line.done then
done = done + 1
end
end
suffix = format(" |cff999999(%d/%d)|r", done, #quest.lines)
end
local row = addRow("quest", quest, title .. suffix, r, g, b, folded and PLUS or MINUS)
if Quests.Selected() == quest.id then
row.mark:Show()
end
if folded then
return
end
local db = module.db
if quest.complete then
local text = quest.turnIn and format(L.QUESTTRACKER_LIST_TURN_IN, quest.turnIn) or L.QUESTTRACKER_LIST_READY
addRow("line", quest, text, GREEN[1], GREEN[2], GREEN[3])
return
end
if quest.failed then
addRow("line", quest, L.QUESTTRACKER_LIST_FAILED, RED[1], RED[2], RED[3])
return
end
if quest.note then
addRow("line", quest, quest.note, LINE[1], LINE[2], LINE[3])
end
for _, line in ipairs(quest.lines) do
local lr, lg, lb = lineColor(line)
local lineRow = addRow("line", quest, "- " .. line.text, lr, lg, lb)
if line.done and db.dim then
lineRow.text:SetAlpha(db.dimOpacity / 100)
end
end
end
local function editing()
return ns.EditMode.IsActive()
end
local function maxQuests()
local most = C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept()
return type(most) == "number" and most > 0 and most or MAX_QUESTS or DEFAULT_MAX
end
local function draw()
if not (frame and child) then
return
end
local db = module.db
if not on() then
frame:Hide()
return
end
local groups, count = list.Data()
lastGroups = groups
local _, inLog = C_QuestLog.GetNumQuestLogEntries()
if count == 0 and not editing() then
frame:Hide()
return
end
local listWidth = db.listWidth or 250
frame:SetWidth(listWidth)
width = listWidth - PAD * 2 - GUTTER
child:SetWidth(width)
headerText:SetFontObject(font("zone"))
headerCount:SetFontObject(font("line"))
headerCount:SetText(format("%d/%d", inLog or count, maxQuests()))
local folded = db.state.listFolded
foldButton:SetNormalTexture(folded and PLUS or MINUS)
used, y = 0, 0
if not folded then
for _, group in ipairs(groups) do
local zoneFolded = list.Folded(group.key)
local name = group.name
if zoneFolded then
name = format("%s |cff999999(%d)|r", name, #group.quests)
end
local r, g, b = 1, 0.82, 0
if not group.here then
r, g, b = 0.75, 0.62, 0.2
end
addRow("zone", group, name, r, g, b, zoneFolded and PLUS or MINUS)
if not zoneFolded then
for _, quest in ipairs(group.quests) do
drawQuest(quest)
end
y = y + 3
end
end
end
releaseFrom(used + 1)
contentHeight = max(0, y - GAP)
local most = max(60, (db.listHeight or 450) - HEADER - PAD * 2 - 2)
viewHeight = folded and 0 or min(contentHeight, most)
child:SetHeight(max(1, contentHeight))
scroll:SetHeight(max(1, viewHeight))
scroll:SetShown(not folded and viewHeight > 0)
frame:SetHeight(HEADER + PAD * 2 + viewHeight + (viewHeight > 0 and 2 or 0))
local scrolls = contentHeight > viewHeight + 0.5
bar:SetShown(scrolls and not folded)
ns.Frames.StyleBox(frame.box, db.border, db.background and db.opacity or 0)
frame:Show()
setScroll(scrollOffset)
list.Prune(groups)
end
local function build()
frame = CreateFrame("Frame", "MyForeverSuiteQuestList", UIParent)
frame:HookScript("OnHide", function()
if list.SyncItems then
list.SyncItems()
end
end)
frame:SetFrameStrata("LOW")
frame:SetClampedToScreen(true)
frame:SetSize(250, 100)
frame.box = ns.Frames.StyledBox(frame)
frame.box:SetAllPoints()
frame.box:SetFrameLevel(max(0, frame:GetFrameLevel() - 1))
local head = CreateFrame("Button", nil, frame)
head:SetPoint("TOPLEFT", PAD, -PAD)
head:SetPoint("TOPRIGHT", -PAD, -PAD)
head:SetHeight(HEADER)
head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
head:SetScript("OnClick", function(self, button)
if button == "RightButton" then
headerMenu(self)
else
module.db.state.listFolded = not module.db.state.listFolded or nil
refresh()
end
end)
head:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_NONE")
GameTooltip:SetPoint("TOPRIGHT", frame, "TOPLEFT", -8, 0)
GameTooltip:SetText(L.QUESTTRACKER_LIST_TITLE)
GameTooltip:AddLine(L.QUESTTRACKER_LIST_HEADER_HINT, 0.6, 0.6, 0.6, true)
GameTooltip:Show()
end)
head:SetScript("OnLeave", onRowLeave)
foldButton = CreateFrame("Button", nil, head)
foldButton:SetSize(ICON, ICON)
foldButton:SetPoint("LEFT", 0, 0)
foldButton:EnableMouse(false)
styleFonts()
headerText = head:CreateFontString(nil, "ARTWORK")
headerText:SetFontObject(font("zone"))
headerText:SetPoint("LEFT", foldButton, "RIGHT", 4, 0)
headerText:SetText(L.QUESTTRACKER_LIST_TITLE)
headerText:SetTextColor(1, 0.82, 0)
headerCount = head:CreateFontString(nil, "ARTWORK")
headerCount:SetFontObject(font("line"))
headerCount:SetPoint("RIGHT", 0, 0)
headerCount:SetTextColor(0.8, 0.8, 0.8)
local rule = head:CreateTexture(nil, "ARTWORK")
rule:SetColorTexture(1, 0.82, 0, 0.35)
rule:SetHeight(1)
rule:SetPoint("BOTTOMLEFT", 0, 0)
rule:SetPoint("BOTTOMRIGHT", 0, 0)
scroll = CreateFrame("ScrollFrame", nil, frame)
scroll:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -2)
scroll:SetPoint("RIGHT", frame, "RIGHT", -PAD - GUTTER, 0)
scroll:EnableMouseWheel(true)
scroll:SetScript("OnMouseWheel", onWheel)
child = CreateFrame("Frame", nil, scroll)
child:SetSize(200, 1)
scroll:SetScrollChild(child)
bar = CreateFrame("Frame", nil, frame)
bar:SetWidth(4)
bar:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", -2, -4)
bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD - 2, PAD)
local track = bar:CreateTexture(nil, "BACKGROUND")
track:SetAllPoints()
track:SetColorTexture(1, 1, 1, 0.08)
thumb = CreateFrame("Button", nil, bar)
thumb:SetWidth(8)
thumb:SetHeight(20)
thumb:SetPoint("TOP")
local knob = thumb:CreateTexture(nil, "ARTWORK")
knob:SetWidth(4)
knob:SetPoint("TOP")
knob:SetPoint("BOTTOM")
knob:SetColorTexture(1, 0.82, 0, 0.6)
thumb:SetScript("OnMouseDown", function(self)
local _, cursor = GetCursorPosition()
self.startY, self.startOffset = cursor / self:GetEffectiveScale(), scrollOffset
self:SetScript("OnUpdate", onThumbUpdate)
end)
thumb:SetScript("OnMouseUp", function(self)
self:SetScript("OnUpdate", nil)
end)
bar:EnableMouseWheel(true)
bar:SetScript("OnMouseWheel", onWheel)
place()
end
local function register()
ns.EditMode.Register(frame, L.QUESTTRACKER_LIST_TITLE, onMoved, {
onChange = function() refresh() end,
reset = function()
module.db.listRight, module.db.listTop = nil, nil
place()
end,
scale = {
min = 50, max = 200, step = 10, format = "%d%%",
get = function() return module.db.listScale or 100 end,
set = function(value)
module.db.listScale = value
place()
end,
},
})
end
local refreshSoon = ns.Frames.Coalesce(draw, nil, module)
function refresh()
if not on() then
if frame then
frame:Hide()
end
return
end
refreshSoon()
end
list.Refresh = refresh
list.Draw = draw

-- Blizzard's tracker, hidden while the list stands in for it
local blizzardHidden = false
local hooked = false
local stopping = false
local function wantBlizzardHidden()
return not stopping and on() and module.db.hideBlizzard and not ns.EditMode.BlizzardActive() or false
end
local applyBlizzard
function applyBlizzard()
local tracker = ObjectiveTrackerFrame
if not tracker then
return
end
local want = wantBlizzardHidden()
if want then
tracker:SetAlpha(0)
blizzardHidden = true
if not (InCombatLockdown() and tracker:IsProtected()) then
tracker:Hide()
end
elseif blizzardHidden then
tracker:SetAlpha(1)
if not (InCombatLockdown() and tracker:IsProtected()) then
blizzardHidden = false
tracker:Show()
else
ns.AfterCombat(applyBlizzard)
end
end
end
list.ApplyBlizzard = applyBlizzard
function list.BlizzardHidden()
return blizzardHidden
end
local function hookBlizzard()
if hooked then
return
end
hooked = true
if ObjectiveTrackerFrame then
module:HookScript(ObjectiveTrackerFrame, "OnShow", function()
if blizzardHidden and wantBlizzardHidden() then
applyBlizzard()
end
end)
end
local manager = _G.EditModeManagerFrame
if manager then
module:HookScript(manager, "OnShow", applyBlizzard)
module:HookScript(manager, "OnHide", applyBlizzard)
end
end
-- The tracker's "At Login" setting folds the list too: folded, remembered, or open.
local loginApplied = false
local function onEnteringWorld(_, isLogin, isReload)
-- The pack can load after the login's PLAYER_ENTERING_WORLD: then the first update applies it.
if isLogin or isReload or not loginApplied then
loginApplied = true
local db = module.db
if db.login == "collapse" then
db.state.listFolded = true
elseif db.login ~= "remember" then
db.state.listFolded = nil
end
end
refresh()
end
local function onCombatEnd()
applyBlizzard()
refresh()
end
module:OnWhile("list", {
QUEST_LOG_UPDATE = refresh,
QUEST_WATCH_LIST_CHANGED = refresh,
QUEST_ACCEPTED = refresh,
QUEST_REMOVED = refresh,
ZONE_CHANGED_NEW_AREA = refresh,
ZONE_CHANGED = refresh,
SUPER_TRACKING_CHANGED = refresh,
PLAYER_ENTERING_WORLD = onEnteringWorld,
PLAYER_REGEN_ENABLED = onCombatEnd,
})
function list.Update()
if on() then
if not frame then
build()
end
register()
if not loginApplied then
onEnteringWorld()
end
styleFonts()
hookBlizzard()
place()
draw()
else
if frame then
frame:Hide()
ns.EditMode.Unregister(frame)
end
end
applyBlizzard()
end
function list.Stop()
if frame then
frame:Hide()
ns.EditMode.Unregister(frame)
end
stopping = true
applyBlizzard()
stopping = false
end
list.OnEnteringWorld = onEnteringWorld
function list.Frame()
return frame
end
function list.Rows()
return rows, used
end
function list.View()
return scroll
end
-- the item buttons beside the quests follow the list
local function syncItems()
if internal.SyncItemButtonsSoon then
internal.SyncItemButtonsSoon()
end
end
list.SyncItems = syncItems
