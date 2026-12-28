local _, ns = ...
-- Quest Pins: from QuestieDB, pins on the zone map and the minimap for the quests you can pick
-- up (!), where the work of the quests in your log is (kill, loot, use, go to), and who takes in
-- the ones that are complete (?).
local pairs, ipairs, type, format, floor, min, select = pairs, ipairs, type, string.format, math.floor,
math.min, select
local C_QuestLog, C_Map, C_Timer = C_QuestLog, C_Map, C_Timer
local L = ns.L
local QuestieDB = ns.QuestieDB
local Quests = ns.Quests
local module = ns.NewModule("QuestPins", L.QUESTPINS_DESC, {
enabled = false,
worldMap = true,
minimap = true,
available = true,
lowLevel = false,
objectives = true,
turnIns = true,
mapSize = 100,
minimapSize = 14,
})
module.title = L.QUESTPINS_TITLE
module.category = "quests"
module.added = "1.12.0"
QuestieDB.Require(module)
module.internal = {}
local internal = module.internal
local SHOW, LOOK = L.QUESTPINS_SECTION_SHOW, L.QUESTPINS_SECTION_LOOK
module.options = {
{ key = "worldMap", name = L.QUESTPINS_WORLDMAP, description = L.QUESTPINS_WORLDMAP_DESC, section = SHOW },
{ key = "minimap", name = L.QUESTPINS_MINIMAP, description = L.QUESTPINS_MINIMAP_DESC, section = SHOW },
{ key = "available", name = L.QUESTPINS_AVAILABLE, description = L.QUESTPINS_AVAILABLE_DESC, section = SHOW },
{ key = "lowLevel", name = L.QUESTPINS_LOWLEVEL, description = L.QUESTPINS_LOWLEVEL_DESC, section = SHOW,
requires = "available" },
{ key = "objectives", name = L.QUESTPINS_OBJECTIVES, description = L.QUESTPINS_OBJECTIVES_DESC, section = SHOW },
{ key = "turnIns", name = L.QUESTPINS_TURNINS, description = L.QUESTPINS_TURNINS_DESC, section = SHOW },
{ key = "mapSize", name = L.QUESTPINS_MAPSIZE, description = L.QUESTPINS_MAPSIZE_DESC, section = LOOK,
requires = "worldMap", min = 50, max = 200, step = 10, format = "%d%%" },
{ key = "minimapSize", name = L.QUESTPINS_MINIMAPSIZE, description = L.QUESTPINS_MINIMAPSIZE_DESC, section = LOOK,
requires = "minimap", min = 8, max = 24, step = 1, format = L.ICONMARK_PIXELS },
}

