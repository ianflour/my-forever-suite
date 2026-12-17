local _, ns = ...
local type, pairs, ipairs, pcall, next = type, pairs, ipairs, pcall, next
local loadstring, setfenv = loadstring, setfenv
local floor, min, sort = math.floor, math.min, table.sort
local L = ns.L
local QuestieDB = {}
ns.QuestieDB = QuestieDB
QuestieDB.ADDON = "QuestieDB"
QuestieDB.CONTRACT = 1
local KINDS = { Quest = true, Npc = true, Item = true, Object = true }
local FIELDS = {
Quest = { "name", "questLevel", "requiredLevel", "requiredMaxLevel", "startedBy", "finishedBy",
"objectives", "objectivesText", "preQuestGroup", "preQuestSingle", "nextQuestInChain",
"exclusiveTo", "zoneOrSort", "requiredRaces", "requiredClasses", "sourceItemId",
"requiredSourceItems", "requiredSkill", "breadcrumbForQuestId", "questFlags", "specialFlags",
"requiredMinRep", "requiredMaxRep", "childQuests", "parentQuest", "extraObjectives" },
Npc = { "name", "subName", "minLevel", "maxLevel", "rank", "spawns", "zoneID", "questStarts",
"questEnds", "friendlyToFaction", "npcFlags" },
Item = { "name", "npcDrops", "objectDrops", "itemDrops", "vendors", "questRewards", "startQuest",
"relatedQuests", "itemLevel", "requiredLevel", "class", "subClass", "teachesSpell" },
Object = { "name", "spawns", "zoneID", "questStarts", "questEnds" },
}
local status
local lib
local function try(fn, ...)
if type(fn) ~= "function" then
return nil
end
local ok, result = pcall(fn, ...)
if ok then
return result
end
return nil
end
local function hasFields(api, kind)
local meta = type(api.Meta) == "table" and api.Meta or nil
if not meta then
return false
end
local keys = type(meta[kind]) == "table" and meta[kind].keys
if type(keys) ~= "table" then
local spelled = meta[kind .. "Meta"]
keys = type(spelled) == "table" and spelled[kind:sub(1, 1):lower() .. kind:sub(2) .. "Keys"]
end
if type(keys) ~= "table" then
return false
end
for _, field in ipairs(FIELDS[kind]) do
if keys[field] == nil then
return false
end
end
return true
end
local function check(api)
if type(api) ~= "table" or type(api.RequireContract) ~= "function" then
return "shape"
end
local ok, fits = pcall(api.RequireContract, QuestieDB.CONTRACT)
if not ok then
return "shape"
end
if not fits then
return "contract"
end
for kind in pairs(KINDS) do
local entity = api[kind]
if type(entity) ~= "table" or type(entity.GetAll) ~= "function"
or type(entity.GetAllIds) ~= "function" or not hasFields(api, kind) then
return "shape"
end
end
return "ready"
end
local function api()
if lib then
return status == "ready" and lib or nil
end
local found = LibQuestieDB
if type(found) ~= "table" then
return nil
end
lib, status = found, check(found)
return status == "ready" and lib or nil
end
local function addon()
local addons = C_AddOns
if type(addons) ~= "table" then
return false, false, false, false
end
local name = QuestieDB.ADDON
local loaded = try(addons.IsAddOnLoaded, name) and true or false
local installed = loaded
local loadable = false
if type(addons.GetAddOnInfo) == "function" then
local ok, found, _, _, canLoad, reason = pcall(addons.GetAddOnInfo, name)
if ok and found and reason ~= "MISSING" then
installed = true
loadable = (canLoad or reason == "DEMAND_LOADED") and true or false
end
end
if not installed and type(addons.DoesAddOnExist) == "function" then
installed = try(addons.DoesAddOnExist, name) and true or false
end
local onDemand = try(addons.IsAddOnLoadOnDemand, name) and true or false
return installed, loaded, loadable, onDemand
end
function QuestieDB.Status()
if api() then
return "ready"
end
if lib then
return status or "shape"
end
local installed, loaded, loadable, onDemand = addon()
if not installed then
return "missing"
end
if not loaded and onDemand and loadable then
return "waiting"
end
if loaded then
return "shape"
end
return "off"
end
function QuestieDB.IsAvailable()
local now = QuestieDB.Status()
return now == "ready" or now == "waiting"
end
function QuestieDB.IsReady()
return api() ~= nil
end
function QuestieDB.Problem()
local now = QuestieDB.Status()
return now == "contract" or now == "shape"
end
local waiting = {}
local listening = false
local function onLoaded()
listening = false
local fns = waiting
waiting = {}
if not api() then
return
end
for fn in pairs(fns) do
ns.Call(fn)
end
end
local function load()
local addons = C_AddOns
if type(addons) == "table" then
try(addons.LoadAddOn, QuestieDB.ADDON)
end
end
function QuestieDB.OnReady(fn)
if api() then
fn()
return
end
local now = QuestieDB.Status()
if now ~= "waiting" then
return
end
waiting[fn] = true
if not listening then
listening = true
ns.AddOns.WhenLoaded(QuestieDB.ADDON, onLoaded)
ns.AfterCombat(load)
end
end
function QuestieDB.Cancel(fn)
waiting[fn] = nil
if listening and not next(waiting) then
listening = false
ns.AddOns.Cancel(QuestieDB.ADDON, onLoaded)
end
end
function QuestieDB.Info()
local info = { status = QuestieDB.Status() }
local addons = C_AddOns
if type(addons) == "table" then
info.version = try(addons.GetAddOnMetadata, QuestieDB.ADDON, "Version")
end
local found = LibQuestieDB
if type(found) == "table" then
local contract, minContract, mode = found.contractVersion, found.minSupportedContract, found.readMode
info.contract = type(contract) == "number" and contract or nil
info.minContract = type(minContract) == "number" and minContract or nil
info.readMode = type(mode) == "string" and mode or nil
end
return info
end
local function id(value)
if type(value) == "number" and value ~= 0 then
return value
end
return nil
end
local number = id
local function level(value)
local n = number(value)
return n and n > 0 and n or nil
end
local function str(value)
return type(value) == "string" and value or nil
end
local function ids(list)
local out = {}
if type(list) == "table" then
for _, value in ipairs(list) do
if id(value) then
out[#out + 1] = value
end
end
end
return out
end
local function prerequisites(list)
local out = ids(list)
for i, value in ipairs(out) do
if value < 0 then
out[i] = -value
end
end
return out
end
local function strings(list)
local out = {}
if type(list) == "table" then
for _, value in ipairs(list) do
if type(value) == "string" then
out[#out + 1] = value
end
end
end
return out
end
local function read(kind, entityID)
local found = api()
if not found or type(entityID) ~= "number" then
return nil
end
local entity = found[kind]
local values = try(entity.GetAll, entityID, FIELDS[kind])
if type(values) ~= "table" then
return nil
end
local fields = {}
for i, field in ipairs(FIELDS[kind]) do
fields[field] = values[i]
end
return fields
end
local zones
local function source(value)
if type(value) == "table" then
return value
end
if type(value) ~= "string" or not loadstring then
return nil
end
local chunk = loadstring(value)
if not chunk then
return nil
end
setfenv(chunk, {})
local result = try(chunk)
return type(result) == "table" and result or nil
end
local function support(name)
local found = api()
local lib_ = found and found.Support
if type(lib_) ~= "table" then
return nil
end
local module = try(lib_.Get, name)
return type(module) == "table" and module or nil
end
local function loadZones()
zones = {}
local zoneDB = support("ZoneDB")
local private = zoneDB and type(zoneDB.private) == "table" and zoneDB.private
if not private then
return
end
for _, list in ipairs({ source(private.areaIdToUiMapId) or {}, source(private.areaIdToUiMapIdOverride) or {} }) do
for area, map in pairs(list) do
if type(area) == "number" and type(map) == "number" then
zones[area] = map ~= 0 and map or false
end
end
end
end
function QuestieDB.UiMapID(areaID)
if not api() or type(areaID) ~= "number" then
return nil
end
if not zones then
loadZones()
end
return zones[areaID] or nil
end
local dungeons
function QuestieDB.Dungeons()
if dungeons or not api() then
return dungeons or {}
end
dungeons = {}
local zoneDB = support("ZoneDB")
local list = zoneDB and type(zoneDB.private) == "table" and source(zoneDB.private.dungeons)
for area, entry in pairs(list or {}) do
local name, places = type(entry) == "table" and entry[1], type(entry) == "table" and entry[4]
if type(area) == "number" and type(name) == "string" and type(places) == "table" then
local spots = {}
for _, place in ipairs(places) do
local map = type(place) == "table" and QuestieDB.UiMapID(place[1])
if map and type(place[2]) == "number" and type(place[3]) == "number" then
spots[#spots + 1] = { uiMapID = map, x = place[2] / 100, y = place[3] / 100 }
end
end
if #spots > 0 then
dungeons[#dungeons + 1] = { areaID = area, name = name, spots = spots }
end
end
end
return dungeons
end
local function spawns(list)
local out, instances = {}, {}
if type(list) ~= "table" then
return out, instances
end
for area, points in pairs(list) do
if type(area) == "number" and type(points) == "table" then
local map = QuestieDB.UiMapID(area)
for _, point in ipairs(points) do
local x, y = type(point) == "table" and point[1], type(point) == "table" and point[2]
if type(x) == "number" and type(y) == "number" then
if x == -1 and y == -1 then
instances[#instances + 1] = area
elseif map then
out[#out + 1] = { uiMapID = map, x = x / 100, y = y / 100, areaID = area,
phase = id(point[3]) }
end
end
end
end
end
return out, instances
end
local function objectives(groups)
local out = {}
if type(groups) ~= "table" then
return out
end
local function each(group, fn)
if type(groups[group]) == "table" then
for _, row in ipairs(groups[group]) do
if type(row) == "table" then
fn(row)
end
end
end
end
for group, kind in ipairs({ "npc", "object", "item" }) do
each(group, function(row)
if id(row[1]) then
out[#out + 1] = { kind = kind, id = row[1], text = str(row[2]) }
end
end)
end
local rep = groups[4]
if type(rep) == "table" and id(rep[1]) and type(rep[2]) == "number" then
out[#out + 1] = { kind = "reputation", id = rep[1], value = rep[2] }
end
each(5, function(row)
if id(row[2]) then
out[#out + 1] = { kind = "killCredit", id = row[2], ids = ids(row[1]), text = str(row[3]) }
end
end)
each(6, function(row)
if id(row[1]) then
out[#out + 1] = { kind = "spell", id = row[1], text = str(row[2]), itemID = id(row[3]) }
end
end)
return out
end
local REFERENCES = { monster = "npcs", object = "objects", item = "items" }
local function extras(rows)
local out = {}
if type(rows) ~= "table" then
return out
end
for _, row in ipairs(rows) do
if type(row) == "table" then
local list, instances = spawns(row[1])
local extra = { text = str(row[3]), spawns = list, instances = instances, npcs = {},
objects = {}, items = {} }
for _, ref in ipairs(type(row[5]) == "table" and row[5] or {}) do
local into = type(ref) == "table" and REFERENCES[ref[1]]
if into and id(ref[2]) then
local refs = extra[into]
refs[#refs + 1] = ref[2]
end
end
out[#out + 1] = extra
end
end
return out
end
local QUEST_RAID, QUEST_DAILY, QUEST_WEEKLY, QUEST_MONTHLY = 64, 4096, 32768, 65536
local function hasFlag(mask, bit)
return floor(mask / bit) % 2 == 1
end
local function group(tbl, index)
return ids(type(tbl) == "table" and tbl[index] or nil)
end
local function reputation(pair)
if type(pair) == "table" and id(pair[1]) and type(pair[2]) == "number" then
return { id = pair[1], value = pair[2] }
end
return nil
end
function QuestieDB.Quest(questID)
local f = read("Quest", questID)
if not f then
return nil
end
local zone = type(f.zoneOrSort) == "number" and f.zoneOrSort or 0
local flags = type(f.questFlags) == "number" and f.questFlags or 0
local special = type(f.specialFlags) == "number" and f.specialFlags or 0
local skill = type(f.requiredSkill) == "table" and id(f.requiredSkill[1])
and { id = f.requiredSkill[1], value = type(f.requiredSkill[2]) == "number" and f.requiredSkill[2] or 0 }
return {
id = questID,
name = str(f.name),
level = level(f.questLevel),
requiredLevel = level(f.requiredLevel),
maxLevel = level(f.requiredMaxLevel),
races = number(f.requiredRaces),
classes = number(f.requiredClasses),
areaID = zone > 0 and zone or nil,
uiMapID = zone > 0 and QuestieDB.UiMapID(zone) or nil,
sortID = zone < 0 and -zone or nil,
starters = { npcs = group(f.startedBy, 1), objects = group(f.startedBy, 2), items = group(f.startedBy, 3) },
finishers = { npcs = group(f.finishedBy, 1), objects = group(f.finishedBy, 2) },
objectives = objectives(f.objectives),
extras = extras(f.extraObjectives),
objectivesText = strings(f.objectivesText),
prerequisites = { all = prerequisites(f.preQuestGroup), any = prerequisites(f.preQuestSingle) },
next = id(f.nextQuestInChain),
children = ids(f.childQuests),
parent = id(f.parentQuest),
exclusiveTo = ids(f.exclusiveTo),
breadcrumbFor = id(f.breadcrumbForQuestId),
sourceItemID = id(f.sourceItemId),
requiredSkill = skill or nil,
flags = flags,
specialFlags = special,
repeatable = special % 2 == 1 or hasFlag(flags, QUEST_DAILY) or hasFlag(flags, QUEST_WEEKLY) or hasFlag(flags, QUEST_MONTHLY),
raid = hasFlag(flags, QUEST_RAID),
tag = ns.Quests.Tag(questID),
minRep = reputation(f.requiredMinRep),
maxRep = reputation(f.requiredMaxRep),
}
end
function QuestieDB.Npc(npcID)
local f = read("Npc", npcID)
if not f then
return nil
end
local list, instances = spawns(f.spawns)
local friendly = f.friendlyToFaction
return {
id = npcID,
name = str(f.name),
subName = str(f.subName),
minLevel = number(f.minLevel),
maxLevel = number(f.maxLevel),
rank = type(f.rank) == "number" and f.rank or 0,
flags = type(f.npcFlags) == "number" and f.npcFlags or 0,
friendlyTo = (friendly == "A" or friendly == "H" or friendly == "AH") and friendly or nil,
areaID = id(f.zoneID),
uiMapID = id(f.zoneID) and QuestieDB.UiMapID(f.zoneID) or nil,
spawns = list,
instances = instances,
questStarts = ids(f.questStarts),
questEnds = ids(f.questEnds),
}
end
function QuestieDB.Item(itemID)
local f = read("Item", itemID)
if not f then
return nil
end
return {
id = itemID,
name = str(f.name),
level = number(f.itemLevel),
requiredLevel = number(f.requiredLevel),
class = type(f.class) == "number" and f.class or nil,
subClass = type(f.subClass) == "number" and f.subClass or nil,
npcDrops = ids(f.npcDrops),
objectDrops = ids(f.objectDrops),
containers = ids(f.itemDrops),
vendors = ids(f.vendors),
questRewards = ids(f.questRewards),
startsQuest = id(f.startQuest),
relatedQuests = ids(f.relatedQuests),
teachesSpell = id(f.teachesSpell),
}
end
function QuestieDB.Object(objectID)
local f = read("Object", objectID)
if not f then
return nil
end
local list, instances = spawns(f.spawns)
return {
id = objectID,
name = str(f.name),
areaID = id(f.zoneID),
uiMapID = id(f.zoneID) and QuestieDB.UiMapID(f.zoneID) or nil,
spawns = list,
instances = instances,
questStarts = ids(f.questStarts),
questEnds = ids(f.questEnds),
}
end
function QuestieDB.Ids(kind)
local found = api()
if not found or not KINDS[kind] then
return {}
end
return ids(try(found[kind].GetAllIds))
end
function QuestieDB.IdsByName(kind, name)
local found = api()
if not found or not KINDS[kind] or type(name) ~= "string" then
return {}
end
return ids(try(found[kind].IdsByName, name))
end
function QuestieDB.NpcFlag(name)
local found = api()
local enum = found and type(found.Enum) == "table" and found.Enum.npcFlags
local value = type(enum) == "table" and enum[name]
if type(value) == "number" and value > 0 then
return value
end
return nil
end
function QuestieDB.NpcFlags(npcID)
local found = api()
if not found or type(npcID) ~= "number" then
return 0
end
local mask = try(found.Npc.Get, npcID, "npcFlags")
return type(mask) == "number" and mask or 0
end
function QuestieDB.Field(kind, entityID, field)
local found = api()
if not found or not KINDS[kind] or type(entityID) ~= "number" or type(field) ~= "string" then
return nil
end
return try(found[kind].Get, entityID, field)
end
function QuestieDB.HasFlag(mask, flag)
return type(mask) == "number" and type(flag) == "number" and flag > 0 and hasFlag(mask, flag)
end
function QuestieDB.English(kind, entityID, field)
local found = api()
if not found or not KINDS[kind] or type(entityID) ~= "number" or type(field) ~= "string" then
return nil
end
return str(try(found[kind].GetRaw, entityID, field))
end
local drops
local function loadDrops()
drops = {}
local module = support("QuestieClassicItemDrops") or support("DropDB")
if not module then
return
end
for _, key in ipairs({ "wowheadData", "cmangosData" }) do
local list = source(module[key])
if list then
for item, rates in pairs(list) do
if type(item) == "number" and type(rates) == "table" and not drops[item] then
drops[item] = rates
end
end
end
end
end
function QuestieDB.DropRates(itemID)
if not api() or type(itemID) ~= "number" then
return nil
end
if not drops then
loadDrops()
end
local rates = drops[itemID]
if not rates then
return nil
end
local out = {}
for npc, chance in pairs(rates) do
if type(npc) == "number" and type(chance) == "number" then
out[npc] = chance
end
end
return next(out) and out or nil
end
function QuestieDB.QuestDrops(questID)
local quest = QuestieDB.Quest(questID)
if not quest then
return nil
end
local out, index = {}, 0
for _, objective in ipairs(quest.objectives) do
if objective.kind == "item" then
index = index + 1
local item = QuestieDB.Item(objective.id)
local npcs
for _, npc in ipairs(item and item.npcDrops or {}) do
npcs = npcs or {}
npcs[npc] = true
end
if npcs then
out[#out + 1] = { itemID = objective.id, name = item.name, index = index, npcs = npcs }
end
end
end
return out
end
local links
local function loadLinks()
links = { unlocks = {}, leadsTo = {} }
local found = api()
if not found then
return
end
local entity = found.Quest
local fields = { "preQuestGroup", "preQuestSingle", "nextQuestInChain" }
local function add(index, key, questID)
local list = index[key]
if not list then
list = {}
index[key] = list
end
if list[#list] ~= questID then
list[#list + 1] = questID
end
end
for _, questID in ipairs(ids(try(entity.GetAllIds))) do
local values = try(entity.GetAll, questID, fields)
if type(values) == "table" then
for _, before in ipairs(prerequisites(values[1])) do
add(links.unlocks, before, questID)
end
for _, before in ipairs(prerequisites(values[2])) do
add(links.unlocks, before, questID)
end
local after = id(values[3])
if after then
add(links.leadsTo, after, questID)
end
end
end
end
local function linked(index, questID)
if not api() or type(questID) ~= "number" then
return {}
end
if not links then
loadLinks()
end
local out = {}
for i, value in ipairs(links[index][questID] or {}) do
out[i] = value
end
return out
end
function QuestieDB.QuestsUnlockedBy(questID)
return linked("unlocks", questID)
end
function QuestieDB.QuestsLeadingTo(questID)
return linked("leadsTo", questID)
end
local CLASSIC_RACES = 8
local NEW_RACE_BITS = { [95] = 33, [96] = 34 }
local function inMask(mask, bitID)
return floor(mask / 2 ^ (bitID - 1)) % 2 == 1
end
function QuestieDB.HasRace(mask, raceID)
if not mask then
return true
end
if raceID <= CLASSIC_RACES then
return inMask(mask, raceID)
end
local bitID = NEW_RACE_BITS[raceID]
return not bitID or inMask(mask, bitID)
end
function QuestieDB.HasClass(mask, classID)
return not mask or inMask(mask, classID)
end
-- Quests by the area they belong to (a dungeon's quests have the dungeon as their zone), built a
-- few quests at a time: IndexAreas(count) until it returns true, then QuestsInArea(areaID).
local areaIndex
local areaIDs, areaNext
function QuestieDB.IndexAreas(count)
local found = api()
if not found then
return false
end
if areaIndex and not areaIDs then
return true
end
if not areaIndex then
areaIndex = {}
areaIDs, areaNext = ids(try(found.Quest.GetAllIds)), 1
end
local last = min(#areaIDs, areaNext + count - 1)
for i = areaNext, last do
local questID = areaIDs[i]
local zone = try(found.Quest.Get, questID, "zoneOrSort")
if type(zone) == "number" and zone > 0 then
local list = areaIndex[zone]
if not list then
list = {}
areaIndex[zone] = list
end
list[#list + 1] = questID
end
end
areaNext = last + 1
if areaNext > #areaIDs then
areaIDs, areaNext = nil, nil
return true
end
return false
end
function QuestieDB.AreasIndexed()
return areaIndex ~= nil and areaIDs == nil
end
function QuestieDB.QuestsInArea(areaID)
return areaIndex and areaIndex[areaID] or {}
end
-- Every area (zone or dungeon) that has quests, once the area index is built.
function QuestieDB.Areas()
local out = {}
if areaIndex and not areaIDs then
for area in pairs(areaIndex) do
out[#out + 1] = area
end
end
return out
end
local ITEM_FIELDS = { "startedBy", "objectives", "sourceItemId", "requiredSourceItems" }
local KIND_ORDER = { starts = 1, objective = 2, given = 3, used = 4, related = 5 }
local itemIndex
local indexIDs, indexNext
local itemQuests = {}
local function tie(index, itemID, questID, kind)
if not id(itemID) then
return
end
local quests = index[itemID]
if not quests then
quests = {}
index[itemID] = quests
end
local had = quests[questID]
if not had or KIND_ORDER[kind] < KIND_ORDER[had] then
quests[questID] = kind
end
end
local function objectiveItems(groups, group, at, fn)
local rows = type(groups) == "table" and groups[group]
if type(rows) == "table" then
for _, row in ipairs(rows) do
if type(row) == "table" then
fn(row[at])
end
end
end
end
function QuestieDB.IndexItemQuests(count)
local found = api()
if not found then
return false
end
if itemIndex and not indexIDs then
return true
end
local entity = found.Quest
if not itemIndex then
itemIndex = {}
indexIDs, indexNext = ids(try(entity.GetAllIds)), 1
end
local index = itemIndex
local last = min(#indexIDs, indexNext + count - 1)
for i = indexNext, last do
local questID = indexIDs[i]
local values = try(entity.GetAll, questID, ITEM_FIELDS)
if type(values) == "table" then
for _, itemID in ipairs(group(values[1], 3)) do
tie(index, itemID, questID, "starts")
end
local function asked(itemID)
tie(index, itemID, questID, "objective")
end
objectiveItems(values[2], 3, 1, asked)
objectiveItems(values[2], 6, 3, asked)
tie(index, values[3], questID, "given")
for _, itemID in ipairs(ids(values[4])) do
tie(index, itemID, questID, "used")
end
end
end
indexNext = last + 1
if indexNext > #indexIDs then
indexIDs, indexNext = nil, nil
return true
end
return false
end
-- Quest givers by map: every quest's starting NPCs and objects at each of their spawns, built a
-- few quests at a time like the item index. StartersIn(uiMapID) lists them once it's done:
-- { quest = questID, kind = "npc" | "object", id = entityID, x, y (0-1) }.
local starterIndex
local starterIDs, starterNext
local starterSpots = {}
local ENTITY = { npc = "Npc", object = "Object" }
local function entitySpots(found, kind, entityID)
local key = kind .. entityID
local known = starterSpots[key]
if known == nil then
known = (spawns(try(found[ENTITY[kind]].Get, entityID, "spawns")))
starterSpots[key] = known
end
return known
end
function QuestieDB.IndexStarters(count)
local found = api()
if not found then
return false
end
if starterIndex and not starterIDs then
return true
end
if not starterIndex then
starterIndex = {}
starterIDs, starterNext = ids(try(found.Quest.GetAllIds)), 1
end
local last = min(#starterIDs, starterNext + count - 1)
for i = starterNext, last do
local questID = starterIDs[i]
local started = try(found.Quest.Get, questID, "startedBy")
for at, kind in ipairs({ "npc", "object" }) do
for _, entityID in ipairs(group(started, at)) do
for _, spot in ipairs(entitySpots(found, kind, entityID)) do
local list = starterIndex[spot.uiMapID]
if not list then
list = {}
starterIndex[spot.uiMapID] = list
end
list[#list + 1] = { quest = questID, kind = kind, id = entityID, x = spot.x, y = spot.y }
end
end
end
end
starterNext = last + 1
if starterNext > #starterIDs then
starterIDs, starterNext = nil, nil
starterSpots = {}
return true
end
return false
end
-- Quests by the faction they give reputation to, built a few quests at a time like the others.
-- ReputationQuests(factionID) lists them once it's done: { quest = questID, amount = base rep }.
local repIndex
local repIDs, repNext
function QuestieDB.IndexReputation(count)
local found = api()
if not found then
return false
end
if repIndex and not repIDs then
return true, 1
end
if not repIndex then
repIndex = {}
repIDs, repNext = ids(try(found.Quest.GetAllIds)), 1
end
local last = min(#repIDs, repNext + count - 1)
for i = repNext, last do
local questID = repIDs[i]
local rewards = try(found.Quest.Get, questID, "reputationReward")
if type(rewards) == "table" then
for _, pair in ipairs(rewards) do
local factionID, amount = type(pair) == "table" and pair[1], type(pair) == "table" and pair[2]
if id(factionID) and type(amount) == "number" and amount > 0 then
local list = repIndex[factionID]
if not list then
list = {}
repIndex[factionID] = list
end
list[#list + 1] = { quest = questID, amount = amount }
end
end
end
end
repNext = last + 1
if repNext > #repIDs then
repIDs, repNext = nil, nil
return true, 1
end
return false, (repNext - 1) / #repIDs
end
function QuestieDB.ReputationQuests(factionID)
if not (repIndex and not repIDs) then
return nil
end
return repIndex[factionID] or {}
end
function QuestieDB.ReputationFactions()
local out = {}
if repIndex and not repIDs then
for factionID in pairs(repIndex) do
out[#out + 1] = factionID
end
end
return out
end
-- Whether you can pick a quest up now. Returns the kind ("available", "repeatable", or "low" for
-- one gray to you), or false and why not: "unknown", "log", "done", "race", "class", "excluded",
-- "prerequisite", "maxLevel", "level" (with the level it needs) or "skill".
local JUNK = { "deprecated", "unused", "zzold", "[test]", "test quest", "<nyi>", "<txt>", "reuse" }
local function junk(name)
if type(name) ~= "string" or name == "" then
return true
end
name = name:lower()
for _, word in ipairs(JUNK) do
if name:find(word, 1, true) then
return true
end
end
return false
end
local function questDone(questID)
local log = C_QuestLog
local check = log and log.IsQuestFlaggedCompleted
return check and check(questID) and true or false
end
local function inQuestLog(questID)
local log = C_QuestLog
local index = log and log.GetLogIndexForQuestID and log.GetLogIndexForQuestID(questID)
return index ~= nil and index ~= 0
end
QuestieDB.QuestDone = questDone
QuestieDB.Junk = junk
-- Your reputation with a faction (the game's raw value), or nil when you haven't met it.
local function standing(factionID)
local rep = C_Reputation
if rep and rep.GetFactionDataByID then
local data = rep.GetFactionDataByID(factionID)
if type(data) == "table" and type(data.currentStanding) == "number" then
return data.currentStanding
end
end
if GetFactionInfoByID then
local bar = select(6, GetFactionInfoByID(factionID))
if type(bar) == "number" then
return bar
end
end
return nil
end
-- Questie's own check, when Questie runs: it knows the quests that aren't in the game, the holiday
-- quests outside their holiday, dailies that aren't up today, required spells and more. True or
-- false, or nil without Questie (or before it's set up).
local questieDB
local function questieDoable(questID)
if questieDB == nil then
local loader = QuestieLoader
local ok, found = false, nil
if type(loader) == "table" and type(loader.ImportModule) == "function" then
ok, found = pcall(loader.ImportModule, loader, "QuestieDB")
end
questieDB = ok and type(found) == "table" and found or false
end
local fn = questieDB and questieDB.IsDoable
if type(fn) ~= "function" then
return nil
end
local ok, result = pcall(fn, questID)
if ok and type(result) == "boolean" then
return result
end
return nil
end
QuestieDB.QuestieDoable = questieDoable
-- Whether Questie hides a quest for everyone: not in the game, or a holiday quest outside its
-- holiday. Nil without Questie.
local corrections
function QuestieDB.Hidden(questID)
if corrections == nil then
local loader = QuestieLoader
local ok, found = false, nil
if type(loader) == "table" and type(loader.ImportModule) == "function" then
ok, found = pcall(loader.ImportModule, loader, "QuestieCorrections")
end
corrections = ok and type(found) == "table" and found or false
end
local hidden = corrections and corrections.hiddenQuests
if type(hidden) ~= "table" then
return QuestieDB.SuiteHidden(questID)
end
return hidden[questID] and true or false
end
-- The same without Questie running: Questie's lists, copied into the suite (Generated/QuestHidden.lua).
-- Holiday quests are on the list too, and let through while their holiday runs.
local function now()
local dt = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
if type(dt) == "table" and type(dt.month) == "number" then
return dt.year, dt.month, dt.monthDay, dt.hour or 0, dt.minute or 0
end
local t = date("*t")
if type(t) ~= "table" then
return 2000, 1, 1, 0, 0
end
return t.year, t.month, t.day, t.hour, t.min
end
local function within(sm, sd, sh, smin, em, ed, eh, emin, month, day, hour, minute)
local current = month * 1000000 + day * 10000 + hour * 100 + minute
local start = sm * 1000000 + sd * 10000 + (sh or 0) * 100 + (smin or 0)
local finish = em * 1000000 + ed * 10000 + (eh or 23) * 100 + (emin or 59)
if start <= finish then
return current >= start and current <= finish
end
return current >= start or current <= finish
end
-- Darkmoon Faire on classic servers (Forever too): the first Monday after the first full weekend,
-- 04:00 to the next Monday 04:00.
local FAIRE_START = { 9, 8, 7, 6, 5, 4, 10 }
local function faireOn(year, month, day, hour, minute)
-- Weekday of the 1st, 1 = Sunday (Sakamoto's method).
local y = month < 3 and year - 1 or year
local shift = ({ 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 })[month]
local weekday = (y + floor(y / 4) - floor(y / 100) + floor(y / 400) + shift + 1) % 7 + 1
local start = FAIRE_START[weekday]
local finish = start + 7
local clock = hour * 100 + minute
if day == start and clock < 400 or day == finish and clock >= 400 then
return false
end
return day >= start and day <= finish
end
local function holidayOn(name, entry)
local data = ns.QuestHidden
local year, month, day, hour, minute = now()
if name == "Darkmoon Faire" then
return faireOn(year, month, day, hour, minute)
end
local row = data.events[name]
if name == "Lunar Festival" then
row = data.lunar[format("%02d", year % 100)]
end
if not row then
return false
end
if not within(row[1], row[2], row[3], row[4], row[5], row[6], row[7], row[8], month, day, hour, minute) then
return false
end
if type(entry) == "table" then
return within(entry[2], entry[3], 0, 0, entry[4], entry[5], 23, 59, month, day, hour, minute)
end
return true
end
QuestieDB.HolidayOn = holidayOn
-- True when the quest isn't in the game, is kept off the map, or is a holiday quest outside its
-- holiday; "map" for the quests that are only kept off the map. Nil without the copied lists.
function QuestieDB.SuiteHidden(questID)
local data = ns.QuestHidden
if type(data) ~= "table" then
return nil
end
local holiday = data.quests[questID]
if holiday then
local name = type(holiday) == "table" and holiday[1] or holiday
return not holidayOn(name, holiday)
end
if data.hidden[questID] then
return true
end
if data.onMap[questID] then
return "map"
end
return false
end
-- Whether the game has a quest: QuestieDB also lists quests that aren't in WoW Forever (yet). The
-- server answers a quest load with success or not; the answers are kept per game build in the
-- account's saved settings, so each quest is asked about once a patch. True, false, or nil while
-- the answer is on its way.
local checked, asked, waiting = nil, {}, {}
local function answers()
if checked then
return checked
end
local db = ns.db
if type(db) ~= "table" then
return nil
end
local build = select(2, GetBuildInfo())
local saved = db.questExists
if type(saved) ~= "table" or saved.build ~= build then
saved = { build = build, ids = {} }
db.questExists = saved
end
checked = saved.ids
return checked
end
local notify
local function answered(questID, success)
local ids = answers()
if not ids or type(questID) ~= "number" or not asked[questID] then
return
end
asked[questID] = nil
ids[questID] = success and true or false
if notify then
notify()
end
end
QuestieDB.Answered = answered
-- noAsk: only what's known already, without asking the server.
function QuestieDB.Exists(questID, noAsk)
local ids = answers()
if not ids or type(questID) ~= "number" then
return true
end
local known = ids[questID]
if known ~= nil or noAsk then
return known
end
local log = C_QuestLog
if not (log and log.RequestLoadQuestByID) then
return true
end
local title = log.GetTitleForQuestID and log.GetTitleForQuestID(questID)
if type(title) == "string" and title ~= "" then
ids[questID] = true
return true
end
if not asked[questID] then
asked[questID] = true
log.RequestLoadQuestByID(questID)
end
return nil
end
-- fn runs (once for a burst of answers) when quests have been checked.
function QuestieDB.OnQuestsChecked(fn)
waiting[#waiting + 1] = fn
end
local soon = false
notify = function()
if soon then
return
end
soon = true
C_Timer.After(0.5, function()
soon = false
for _, fn in ipairs(waiting) do
pcall(fn)
end
end)
end
ns.On("QUEST_DATA_LOAD_RESULT", function(_, questID, success)
answered(questID, success)
end)
function QuestieDB.Availability(questID, quest)
quest = quest or QuestieDB.Quest(questID)
if not quest or junk(quest.name) then
return false, "unknown"
end
if inQuestLog(questID) then
return false, "log"
end
if questDone(questID) then
return false, "done"
end
local race = select(3, UnitRace("player"))
local class = select(3, UnitClass("player"))
if not QuestieDB.HasRace(quest.races, race) then
return false, "race"
end
if not QuestieDB.HasClass(quest.classes, class) then
return false, "class"
end
for _, other in ipairs(quest.exclusiveTo or {}) do
if questDone(other) or inQuestLog(other) then
return false, "excluded"
end
end
local level = UnitLevel("player") or 1
if quest.maxLevel and quest.maxLevel > 0 and level > quest.maxLevel then
return false, "maxLevel"
end
for _, before in ipairs(quest.prerequisites.all) do
if not questDone(before) then
return false, "prerequisite", before
end
end
local any = quest.prerequisites.any
if #any > 0 then
local found = false
for _, before in ipairs(any) do
if questDone(before) then
found = true
break
end
end
if not found then
return false, "prerequisite", any[1]
end
end
local need = quest.requiredLevel or 1
if need > level then
return false, "level", need
end
if quest.requiredSkill then
local ok, rank = pcall(ns.Professions.Rank, quest.requiredSkill.id)
if not (ok and type(rank) == "number" and rank >= quest.requiredSkill.value) then
return false, "skill"
end
end
-- A breadcrumb to a quest you've done or taken, or a quest whose follow-up you've done or taken:
-- you went another way.
local target = quest.breadcrumbFor
if target and (questDone(target) or inQuestLog(target)) then
return false, "excluded"
end
-- Further along the chain: if any later quest is done or taken, you're past this one (the game
-- doesn't always flag the earlier steps of a chain as done).
local step, seen = quest.next, 0
while step and seen < 30 do
if questDone(step) or inQuestLog(step) then
return false, "excluded"
end
seen = seen + 1
local later = QuestieDB.Quest(step)
step = later and later.next
end
if quest.parent and not inQuestLog(quest.parent) then
return false, "parent"
end
if quest.minRep then
local have = standing(quest.minRep.id)
if not have or have < quest.minRep.value then
return false, "reputation"
end
end
if quest.maxRep then
local have = standing(quest.maxRep.id)
if not have or have >= quest.maxRep.value then
return false, "reputation"
end
end
local doable = questieDoable(questID)
if doable == false or doable == nil and QuestieDB.SuiteHidden(questID) then
return false, "hidden"
end
if QuestieDB.Exists(questID) == false then
return false, "missing"
end
local range = UnitQuestTrivialLevelRange and UnitQuestTrivialLevelRange("player")
or GetQuestGreenRange and GetQuestGreenRange("player")
range = type(range) == "number" and range or 8
if quest.level and quest.level > 0 and quest.level < level - range then
return "low"
end
return quest.repeatable and "repeatable" or "available"
end
function QuestieDB.StartersIn(uiMapID)
if not (starterIndex and not starterIDs) then
return nil
end
return starterIndex[uiMapID] or {}
end
function QuestieDB.ItemQuests(itemID)
local found = api()
if not (found and itemIndex and not indexIDs) or type(itemID) ~= "number" then
return nil
end
local list = itemQuests[itemID]
if not list then
local kinds = {}
for questID, kind in pairs(itemIndex[itemID] or {}) do
kinds[questID] = kind
end
local values = try(found.Item.GetAll, itemID, { "startQuest", "relatedQuests" })
if type(values) == "table" then
local starts = id(values[1])
if starts then
kinds[starts] = "starts"
end
for _, questID in ipairs(ids(values[2])) do
kinds[questID] = kinds[questID] or "related"
end
end
list = {}
for questID, kind in pairs(kinds) do
list[#list + 1] = { id = questID, kind = kind }
end
sort(list, function(a, b) return a.id < b.id end)
itemQuests[itemID] = list
end
local out = {}
for i, entry in ipairs(list) do
out[i] = { id = entry.id, kind = entry.kind }
end
return out
end
function QuestieDB.Notices()
return {
{
text = L.QUESTIEDB_NEEDED,
description = L.QUESTIEDB_NEEDED_DESC,
shown = function()
local now = QuestieDB.Status()
return now == "missing" or now == "off"
end,
},
{
text = L.QUESTIEDB_PROBLEM,
description = L.QUESTIEDB_PROBLEM_DESC,
shown = QuestieDB.Problem,
},
}
end
function QuestieDB.Require(module)
module.notice = QuestieDB.Notices()
local now = QuestieDB.Status()
if now == "missing" or now == "off" then
module.locked = true
module.lockedText = L.QUESTIEDB_LOCKED
end
function module:Problem()
return self.locked or QuestieDB.Problem()
end
end
function QuestieDB.Reset()
lib, status, zones, drops, links = nil, nil, nil, nil, nil
itemIndex, indexIDs, indexNext, itemQuests = nil, nil, nil, {}
starterIndex, starterIDs, starterNext, starterSpots = nil, nil, nil, {}
repIndex, repIDs, repNext = nil, nil, nil
areaIndex, areaIDs, areaNext, dungeons = nil, nil, nil, nil
waiting, listening = {}, false
end
