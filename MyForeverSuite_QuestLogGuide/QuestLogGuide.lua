local _, ns = ...
local _G, ipairs, type, format, concat, min, max = _G, ipairs, type, string.format, table.concat, math.min, math.max
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local QuestieDB = ns.QuestieDB
-- Quest Log Guide: beside a quest's details in the quest log, what QuestieDB knows of it: who
-- gives it and where, where each thing to kill, loot or use is, extra objective spots, and who
-- takes it in. Each line with a map spot sets a waypoint when clicked.
local module = ns.NewModule("QuestLogGuide", L.QUESTLOGGUIDE_DESC, {
enabled = false,
})
module.title = L.QUESTLOGGUIDE_TITLE
module.category = "quests"
module.added = "1.12.0"
QuestieDB.Require(module)
module.internal = {}
local internal = module.internal
local WIDTH, MAX_SOURCES, MAX_SHOWN = 270, 30, 3

-- Places.
local function mapName(mapID)
local info = mapID and _G.C_Map.GetMapInfo(mapID)
return info and info.name or nil
end
local function areaName(areaID)
local get = _G.C_Map.GetAreaInfo
local name = get and areaID and get(areaID)
return ns.IsText(name) and name or nil
end
local function hereMap()
local get = _G.C_Map.GetBestMapForUnit
return get and get("player") or nil
end
-- The spot of an NPC or object to show: one in your zone when it has one, else its first.
-- { name, map, x, y (0-1), zone } or { name, zone, inside = true } for one inside an instance.
function internal.Spot(entity, here)
if not entity then
return nil
end
local spots = entity.spawns or {}
local pick
for _, spot in ipairs(spots) do
if spot.uiMapID == here then
pick = spot
break
end
end
pick = pick or spots[1]
if pick then
return { name = entity.name, map = pick.uiMapID, x = pick.x, y = pick.y, zone = mapName(pick.uiMapID) }
end
local inside = entity.instances and entity.instances[1]
if inside then
return { name = entity.name, zone = areaName(inside), inside = true }
end
if entity.uiMapID then
return { name = entity.name, zone = mapName(entity.uiMapID) }
end
return entity.name and { name = entity.name } or nil
end
local function spotText(spot)
local where = spot.zone or ""
if spot.x and spot.y then
where = format("%s (%.1f, %.1f)", where, spot.x * 100, spot.y * 100)
end
if where == "" then
return spot.name or "?"
end
return format("%s |cff9d9d9d- %s|r", spot.name or "?", where)
end