-- Kinds of pin, most important first: a pin standing for several takes the first one's look.
local RANK = { turnin = 6, available = 5, repeatable = 4, low = 3, slay = 2, loot = 2, use = 2, event = 1 }
local ART = {
turnin = { atlas = ns.MapPins.Atlas("QuestTurnin", "Interface\\GossipFrame\\ActiveQuestIcon") },
available = { atlas = ns.MapPins.Atlas("QuestNormal", "Interface\\GossipFrame\\AvailableQuestIcon") },
repeatable = { atlas = ns.MapPins.Atlas("QuestDaily", "QuestNormal", "Interface\\GossipFrame\\DailyQuestIcon") },
low = { atlas = ns.MapPins.Atlas("QuestNormal", "Interface\\GossipFrame\\AvailableQuestIcon"), desaturated = true,
alpha = 0.7 },
slay = { texture = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" },
loot = { texture = "Interface\\Icons\\INV_Misc_Bag_10", round = true, trim = true },
use = { texture = "Interface\\Icons\\INV_Misc_Gear_01", round = true, trim = true },
event = { texture = "Interface\\Icons\\INV_Misc_Map_01", round = true, trim = true },
}
for _, art in pairs(ART) do
-- MapPins.Atlas hands back the last name when no atlas exists: a file path is a texture.
if art.atlas and art.atlas:find("\\", 1, true) then
art.texture, art.atlas = art.atlas, nil
end
end
internal.ART, internal.RANK = ART, RANK
local MAX_DROPS = 30

-- QuestieDB entities, read once and kept while in use: weak, so the quests, NPCs and items of every map
-- looked at don't pile up for the whole session (each is a big table; reading one again is cheap).
local WEAK = { __mode = "v" }
local cache = { Quest = setmetatable({}, WEAK), Npc = setmetatable({}, WEAK), Object = setmetatable({}, WEAK),
Item = setmetatable({}, WEAK) }
local function get(kind, entityID)
local known = cache[kind][entityID]
if known == nil then
known = QuestieDB[kind](entityID) or false
cache[kind][entityID] = known
end
return known or nil
end
internal.get = get
local function entityName(kind, entityID)
local entity = get(kind == "object" and "Object" or "Npc", entityID)
return entity and entity.name or "?"
end

-- The player and the quests already done.
local player = {}
local function readPlayer()
player.level = UnitLevel and UnitLevel("player") or 1
player.race = select(3, UnitRace("player"))
player.class = select(3, UnitClass("player"))
local range = UnitQuestTrivialLevelRange and UnitQuestTrivialLevelRange("player")
player.trivial = ns.IsNumber(range) and range or 8
end
internal.player = player
local done = {}
local function completed(questID)
local known = done[questID]
if known == nil then
local check = C_QuestLog.IsQuestFlaggedCompleted
known = check and check(questID) and true or false
done[questID] = known
end
return known
end
local inLog = {}
local function readLog()
for key in pairs(inLog) do
inLog[key] = nil
end
local list = {}
for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
local info = C_QuestLog.GetInfo(i)
if type(info) == "table" and not info.isHeader and type(info.questID) == "number" and info.questID > 0 then
inLog[info.questID] = true
list[#list + 1] = info.questID
end
end
return list
end
-- Whether you can pick the quest up now: the suite's shared QuestieDB check. False, or the pin
-- kind: "available", "repeatable" or "low" (gray to you).
function internal.Available(questID)
if inLog[questID] then
return false
end
return (QuestieDB.Availability(questID, get("Quest", questID)))
end

-- The pins of one map: one per spawn spot, standing for every quest it serves there.
local pinsOf = {}
local function newBuilder(mapID)
local pins, byKey = {}, {}
local function add(x, y, entity, kind, questID, text)
local key = entity .. ":" .. floor(x * 1000) .. ":" .. floor(y * 1000)
local pin = byKey[key]
if not pin then
pin = { x = x, y = y, entity = entity, kind = kind, entries = {}, mapID = mapID }
byKey[key] = pin
pins[#pins + 1] = pin
end
if RANK[kind] > RANK[pin.kind] then
pin.kind = kind
end
pin.entries[#pin.entries + 1] = { quest = questID, kind = kind, text = text }
end
return pins, add
end
local function spotsOn(entity, mapID, fn)
for _, spot in ipairs(entity and entity.spawns or {}) do
if spot.uiMapID == mapID then
fn(spot.x, spot.y)
end
end
end
local function addEntity(add, mapID, kind, entityID, pinKind, questID, text)
local entity = get(kind == "object" and "Object" or "Npc", entityID)
spotsOn(entity, mapID, function(x, y)
add(x, y, (kind == "object" and "o" or "n") .. entityID, pinKind, questID, text)
end)
end
-- Objective rows from QuestieDB lined up with the client's objectives, to skip finished ones.
local function finishedObjectives(questID, quest)
local live = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(questID)
local rows = {}
for _, objective in ipairs(quest.objectives) do
if objective.kind ~= "reputation" and objective.kind ~= "spell" then
rows[#rows + 1] = objective
end
end
local finished = {}
if type(live) == "table" and #live == #rows then
for i, objective in ipairs(rows) do
finished[objective] = type(live[i]) == "table" and ns.IsTrue(live[i].finished) or false
end
end
return rows, finished, live
end
local function addQuestWork(add, mapID, questID, quest)
local rows, finished, live = finishedObjectives(questID, quest)
for i, objective in ipairs(rows) do
if not finished[objective] then
local text = type(live) == "table" and #live == #rows and type(live[i]) == "table" and live[i].text or nil
if objective.kind == "npc" then
addEntity(add, mapID, "npc", objective.id, "slay", questID, text)
elseif objective.kind == "killCredit" then
for _, npcID in ipairs(objective.ids or {}) do
addEntity(add, mapID, "npc", npcID, "slay", questID, text)
end
elseif objective.kind == "object" then
addEntity(add, mapID, "object", objective.id, "use", questID, text)
elseif objective.kind == "item" then
local item = get("Item", objective.id)
if item then
for n = 1, min(#item.npcDrops, MAX_DROPS) do
addEntity(add, mapID, "npc", item.npcDrops[n], "loot", questID, text)
end
for n = 1, min(#item.objectDrops, MAX_DROPS) do
addEntity(add, mapID, "object", item.objectDrops[n], "loot", questID, text)
end
end
end
end
end
for n, extra in ipairs(quest.extras) do
spotsOn(extra, mapID, function(x, y)
add(x, y, "e" .. questID .. "-" .. n, "event", questID, extra.text)
end)
end
end
function internal.Pins(mapID)
local known = pinsOf[mapID]
if known then
return known
end
local db = module.db
local pins, add = newBuilder(mapID)
if QuestieDB.IsReady() then
for _, questID in ipairs(readLog()) do
local quest = get("Quest", questID)
if quest then
local complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID)
if complete then
if db.turnIns then
for _, npcID in ipairs(quest.finishers.npcs) do
addEntity(add, mapID, "npc", npcID, "turnin", questID)
end
for _, objectID in ipairs(quest.finishers.objects) do
addEntity(add, mapID, "object", objectID, "turnin", questID)
end
end
elseif db.objectives then
addQuestWork(add, mapID, questID, quest)
end
end
end
local starters = db.available and QuestieDB.StartersIn(mapID)
if starters then
for _, starter in ipairs(starters) do
local kind = internal.Available(starter.quest)
-- Only quests the server has confirmed: the others aren't in the game (yet).
if kind and (kind ~= "low" or db.lowLevel) and QuestieDB.Exists(starter.quest) then
add(starter.x, starter.y, (starter.kind == "object" and "o" or "n") .. starter.id, kind, starter.quest)
end
end
end
end
pinsOf[mapID] = pins
return pins
end

-- Tooltip.
local KIND_TEXT = {
turnin = "QUESTPINS_KIND_TURNIN", available = "QUESTPINS_KIND_AVAILABLE", repeatable = "QUESTPINS_KIND_AVAILABLE",
low = "QUESTPINS_KIND_AVAILABLE", slay = "QUESTPINS_KIND_SLAY", loot = "QUESTPINS_KIND_LOOT",
use = "QUESTPINS_KIND_USE", event = "QUESTPINS_KIND_EVENT",
}
local GREEN = { r = 0.25, g = 1, b = 0.25 }
local GRAY = { r = 0.6, g = 0.6, b = 0.6 }
local WHITE = { r = 1, g = 1, b = 1 }
local GOLD = { r = 1, g = 0.82, b = 0 }
local function questTitle(questID)
local quest = get("Quest", questID)
local name = Quests.Title(questID) or quest and quest.name or ("#" .. questID)
local level = quest and quest.level
if level and level > 0 then
return Quests.LevelTag(questID, level) .. " " .. name
end
return name
end
function internal.Title(pin)
local entity = pin.entity
local kind, entityID = entity:sub(1, 1), tonumber(entity:match("^%a(%d+)"))
if kind == "e" then
local entry = pin.entries[1]
return entry.text or questTitle(entry.quest)
end
return entityName(kind == "o" and "object" or "npc", entityID)
end
function internal.Lines(pin)
local lines, seen = {}, {}
for _, entry in ipairs(pin.entries) do
local key = entry.quest .. entry.kind .. (entry.text or "")
if not seen[key] then
seen[key] = true
local color = entry.kind == "turnin" and GREEN or entry.kind == "low" and GRAY
or (entry.kind == "available" or entry.kind == "repeatable") and GOLD or WHITE
lines[#lines + 1] = { L[KIND_TEXT[entry.kind]] .. questTitle(entry.quest), color }
if entry.text and pin.entity:sub(1, 1) ~= "e" then
lines[#lines + 1] = { "   " .. entry.text, WHITE }
end
end
end
return lines
end
-- The quest a click opens: one in your log, else the first.
function internal.MainQuest(pin)
for _, entry in ipairs(pin.entries) do
if inLog[entry.quest] then
return entry.quest
end
end
return pin.entries[1] and pin.entries[1].quest
end
-- Shows the quest log's detail popup without the UI panel manager: QuestLogPopupDetailFrame_Show
-- and ToggleQuestLog go through ShowUIPanel, which, called from addon code, taints the panel
-- manager; the world map then opens tainted and its quest pins are blocked in combat.
local function showDetails(questID)
return ns.Quests.OpenDetails(questID)
end
function internal.OpenQuest(questID)
if not (questID and inLog[questID]) then
return
end
showDetails(questID)
end

-- Changes: forget the built pins and tell the map and the minimap.
local listeners = {}
function internal.OnChanged(fn)
listeners[#listeners + 1] = fn
end
local function changed()
for key in pairs(pinsOf) do
pinsOf[key] = nil
end
readPlayer()
for _, fn in ipairs(listeners) do
ns.Call(fn)
end
end
internal.Changed = changed
local changedSoon = ns.Frames.Coalesce(changed, 0.5, module)
local function onTurnedIn(_, questID)
if type(questID) == "number" then
done[questID] = true
end
changedSoon()
end
local function onLevel()
for key in pairs(done) do
done[key] = nil
end
changedSoon()
end
-- The givers index builds a few hundred quests a frame after QuestieDB loads.
local STEP = 300
local indexing
local function index()
if indexing then
return
end
indexing = C_Timer.NewTicker(0, function(ticker)
if not module.enabled then
ticker:Cancel()
indexing = nil
return
end
if QuestieDB.IndexStarters(STEP) then
ticker:Cancel()
indexing = nil
changed()
end
end)
end
internal.Index = index
function module:OnEnable()
readPlayer()
self:On("QUEST_LOG_UPDATE", changedSoon)
self:On("QUEST_ACCEPTED", changedSoon)
self:On("QUEST_REMOVED", changedSoon)
self:On("QUEST_TURNED_IN", onTurnedIn)
self:On("PLAYER_LEVEL_UP", onLevel)
self:On("SKILL_LINES_CHANGED", changedSoon)
QuestieDB.OnReady(function()
if module.enabled then
index()
changed()
end
end)
QuestieDB.OnQuestsChecked(function()
if module.enabled then
changed()
end
end)
internal.EnableMap()
internal.EnableMinimap()
end
function module:OnDisable()
internal.DisableMap()
internal.DisableMinimap()
end
function module:OnOptionChanged()
if self.enabled then
changed()
end
end
