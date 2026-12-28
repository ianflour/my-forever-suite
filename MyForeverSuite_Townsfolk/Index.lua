local _, ns = ...
local ipairs, pairs, find, min, type, concat = ipairs, pairs, string.find, math.min, type, table.concat
local InCombatLockdown, debugprofilestop = InCombatLockdown, debugprofilestop
local QuestieDB = ns.QuestieDB
local Data = ns.Data
local module = ns.modules.Townsfolk
local internal = module.internal
local PER_STEP = 20
local BUDGET = 4
-- byMap[uiMapID] = { entry, x, y, entry, x, y, ... }: three slots a spot, not a table each (thousands of spots).
-- An entry is a list (smaller than named fields): { kinds, name, title, friendly ("A", "H", "AH"), class token,
-- profession skill line, true for an object }.
internal.byMap = {}
internal.ready = false
local timer = ns.Frames.Timer(module)
local npcIDs, objectIDs, position
local flags
local SERVICES = { "innkeeper", "banker", "auctioneer", "stable", "battlemaster", "repair" }
-- NPCs with the same kinds share one kinds table.
local kindsOf = {}
local found, foundCount = {}, 0
local function hasWord(text, words)
for _, word in ipairs(words) do
if find(text, word, 1, true) then
return true
end
end
return false
end
local function readFlags()
return {
innkeeper = QuestieDB.NpcFlag("INNKEEPER"),
banker = QuestieDB.NpcFlag("BANKER"),
auctioneer = QuestieDB.NpcFlag("AUCTIONEER"),
stable = QuestieDB.NpcFlag("STABLEMASTER"),
battlemaster = QuestieDB.NpcFlag("BATTLEMASTER"),
trainer = QuestieDB.NpcFlag("TRAINER"),
vendor = QuestieDB.NpcFlag("VENDOR"),
repair = QuestieDB.NpcFlag("REPAIR"),
}
end
local function has(mask, name)
return QuestieDB.HasFlag(mask, flags[name])
end
local function add(key)
foundCount = foundCount + 1
found[foundCount] = key
end
local function classify(npcID, mask)
local class, line
foundCount = 0
for _, key in ipairs(SERVICES) do
if has(mask, key) then
add(key)
end
end
local trains, sells = has(mask, "trainer"), has(mask, "vendor")
if trains or sells then
local title = QuestieDB.English("Npc", npcID, "subName")
if title then
for token, words in pairs(Data.townsfolkClassTrainers) do
if hasWord(title, words) then
add("class")
class = token
end
end
if trains and not class then
for skill, words in pairs(Data.townsfolkProfessionTrainers) do
if hasWord(title, words) then
add("profession")
line = skill
end
end
end
if sells then
for key, words in pairs(Data.townsfolkVendors) do
if hasWord(title, words) then
add(key)
end
end
end
end
end
if foundCount == 0 then
return nil
end
for i = #found, foundCount + 1, -1 do
found[i] = nil
end
local signature = concat(found, " ")
local kinds = kindsOf[signature]
if not kinds then
kinds = {}
for _, key in ipairs(found) do
kinds[key] = true
end
kindsOf[signature] = kinds
end
return kinds, class, line
end
-- Spawns as QuestieDB stores them ({ [areaID] = { { x, y }, ... } }, 0-100, -1/-1 inside an instance), read
-- straight into byMap: QuestieDB.Npc would build a whole NPC (quests, levels, a table per spawn) to throw away.
-- makeEntry runs once, at the first spot on a known map.
local function addSpots(spawns, makeEntry, ...)
if type(spawns) ~= "table" then
return
end
local entry
local byMap = internal.byMap
for area, points in pairs(spawns) do
local map = type(area) == "number" and type(points) == "table" and QuestieDB.UiMapID(area)
if map then
for _, point in ipairs(points) do
local x, y
if type(point) == "table" then
x, y = point[1], point[2]
end
if type(x) == "number" and type(y) == "number" and not (x == -1 and y == -1) then
entry = entry or makeEntry(...)
local list = byMap[map]
if not list then
list = {}
byMap[map] = list
end
local n = #list
list[n + 1], list[n + 2], list[n + 3] = entry, x / 100, y / 100
end
end
end
end
end
local function text(value)
return type(value) == "string" and value or nil
end
local function npcEntry(npcID, kinds, class, line)
local friendly = QuestieDB.Field("Npc", npcID, "friendlyToFaction")
return { kinds, text(QuestieDB.Field("Npc", npcID, "name")), text(QuestieDB.Field("Npc", npcID, "subName")),
(friendly == "A" or friendly == "H" or friendly == "AH") and friendly or nil, class, line }
end
local function indexNpc(npcID)
local mask = QuestieDB.NpcFlags(npcID)
if mask == 0 then
return
end
local kinds, class, line = classify(npcID, mask)
if kinds then
addSpots(QuestieDB.Field("Npc", npcID, "spawns"), npcEntry, npcID, kinds, class, line)
end
end
local MAILBOX = { mailbox = true }
local function mailboxEntry(objectID)
return { MAILBOX, text(QuestieDB.Field("Object", objectID, "name")), nil, nil, nil, nil, true }
end
local function indexObject(objectID)
if QuestieDB.English("Object", objectID, "name") == "Mailbox" then
addSpots(QuestieDB.Field("Object", objectID, "spawns"), mailboxEntry, objectID)
end
end
local function step()
if not module.enabled then
return
end
if InCombatLockdown() then
timer:Start(1, step)
return
end
local started = debugprofilestop()
repeat
local ids, read = npcIDs, indexNpc
if position > #npcIDs then
ids, read = objectIDs, indexObject
end
local first = position > #npcIDs and position - #npcIDs or position
local last = min(first + PER_STEP - 1, #ids)
for i = first, last do
read(ids[i])
end
position = position + (last - first + 1)
until position > #npcIDs + #objectIDs or debugprofilestop() - started >= BUDGET
if position > #npcIDs + #objectIDs then
npcIDs, objectIDs, kindsOf = nil, nil, {}
internal.ready = true
internal.Changed()
else
timer:Start(0, step)
end
end
function internal.Build()
if internal.ready or npcIDs then
return
end
flags = readFlags()
npcIDs, objectIDs, position = QuestieDB.Ids("Npc"), QuestieDB.Ids("Object"), 1
timer:Start(0, step)
end
function internal.Reset()
timer:Cancel()
npcIDs, objectIDs, position = nil, nil, nil
internal.byMap, internal.ready = {}, false
end
