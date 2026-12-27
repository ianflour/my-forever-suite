local _, ns = ...
-- Every dungeon and raid: its levels, where its entrance is, its key and attunement, and its quests
-- for this character (done, in the log or still to do) with who gives each one and where. Dungeons,
-- entrances and quests come from QuestieDB; the quests of each dungeon are the ones whose zone is
-- the dungeon, indexed a few hundred at a time the first time the window needs them.
local _G, ipairs, format, concat, sort, lower = _G, ipairs, string.format, table.concat, table.sort, string.lower
local L = ns.L
local module = ns.modules.Attunements
local internal = module.internal
local QuestieDB = ns.QuestieDB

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
done = "|cff40ff40[x]|r", ready = "|cff40ff40[!]|r", active = "|cffffd200[>]|r", todo = "|cff808080[ ]|r",
}
-- An attunement chain that opens a dungeon of another name.
local CHAIN_FOR = { ["Upper Blackrock Spire"] = "Blackrock Spire" }

-- The dungeons: { key = "d:<name>", name, areaID, spots = { { uiMapID, x, y } }, low, high, raid }.
local list
function internal.Dungeons()
if list and (not QuestieDB.IsReady() or list.withQuestie) then
return list
end
list = { withQuestie = QuestieDB.IsReady() }
local byName = {}
local function add(name)
local key = lower(name)
local d = byName[key]
if not d then
d = { key = "d:" .. name, name = name }
byName[key] = d
list[#list + 1] = d
end
return d
end
for _, entry in ipairs(QuestieDB.Dungeons()) do
local d = add(entry.name)
d.areaID, d.spots = entry.areaID, entry.spots
end
for _, instance in pairs(ns.Data.instances or {}) do
local shown = ns.Instances.Name(instance)
local d = byName[lower(instance[2])] or type(shown) == "string" and byName[lower(shown)] or add(instance[2])
d.instance = instance
end
for _, d in ipairs(list) do
local instance = d.instance
d.low, d.high = instance and instance[3], instance and instance[4]
d.raid = instance and instance[5] or false
end
sort(list, function(a, b)
if (a.raid and 1 or 0) ~= (b.raid and 1 or 0) then
return not a.raid
end
local ah, bh = a.high or 99, b.high or 99
if ah ~= bh then
return ah < bh
end
return a.name < b.name
end)
return list
end
function internal.ResetDungeons()
list = nil
end
function internal.DungeonByKey(key)
for _, d in ipairs(internal.Dungeons()) do
if d.key == key then
return d
end
end
end

-- Quests by dungeon: index them once, a bit at a time, then redraw.
local indexing
function internal.IndexDungeonQuests()
if indexing or QuestieDB.AreasIndexed() or not QuestieDB.IsReady() then
return
end
indexing = _G.C_Timer.NewTicker(0.02, function()
if QuestieDB.IndexAreas(400) then
indexing:Cancel()
indexing = nil
if internal.Redraw then
internal.Redraw()
end
end
end)
end
-- Turning the module off stops the indexing (a later IndexDungeonQuests starts it again).
function internal.StopIndexing()
if indexing then
indexing:Cancel()
indexing = nil
end
end

local function flagged(quest)
local Q = _G.C_QuestLog
return Q and Q.IsQuestFlaggedCompleted and ns.IsTrue(Q.IsQuestFlaggedCompleted(quest)) or false
end
local function logState(quest)
local Q = _G.C_QuestLog
local index = Q and Q.GetLogIndexForQuestID and Q.GetLogIndexForQuestID(quest)
if not ns.IsNumber(index) or index <= 0 then
return nil
end
if Q.ReadyForTurnIn and ns.IsTrue(Q.ReadyForTurnIn(quest)) or Q.IsComplete and ns.IsTrue(Q.IsComplete(quest)) then
return "ready"
end
return "active"
end
local function forMe(quest)
local _, _, race = _G.UnitRace("player")
local _, _, class = _G.UnitClass("player")
if race and not QuestieDB.HasRace(quest.races, race) then
return false
end
if class and not QuestieDB.HasClass(quest.classes, class) then
return false
end
return not quest.repeatable
end
-- A dungeon's quests for this character: { id, name, level, state, quest }.
function internal.DungeonQuests(d)
local out = {}
if not (d.areaID and QuestieDB.AreasIndexed()) then
return out
end
for _, questID in ipairs(QuestieDB.QuestsInArea(d.areaID)) do
local quest = QuestieDB.Quest(questID)
if quest and quest.name and forMe(quest) then
out[#out + 1] = {
id = questID, name = ns.Quests.Title(questID) or quest.name, level = quest.level or 0, quest = quest,
state = flagged(questID) and "done" or logState(questID) or "todo",
}
end
end
sort(out, function(a, b)
if a.level ~= b.level then
return a.level < b.level
end
return a.name < b.name
end)
return out
end
-- Done quests, quests, for the list.
function internal.DungeonProgress(d)
local got, quests = 0, internal.DungeonQuests(d)
for _, q in ipairs(quests) do
if q.state == "done" then
got = got + 1
end
end
return got, #quests
end

-- Who gives a quest, where: text and a waypoint target { map, x, y, name } (0-100).
local function starter(quest)
local s = quest.starters
for _, npcID in ipairs(s.npcs) do
local npc = QuestieDB.Npc(npcID)
if npc and npc.name then
local spot = npc.spawns and npc.spawns[1]
local zone = spot and ns.WorldMap.MapName(spot.uiMapID)
local where = spot and format("%s (%.1f, %.1f)", zone or "?", spot.x * 100, spot.y * 100)
or (npc.instances and npc.instances[1] and L.ATTUNEMENTS_INSIDE) or nil
return npc.name .. (where and gray(" - " .. where) or ""),
spot and { spot.uiMapID, spot.x * 100, spot.y * 100, npc.name } or nil
end
end
for _, objectID in ipairs(s.objects) do
local object = QuestieDB.Object(objectID)
if object and object.name then
local spot = object.spawns and object.spawns[1]
return object.name, spot and { spot.uiMapID, spot.x * 100, spot.y * 100, object.name } or nil
end
end
for _, itemID in ipairs(s.items) do
local name = _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(itemID)
return format(L.ATTUNEMENTS_FROM_ITEM, ns.IsText(name) and name or ("#" .. itemID)), nil
end
return nil, nil
end

-- The cards of a dungeon: { title, body, target }.
function internal.DungeonCards(d, showDone)
local cards = {}
local head = {}
if d.low or d.high then
head[#head + 1] = gold(L.ATTUNEMENTS_LEVELS) .. " " .. (d.instance and ns.Instances.Levels(d.instance)
or tostring(d.high or d.low))
end
local spot = d.spots and d.spots[1]
local target
if spot then
local zone = ns.WorldMap.MapName(spot.uiMapID) or "?"
head[#head + 1] = gold(L.ATTUNEMENTS_ENTRANCE) .. " " .. format("%s (%.1f, %.1f)", zone, spot.x * 100, spot.y * 100)
target = { spot.uiMapID, spot.x * 100, spot.y * 100, d.name }
end
for _, k in ipairs(internal.keys) do
if k[2] == d.name then
local name = _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(k[1])
local have = (_G.C_Item.GetItemCount(k[1], true) or 0) > 0
head[#head + 1] = gold(L.ATTUNEMENTS_KEY_LINE) .. " " .. (ns.IsText(name) and name or ("#" .. k[1])) .. "  "
.. (have and green(L.ATTUNEMENTS_HAVE) or gray(L.ATTUNEMENTS_MISSING))
end
end
local side = _G.UnitFactionGroup("player")
side = side == "Horde" and "H" or side == "Alliance" and "A" or ""
for _, a in ipairs(internal.attunements) do
if (a.group or "raid") == "raid" and (a.name == d.name or CHAIN_FOR[a.name] == d.name)
and (a.side == "" or a.side == side) then
local got, of, complete = internal.ChainProgress(a)
head[#head + 1] = gold(L.ATTUNEMENTS_ATTUNE_LINE) .. " " .. a.name .. "  "
.. (complete and green(L.ATTUNEMENTS_DONE) or format(L.ATTUNEMENTS_STEPS, got, of))
end
end
cards[#cards + 1] = { title = d.name .. (d.raid and gray("  " .. L.ATTUNEMENTS_RAID) or ""),
body = concat(head, "\n"), target = target }
-- Its key: where it comes from and the quests that give it.
for _, k in ipairs(internal.keys) do
if k[2] == d.name and QuestieDB.IsReady() then
for _, c in ipairs(internal.KeyCards(k[1], showDone)) do
cards[#cards + 1] = c
end
end
end
if not QuestieDB.IsReady() then
cards[#cards + 1] = { title = gray(L.ATTUNEMENTS_DUNGEON_NO_QUESTIE) }
return cards
end
if not QuestieDB.AreasIndexed() then
internal.IndexDungeonQuests()
cards[#cards + 1] = { title = gray(L.ATTUNEMENTS_DUNGEON_INDEXING) }
return cards
end
local chains = internal.DungeonChains(d)
if #chains == 0 then
cards[#cards + 1] = { title = gray(L.ATTUNEMENTS_DUNGEON_NO_QUESTS) }
end
for _, c in ipairs(chains) do
local last = QuestieDB.Quest(c.last)
internal.ChainCardsFor(cards, c.steps, ns.Quests.Title(c.last) or last and last.name or "?", showDone, d.areaID)
end
return cards
end
-- Quest chains, from QuestieDB's prerequisites: everything a quest needs first, in order, then
-- the quest. Of the "any one of" prerequisites, the one you did (or the first you can do).
local MAX_CHAIN = 40
function internal.Chain(questID)
local out, seen = {}, {}
local function visit(q, depth)
if seen[q] or depth > MAX_CHAIN or #out >= MAX_CHAIN then
return
end
seen[q] = true
local info = QuestieDB.Quest(q)
if not info then
return
end
for _, before in ipairs(info.prerequisites and info.prerequisites.all or {}) do
visit(before, depth + 1)
end
local any = info.prerequisites and info.prerequisites.any or {}
local pick
for _, before in ipairs(any) do
if flagged(before) then
pick = before
break
end
end
if not pick then
for _, before in ipairs(any) do
local b = QuestieDB.Quest(before)
if b and forMe(b) then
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
-- A dungeon's chains: each ends at one of its quests; a quest that's part of a longer chain
-- isn't shown again on its own. { steps = { questIDs }, last = questID }.
function internal.DungeonChains(d)
local quests = internal.DungeonQuests(d)
local chains, inner = {}, {}
for _, q in ipairs(quests) do
local steps = internal.Chain(q.id)
chains[#chains + 1] = { steps = steps, last = q.id }
for i = 1, #steps - 1 do
inner[steps[i]] = true
end
end
local out = {}
for _, c in ipairs(chains) do
if not inner[c.last] then
out[#out + 1] = c
end
end
return out
end
local function stepState(questID)
return flagged(questID) and "done" or logState(questID) or "todo"
end
-- The cards of one chain: a heading, then a card per step.
local function chainCards(cards, steps, title, showDone, inArea)
local got = 0
for _, q in ipairs(steps) do
if flagged(q) then
got = got + 1
end
end
if #steps > 1 then
cards[#cards + 1] = { title = gold(format(L.ATTUNEMENTS_CHAIN, title, got, #steps)) }
end
for i, questID in ipairs(steps) do
local quest = QuestieDB.Quest(questID)
if quest then
local state = stepState(questID)
local lines = {}
local who, at = starter(quest)
if who then
lines[#lines + 1] = gold(L.ATTUNEMENTS_GIVER) .. " " .. who
end
local objective = quest.objectivesText and concat(quest.objectivesText, " ")
if objective and objective ~= "" then
lines[#lines + 1] = "|cffd8d8d8" .. objective .. "|r"
end
local name = ns.Quests.Title(questID) or quest.name or ("#" .. questID)
local where = inArea and quest.areaID ~= inArea and gray("  " .. L.ATTUNEMENTS_OUTSIDE) or ""
cards[#cards + 1] = {
title = format("%s %s%s %s%s", MARK[state], #steps > 1 and (i .. ". ") or "",
state == "done" and gray(name) or name, gray(format(L.ATTUNEMENTS_LEVEL, quest.level or 0)), where),
body = (state ~= "done" or showDone) and concat(lines, "\n") or nil,
target = state == "todo" and at or nil,
}
end
end
end
internal.ChainCardsFor = chainCards

-- Keys: the module's list, plus the ones it didn't have.
local MORE_KEYS = {
{ 12344, "Blackrock Spire" }, { 13704, "Scholomance" }, { 16309, "Onyxia's Lair" }, { 17191, "Maraudon" },
}
do
local have = {}
for _, k in ipairs(internal.keys) do
have[k[1]] = true
end
for _, k in ipairs(MORE_KEYS) do
if not have[k[1]] then
internal.keys[#internal.keys + 1] = k
end
end
end
-- A key's cards: whether you have it, where it drops or is sold, and the chain of every quest that
-- gives it.
function internal.KeyCards(itemID, showDone)
local cards = {}
local key
for _, k in ipairs(internal.keys) do
if k[1] == itemID then
key = k
end
end
local name = _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(itemID)
local item = QuestieDB.IsReady() and QuestieDB.Item(itemID) or nil
name = ns.IsText(name) and name or item and item.name or ("#" .. itemID)
local have = (_G.C_Item.GetItemCount(itemID, true) or 0) > 0
local head = { gold(L.ATTUNEMENTS_OPENS) .. " " .. (key and key[2] or "?") }
local function who(list, kind)
local names = {}
for _, entityID in ipairs(list or {}) do
local e = kind == "npc" and QuestieDB.Npc(entityID) or QuestieDB.Object(entityID)
if e and e.name and #names < 4 then
local spot = e.spawns and e.spawns[1]
local zone = spot and ns.WorldMap.MapName(spot.uiMapID)
names[#names + 1] = e.name .. (zone and gray(" - " .. zone) or "")
end
end
return #names > 0 and concat(names, gray(L.ATTUNEMENTS_OR)) or nil
end
if item then
local drops = who(item.npcDrops, "npc")
if drops then
head[#head + 1] = gold(L.ATTUNEMENTS_DROPS) .. " " .. drops
end
local objects = who(item.objectDrops, "object")
if objects then
head[#head + 1] = gold(L.ATTUNEMENTS_IN_OBJECT) .. " " .. objects
end
local vendors = who(item.vendors, "npc")
if vendors then
head[#head + 1] = gold(L.ATTUNEMENTS_SOLD) .. " " .. vendors
end
else
local from = internal.SourceText(itemID)
if from then
head[#head + 1] = from
end
end
cards[#cards + 1] = { title = format("%s %s", have and MARK.done or MARK.todo, name) .. "  "
.. (have and green(L.ATTUNEMENTS_HAVE) or gray(L.ATTUNEMENTS_MISSING)), body = concat(head, "\n") }
for _, questID in ipairs(item and item.questRewards or {}) do
local quest = QuestieDB.Quest(questID)
if quest and forMe(quest) then
chainCards(cards, internal.Chain(questID), ns.Quests.Title(questID) or quest.name or name, showDone)
end
end
if item and #item.questRewards == 0 and not (item.npcDrops[1] or item.objectDrops[1] or item.vendors[1]) then
cards[#cards + 1] = { title = gray(L.ATTUNEMENTS_KEY_UNKNOWN) }
end
return cards
end

-- The list's entries: { key, name, sub, done }.
function internal.DungeonEntries()
local entries = {}
local indexed = QuestieDB.AreasIndexed()
for _, d in ipairs(internal.Dungeons()) do
local got, of = 0, 0
if indexed then
got, of = internal.DungeonProgress(d)
end
local range = d.high and (d.low and d.low ~= d.high and format("%d-%d", d.low, d.high) or tostring(d.high)) or ""
entries[#entries + 1] = {
key = d.key, name = d.name, done = of > 0 and got == of,
sub = (of > 0 and format("%d/%d  ", got, of) or "") .. gray(range),
}
end
return entries
end
