local _, ns = ...
-- Quest Nameplates: from QuestieDB and your quest log, an icon on the nameplate of every mob or NPC
-- your quests care about: a ? on who takes in a finished quest, a skull or a bag (with your
-- progress, like 3/8) on what you still have to kill or loot, and a ! on who has a quest for you.
-- On a mob's tooltip: each item it drops that your quests still need, with its drop chance.
local pairs, ipairs, type, min, wipe, format = pairs, ipairs, type, math.min, wipe, string.format
local CreateFrame, C_QuestLog, UnitGUID, C_CVar = CreateFrame, C_QuestLog, UnitGUID, C_CVar
local L = ns.L
local QuestieDB = ns.QuestieDB
local module = ns.NewModule("QuestPlates", L.QUESTPLATES_DESC, {
enabled = false,
objectives = true,
progress = true,
turnIns = true,
givers = true,
lowLevel = false,
dropTooltip = true,
size = 20,
side = "left",
})
module.title = L.QUESTPLATES_TITLE
module.category = "quests"
module.added = "1.12.0"
QuestieDB.Require(module)
module.internal = {}
local internal = module.internal
module.options = {
{ key = "objectives", name = L.QUESTPLATES_OBJECTIVES, description = L.QUESTPLATES_OBJECTIVES_DESC },
{ key = "progress", name = L.QUESTPLATES_PROGRESS, description = L.QUESTPLATES_PROGRESS_DESC,
requires = "objectives" },
{ key = "turnIns", name = L.QUESTPLATES_TURNINS, description = L.QUESTPLATES_TURNINS_DESC },
{ key = "givers", name = L.QUESTPLATES_GIVERS, description = L.QUESTPLATES_GIVERS_DESC },
{ key = "lowLevel", name = L.QUESTPLATES_LOWLEVEL, description = L.QUESTPLATES_LOWLEVEL_DESC, requires = "givers" },
{ key = "dropTooltip", name = L.QUESTPLATES_DROPS, description = L.QUESTPLATES_DROPS_DESC },
{ key = "size", name = L.QUESTPLATES_SIZE, description = L.QUESTPLATES_SIZE_DESC, min = 12, max = 36, step = 2,
format = L.ICONMARK_PIXELS },
{ key = "side", name = L.QUESTPLATES_SIDE, description = L.QUESTPLATES_SIDE_DESC, choices = {
{ "left", L.QUESTPLATES_SIDE_LEFT }, { "right", L.QUESTPLATES_SIDE_RIGHT }, { "top", L.QUESTPLATES_SIDE_TOP },
} },
}
for _, option in ipairs(module.options) do
option.added = option.key == "dropTooltip" and "1.40.0" or "1.12.0"
end
-- The icons sit on nameplates, so they need the game's NPC and enemy nameplates shown. Both are
-- the game's own settings (Options > Nameplates), switched here too.
local function cvarNamed(names)
for _, name in ipairs(names) do
if C_CVar and C_CVar.GetCVar(name) ~= nil then
return name
end
end
end
local SHOW_NPCS = { "nameplateShowFriendlyNPCs", "nameplateShowFriendlyNpcs" }
local SHOW_ENEMIES = { "nameplateShowEnemies" }
local npcCVar, enemyCVar = cvarNamed(SHOW_NPCS), cvarNamed(SHOW_ENEMIES)
local SECTION_PLATES = L.QUESTPLATES_SECTION_PLATES
if npcCVar then
module.options[#module.options + 1] = { key = "npcPlates", name = L.QUESTPLATES_NPC_PLATES,
description = L.QUESTPLATES_NPC_PLATES_DESC, section = SECTION_PLATES, cvar = npcCVar, added = "1.14.0" }
end
if enemyCVar then
module.options[#module.options + 1] = { key = "enemyPlates", name = L.QUESTPLATES_ENEMY_PLATES,
description = L.QUESTPLATES_ENEMY_PLATES_DESC, section = SECTION_PLATES, cvar = enemyCVar, added = "1.14.0" }
end
module.notice = {
ns.CVars.OffNotice(module, SHOW_NPCS, L.QUESTPLATES_NPCS_OFF, L.QUESTPLATES_NPCS_OFF_DESC),
ns.CVars.OffNotice(module, SHOW_ENEMIES, L.QUESTPLATES_ENEMIES_OFF, L.QUESTPLATES_ENEMIES_OFF_DESC),
}