-- The guide for one quest: { { text, spot }, ... } lines, headings with no spot.
local function heading(lines, text)
lines[#lines + 1] = { text = "|cffffd200" .. text .. "|r", heading = true }
end
local function entityLine(lines, entity, here, prefix)
local spot = internal.Spot(entity, here)
if spot then
lines[#lines + 1] = { text = (prefix or "") .. spotText(spot), spot = spot.map and spot or nil }
end
end
function internal.Lines(questID)
if not QuestieDB.IsReady() then
return nil
end
local quest = QuestieDB.Quest(questID)
if not quest then
return nil
end
local here = hereMap()
local lines = {}
local starters = quest.starters
if #starters.npcs + #starters.objects + #starters.items > 0 then
heading(lines, L.QUESTLOGGUIDE_GIVER)
for _, id in ipairs(starters.npcs) do
entityLine(lines, QuestieDB.Npc(id), here)
end
for _, id in ipairs(starters.objects) do
entityLine(lines, QuestieDB.Object(id), here)
end
for _, id in ipairs(starters.items) do
local item = QuestieDB.Item(id)
if item and item.name then
lines[#lines + 1] = { text = format(L.QUESTLOGGUIDE_ITEM_STARTS, item.name) }
end
end
end
local objectiveLines = {}
for _, objective in ipairs(quest.objectives) do
if objective.kind == "npc" then
local npc = QuestieDB.Npc(objective.id)
entityLine(objectiveLines, npc, here, L.QUESTLOGGUIDE_KILL)
elseif objective.kind == "object" then
entityLine(objectiveLines, QuestieDB.Object(objective.id), here, L.QUESTLOGGUIDE_USE)
elseif objective.kind == "killCredit" then
local npc = QuestieDB.Npc(objective.ids and objective.ids[1] or objective.id)
entityLine(objectiveLines, npc, here, L.QUESTLOGGUIDE_KILL)
elseif objective.kind == "item" then
local item = QuestieDB.Item(objective.id)
if item and item.name then
objectiveLines[#objectiveLines + 1] = { text = format(L.QUESTLOGGUIDE_LOOT, item.name) }
-- The sources in your zone first, a few of them.
local sources = {}
for i = 1, min(#item.npcDrops, MAX_SOURCES) do
sources[#sources + 1] = QuestieDB.Npc(item.npcDrops[i])
end
for i = 1, min(#item.objectDrops, MAX_SOURCES) do
sources[#sources + 1] = QuestieDB.Object(item.objectDrops[i])
end
local near, far = {}, {}
for _, entity in ipairs(sources) do
local spot = internal.Spot(entity, here)
if spot then
local list = spot.map == here and near or far
list[#list + 1] = entity
end
end
local shown = 0
for _, list in ipairs({ near, far }) do
for _, entity in ipairs(list) do
if shown < MAX_SHOWN then
shown = shown + 1
entityLine(objectiveLines, entity, here, "   ")
end
end
end
if #sources > shown then
objectiveLines[#objectiveLines + 1] = { text = format(L.QUESTLOGGUIDE_MORE, #sources - shown) }
end
end
end
end
for _, extra in ipairs(quest.extras) do
local spot = extra.spawns and extra.spawns[1]
if spot then
local s = { name = extra.text or L.QUESTLOGGUIDE_SPOT, map = spot.uiMapID, x = spot.x, y = spot.y,
zone = mapName(spot.uiMapID) }
objectiveLines[#objectiveLines + 1] = { text = spotText(s), spot = s }
end
end
if #objectiveLines > 0 then
heading(lines, L.QUESTLOGGUIDE_OBJECTIVES)
for _, line in ipairs(objectiveLines) do
lines[#lines + 1] = line
end
end
local finishers = quest.finishers
if #finishers.npcs + #finishers.objects > 0 then
heading(lines, L.QUESTLOGGUIDE_ENDER)
for _, id in ipairs(finishers.npcs) do
entityLine(lines, QuestieDB.Npc(id), here)
end
for _, id in ipairs(finishers.objects) do
entityLine(lines, QuestieDB.Object(id), here)
end
end
return lines
end

-- The panel, docked to the right of whichever quest log shows the details.
local panel
local rows = {}
local function onRowClick(row)
local spot = row.spot
if spot and spot.map then
if not ns.WorldMap.SetWaypoint(spot.map, spot.x, spot.y, spot.name) then
module:Print(L.QUESTLOGGUIDE_NO_WAYPOINT)
end
end
end
local function onRowEnter(row)
if not row.spot then
return
end
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
GameTooltip:SetText(format(L.QUESTLOGGUIDE_CLICK, row.spot.name or "?"), 1, 1, 1, 1, true)
GameTooltip:Show()
end
local function row(i)
local r = rows[i]
if not r then
r = CreateFrame("Button", nil, panel.child)
r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.text:SetPoint("TOPLEFT", 2, -1)
r.text:SetPoint("RIGHT", -2, 0)
r.text:SetJustifyH("LEFT")
r:SetScript("OnClick", onRowClick)
r:SetScript("OnEnter", onRowEnter)
r:SetScript("OnLeave", function() GameTooltip:Hide() end)
rows[i] = r
end
return r
end
local function makePanel()
panel = CreateFrame("Frame", "MyForeverSuiteQuestLogGuide", _G.UIParent)
panel:SetWidth(WIDTH)
panel:SetFrameStrata("HIGH")
panel:EnableMouse(true)
panel.box = ns.Frames.StyledBox(panel)
panel.box:SetAllPoints()
ns.Frames.StyleBox(panel.box, true, 92)
-- Text on a frame above the box: drawn on the panel itself, the box would cover it.
panel.top = CreateFrame("Frame", nil, panel)
panel.top:SetAllPoints()
panel.top:SetFrameLevel(panel.box:GetFrameLevel() + 2)
panel.title = panel.top:CreateFontString(nil, "OVERLAY", "GameFontNormal")
panel.title:SetPoint("TOPLEFT", 10, -10)
panel.title:SetText(L.QUESTLOGGUIDE_TITLE)
local scroll = CreateFrame("ScrollFrame", nil, panel.top, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 8, -30)
scroll:SetPoint("BOTTOMRIGHT", -28, 10)
panel.child = CreateFrame("Frame", nil, scroll)
panel.child:SetSize(WIDTH - 40, 10)
scroll:SetScrollChild(panel.child)
panel:Hide()
end
local function draw(lines)
local y, width = 0, WIDTH - 40
for i, line in ipairs(lines) do
local r = row(i)
r:ClearAllPoints()
r:SetPoint("TOPLEFT", line.heading and 0 or 6, -y)
r:SetWidth(width - (line.heading and 0 or 6))
r.text:SetFontObject(line.heading and "GameFontNormalSmall" or "GameFontHighlightSmall")
r.text:SetText(line.text)
r.spot = line.spot
r:EnableMouse(line.spot ~= nil)
local h = (r.text:GetStringHeight() or 12) + 3
r:SetHeight(h)
r:Show()
y = y + h + (line.heading and 1 or 0)
if lines[i + 1] and lines[i + 1].heading then
y = y + 6
end
end
for i = #lines + 1, #rows do
rows[i]:Hide()
end
panel.child:SetHeight(max(10, y))
end
-- Where the details show: the popup quest log, the classic quest log, or the map's quest log.
local function host()
local popup = _G.QuestLogPopupDetailFrame
if popup and popup:IsVisible() then
return popup
end
local classic = _G.QuestLogFrame
if classic and classic:IsVisible() then
return classic
end
local map = _G.QuestMapFrame
local details = map and map.DetailsFrame
if details and details:IsVisible() and _G.WorldMapFrame then
return _G.WorldMapFrame
end
end
local function hide()
if panel then
panel:Hide()
end
end
local function refresh()
local frame = module.enabled and host()
local questID = frame and ns.Quests.DetailsID()
local lines = ns.IsNumber(questID) and questID > 0 and internal.Lines(questID)
if not (frame and lines and #lines > 0) then
hide()
return
end
if not panel then
makePanel()
end
panel:ClearAllPoints()
panel:SetPoint("TOPLEFT", frame, "TOPRIGHT", 2, 0)
panel:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 2, 0)
panel:Show()
draw(lines)
end
internal.Refresh = refresh
local queue = ns.Frames.Coalesce(refresh, 0, module)
local function watchHosts()
local popup = _G.QuestLogPopupDetailFrame
if popup then
module:HookScript(popup, "OnHide", queue)
end
local classic = _G.QuestLogFrame
if classic then
module:HookScript(classic, "OnHide", queue)
end
local map = _G.QuestMapFrame
if map and map.DetailsFrame then
module:HookScript(map.DetailsFrame, "OnHide", queue)
module:HookScript(map.DetailsFrame, "OnShow", queue)
end
end
local function onDisplay()
watchHosts()
queue()
end
function module:OnEnable()
self:Hook("QuestInfo_Display", onDisplay)
self:Hook("QuestLog_UpdateQuestDetails", onDisplay)
self:Hook("SelectQuestLogEntry", onDisplay)
self:On("QUEST_LOG_UPDATE", queue)
self:On("ZONE_CHANGED_NEW_AREA", queue)
QuestieDB.OnReady(queue)
watchHosts()
queue()
end
function module:OnDisable()
QuestieDB.Cancel(queue)
hide()
end