-- What a plate shows, most important first.
local RANK = { turnin = 6, slay = 5, loot = 4, available = 3, repeatable = 2, low = 1 }
local ART = {
turnin = { atlas = "QuestTurnin", texture = "Interface\\GossipFrame\\ActiveQuestIcon" },
available = { atlas = "QuestNormal", texture = "Interface\\GossipFrame\\AvailableQuestIcon" },
repeatable = { atlas = "QuestDaily", texture = "Interface\\GossipFrame\\DailyQuestIcon" },
low = { atlas = "QuestNormal", texture = "Interface\\GossipFrame\\AvailableQuestIcon", gray = true },
slay = { texture = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" },
loot = { texture = "Interface\\Icons\\INV_Misc_Bag_10", trim = true },
}
internal.RANK, internal.ART = RANK, ART
local MAX_DROPS = 40

-- Built from the quest log: npc id -> the best mark, with progress text for objectives.
local marks = {}
-- npc id -> { { item, name, text }, ... }: what it drops that your quests still need.
local loots = {}
local giverCache = {}
local inLog = {}
local cache = {}
local function quest(questID)
local known = cache[questID]
if known == nil then
known = QuestieDB.Quest(questID) or false
cache[questID] = known
end
return known or nil
end
local function mark(npcID, kind, questID, text)
local current = marks[npcID]
if not current or RANK[kind] > RANK[current.kind] then
marks[npcID] = { kind = kind, quest = questID, text = text }
end
end
local function progressOf(text)
return type(text) == "string" and text:match("(%d+%s*/%s*%d+)") or nil
end
-- Objective rows from QuestieDB lined up with the client's, to skip finished ones and read progress.
local function objectiveRows(questID, data)
local live = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(questID)
local rows = {}
for _, objective in ipairs(data.objectives or {}) do
if objective.kind ~= "reputation" and objective.kind ~= "spell" then
rows[#rows + 1] = objective
end
end
local lined = type(live) == "table" and #live == #rows
return rows, function(i)
local row = lined and live[i]
if type(row) ~= "table" then
return false, nil
end
return ns.IsTrue(row.finished), row.text
end
end
function internal.Build()
wipe(marks)
wipe(loots)
wipe(giverCache)
wipe(inLog)
local db = module.db
if not QuestieDB.IsReady() then
return
end
for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
local info = C_QuestLog.GetInfo(i)
local questID = type(info) == "table" and not info.isHeader and info.questID
if type(questID) == "number" and questID > 0 then
inLog[questID] = true
local data = quest(questID)
if data then
local complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID)
if complete then
if db.turnIns then
for _, npcID in ipairs(data.finishers and data.finishers.npcs or {}) do
mark(npcID, "turnin", questID)
end
end
elseif db.objectives or db.dropTooltip then
local rows, state = objectiveRows(questID, data)
for n, objective in ipairs(rows) do
local finished, text = state(n)
if not finished and not db.objectives then
if objective.kind == "item" then
local item = QuestieDB.Item(objective.id)
for _, npcID in ipairs(item and item.npcDrops or {}) do
internal.AddLoot(npcID, objective.id, item.name, text)
end
end
elseif not finished then
if objective.kind == "npc" then
mark(objective.id, "slay", questID, text)
elseif objective.kind == "killCredit" then
for _, npcID in ipairs(objective.ids or {}) do
mark(npcID, "slay", questID, text)
end
elseif objective.kind == "item" then
local item = QuestieDB.Item(objective.id)
local drops = item and item.npcDrops or {}
for d = 1, min(#drops, MAX_DROPS) do
mark(drops[d], "loot", questID, text)
end
if db.dropTooltip then
for _, npcID in ipairs(drops) do
internal.AddLoot(npcID, objective.id, item.name, text)
end
end
end
end
end
end
end
end
end
end
function internal.AddLoot(npcID, itemID, name, text)
local list = loots[npcID]
if not list then
list = {}
loots[npcID] = list
end
for _, entry in ipairs(list) do
if entry.item == itemID then
return
end
end
list[#list + 1] = { item = itemID, name = name, text = text }
end

-- Tooltip lines for one NPC: { left, right } pairs, nil when it drops nothing you need.
local function percent(chance)
if chance >= 10 or chance == math.floor(chance) then
return format("%d%%", math.floor(chance + 0.5))
end
return format(chance < 1 and "%.2f%%" or "%.1f%%", chance)
end
internal.Percent = percent
function internal.DropLines(npcID)
local list = loots[npcID]
if not list then
return nil
end
local lines = {}
for _, entry in ipairs(list) do
local rates = QuestieDB.DropRates(entry.item)
local chance = rates and rates[npcID]
local name = entry.name or ("item " .. entry.item)
local progress = progressOf(entry.text)
if progress then
name = name .. " " .. progress
end
lines[#lines + 1] = { name, chance and chance > 0 and percent(chance) or L.QUESTPLATES_DROPS_UNKNOWN, entry.name }
end
return lines
end

-- Whether an NPC has a quest for you now: "available", "repeatable", "low" or nil.
function internal.Giver(npcID)
local known = giverCache[npcID]
if known ~= nil then
return known or nil
end
local best
local npc = QuestieDB.Npc(npcID)
for _, questID in ipairs(npc and npc.questStarts or {}) do
if not inLog[questID] then
local kind = QuestieDB.Availability(questID, quest(questID))
if kind and (kind ~= "low" or module.db.lowLevel) and QuestieDB.Exists(questID) and (not best or RANK[kind] > RANK[best]) then
best = kind
end
end
end
giverCache[npcID] = best or false
return best
end
-- The mark for one unit: { kind, text } or nil.
function internal.MarkFor(unit)
local guid = UnitGUID(unit)
local npcID = ns.IsText(guid) and ns.Units.NpcID(guid)
if not npcID then
return nil
end
local found = marks[npcID]
if found then
local text = module.db.progress and (found.kind == "slay" or found.kind == "loot") and progressOf(found.text) or nil
return { kind = found.kind, text = text, quest = found.quest }
end
if module.db.givers then
local kind = internal.Giver(npcID)
if kind then
return { kind = kind }
end
end
return nil
end

-- The icon on a plate.
local icons = {}
local function setArt(texture, kind)
local art = ART[kind]
texture:SetDesaturated(art.gray and true or false)
texture:SetAlpha(art.gray and 0.7 or 1)
if art.atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(art.atlas) then
texture:SetAtlas(art.atlas)
else
texture:SetTexture(art.texture)
if art.trim then
texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
else
texture:SetTexCoord(0, 1, 0, 1)
end
end
end
local function anchorOf(frame)
local parts = ns.Nameplates.Parts(frame)
local bar = parts.container
local shown = bar and bar.IsVisible and bar:IsVisible()
if ns.IsReadable(shown) and shown then
return bar
end
return parts.name or frame
end
local function place(holder, frame)
local size, side = module.db.size, module.db.side
local anchor = anchorOf(frame)
holder:SetSize(size, size)
holder:ClearAllPoints()
if side == "right" then
holder:SetPoint("LEFT", anchor, "RIGHT", 3, 0)
elseif side == "top" then
holder:SetPoint("BOTTOM", anchor, "TOP", 0, 14)
else
holder:SetPoint("RIGHT", anchor, "LEFT", -3, 0)
end
holder.text:ClearAllPoints()
if side == "right" then
holder.text:SetPoint("LEFT", holder, "RIGHT", 1, 0)
else
holder.text:SetPoint("TOP", holder, "BOTTOM", 0, 1)
end
end
local function show(unit, frame)
local found = internal.MarkFor(unit)
local holder = icons[frame]
if not found then
if holder then
holder:Hide()
end
return
end
if not holder then
holder = CreateFrame("Frame", nil, frame)
holder:SetFrameLevel((frame:GetFrameLevel() or 1) + 5)
holder.icon = holder:CreateTexture(nil, "OVERLAY")
holder.icon:SetAllPoints()
holder.text = holder:CreateFontString(nil, "OVERLAY", "SystemFont_Shadow_Small")
icons[frame] = holder
end
setArt(holder.icon, found.kind)
holder.text:SetText(found.text or "")
place(holder, frame)
holder:Show()
end
local function hide(_, frame)
local holder = icons[frame]
if holder then
holder:Hide()
end
end
local function refreshAll()
ns.Nameplates.ForEach(show)
end
internal.Show, internal.RefreshAll = show, refreshAll
local rebuild = ns.Frames.Coalesce(function()
if module.enabled then
internal.Build()
refreshAll()
end
end, 0.3, module)
local UNIT = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
local function onUnit(tooltip)
if tooltip ~= _G.GameTooltip or not module.enabled or not module.db.dropTooltip then
return
end
local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
if not (ok and ns.IsText(unit)) then
return
end
local guid = UnitGUID(unit)
local npcID = ns.IsText(guid) and ns.Units.NpcID(guid)
local lines = npcID and internal.DropLines(npcID)
if not lines then
return
end
-- The game already lists the quest objective ("- 3/6 Grizzled Bear Heart"): add the chance to that line.
-- Only when no such line is there does the item get a line of its own.
local prefix = tooltip.GetName and tooltip:GetName()
local count = tooltip.NumLines and tooltip:NumLines() or 0
local changed = false
for _, line in ipairs(lines) do
local placed = false
if line[3] and prefix then
for i = 2, count do
local left = _G[prefix .. "TextLeft" .. i]
local text = left and left:GetText()
if ns.IsText(text) and text:find(line[3], 1, true) then
-- Appended to the line's own text: a right-hand text on a line the game added as a single line isn't
-- laid out and covered the objective.
if not text:find(line[2], 1, true) then
left:SetText(text .. " |cffffffff(" .. line[2] .. ")|r")
changed = true
end
placed = true
break
end
end
end
if not placed then
tooltip:AddDoubleLine(line[1], line[2], 1, 0.82, 0, 1, 1, 1)
end
end
if changed then
tooltip:Show()
end
end
internal.OnUnit = onUnit
local hooked = false
function module:OnEnable()
if not hooked and UNIT and _G.TooltipDataProcessor and _G.TooltipDataProcessor.AddTooltipPostCall then
hooked = true
_G.TooltipDataProcessor.AddTooltipPostCall(UNIT, onUnit)
end
internal.Build()
ns.Nameplates.Register(module, { OnAdded = show, OnRemoved = hide })
for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN",
"PLAYER_LEVEL_UP" }) do
self:On(event, rebuild)
end
QuestieDB.OnReady(rebuild)
QuestieDB.OnQuestsChecked(function()
if module.enabled then
refreshAll()
end
end)
end
function module:OnDisable()
ns.Nameplates.Unregister(module)
for _, holder in pairs(icons) do
holder:Hide()
end
end
function module:OnOptionChanged()
if self.enabled then
internal.Build()
refreshAll()
end
end
