local _, ns = ...
local pairs, ipairs, type, tonumber, next = pairs, ipairs, type, tonumber, next
local GetTime, IsInInstance, C_Timer, C_Spell, C_Item = GetTime, IsInInstance, C_Timer, C_Spell, C_Item
local UnitExists, UnitName = UnitExists, UnitName
local GetNumLootItems, GetLootSlotInfo, GetLootSlotLink = GetNumLootItems, GetLootSlotInfo, GetLootSlotLink
local GetLootSourceInfo = GetLootSourceInfo
local IsText, IsNumber = ns.IsText, ns.IsNumber
local Professions = ns.Professions
local Gathering = {}
ns.Gathering = Gathering
local Spell = ns.Data.Spell
local SPELLS = {
{ Spell("MINING"), "ore", Professions.MINING },
{ Spell("HERB_GATHERING"), "herb", Professions.HERBALISM },
{ Spell("OPENING"), "treasure" },
{ Spell("PICK_LOCK"), "treasure", Professions.LOCKPICKING },
{ Spell("FISHING"), "fish", Professions.FISHING },
}
local byID = {}
local byName
local function spellName(id)
local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
return IsText(name, true) and name or nil
end
local function gatheringSpell(spellID)
if not IsNumber(spellID) then
return nil
end
local found = byID[spellID]
if found == nil then
if not byName then
byName = {}
for _, entry in pairs(SPELLS) do
local name = spellName(entry[1])
if name then
byName[name] = entry
end
end
end
local name = spellName(spellID)
found = name and byName[name] or false
byID[spellID] = found
end
return found or nil
end
local WAIT = 1.5
local HOVER_WAIT = 5
local FISH_WAIT = 25
local CAST_YARDS = 15
local BOBBERS = ns.GameData.New("fishingBobbers", ns.Data.fishingBobbers)
local bobberName
local lastCatch = 0
local hovered, hoveredAt
local function onObjectTooltip(_, data)
local lines = data and data.lines
local first = type(lines) == "table" and lines[1]
local text = type(first) == "table" and first.leftText
if IsText(text, true) then
hovered, hoveredAt = text, GetTime()
local skill, rank = ns.GameData.TooltipRequires(data)
if skill and Professions.IsLockpicking(skill) and not (IsInInstance and IsInInstance()) then
Professions.LearnChest(ns.Text.Plain(text), rank)
end
end
end
local function isNode(name)
return Professions.Node(name) ~= nil or Professions.Chest(name) or Professions.Pool(name)
end
local function targetName(target)
if IsText(target, true) then
return target, "target"
end
if UnitExists and UnitName and UnitExists("softinteract") then
local name = UnitName("softinteract")
if IsText(name, true) and isNode(name) then
return name, "softinteract"
end
end
local name = hovered
if name and GetTime() - hoveredAt <= HOVER_WAIT and isNode(name) then
hovered = nil
return name, "tooltip"
end
return nil, "none"
end
local trace
function Gathering.SetTrace(fn)
trace = fn
end
local listeners = {}
local pending
local queued
local QUEUE_WAIT = 10
local function drop(gather)
if pending == gather then
pending = nil
end
if queued == gather then
queued = nil
end
end
local function tell(gather)
if gather.told then
return
end
gather.told = true
if pending == gather then
pending = nil
end
if queued == gather then
queued = nil
end
gather.castGUID = nil
local item
for _, each in ipairs(gather.items) do
if each.id and not Professions.IsStone(each.id) then
item = each
break
end
end
if gather.name and item and (gather.kind == "herb" or gather.kind == "ore") then
Professions.LearnNodeItem(gather.name, item.id, gather.line)
end
for fn in pairs(listeners) do
fn(gather)
end
end
local function playerSpot()
return ns.WorldMap.PlayerZonePosition()
end
local function ahead(mapID, x, y, yards)
if not (mapID and x and y) then
return x, y
end
local facing = GetPlayerFacing and GetPlayerFacing()
local width, height = ns.WorldMap.Size(mapID)
if not (IsNumber(facing) and width) then
return x, y
end
local function clamp(v)
return v < 0 and 0 or v > 1 and 1 or v
end
return clamp(x - math.sin(facing) * yards / width), clamp(y - math.cos(facing) * yards / height)
end
local function onSent(_, unit, target, castGUID, spellID)
if unit ~= "player" then
return
end
local spell = gatheringSpell(spellID)
if trace then
trace("cast", IsNumber(spellID) and ((spellName(spellID) or "?") .. " " .. spellID) or "?",
IsText(target) and target or "-", spell and spell[2] or "-")
end
if not spell then
return
end
local inInstance = IsInInstance and IsInInstance()
if inInstance == true then
return
end
local name, from = targetName(target)
local mapID, x, y = playerSpot()
local aimed
if spell[2] == "fish" then
if name and not Professions.Pool(name) then
name, from = nil, "none"
end
if not name and hovered and GetTime() - hoveredAt <= HOVER_WAIT and hoveredAt > lastCatch
and hovered ~= bobberName and not isNode(hovered) then
aimed = hovered
end
x, y = ahead(mapID, x, y, CAST_YARDS)
end
local now = GetTime()
if pending and not pending.succeeded and now - pending.sent <= QUEUE_WAIT then
queued = pending
elseif pending and pending.succeeded and not pending.looted and now - pending.succeeded <= WAIT then
queued = pending
else
queued = nil
end
pending = {
name = name,
from = from,
kind = spell[2],
line = spell[3],
spellID = spellID,
castGUID = IsText(castGUID) and castGUID or nil,
sent = GetTime(),
aimed = aimed,
mapID = mapID,
x = x,
y = y,
items = {},
}
end
local function isCast(gather, castGUID, spellID)
if not (gather and not gather.succeeded) then
return false
end
if gather.castGUID and IsText(castGUID) then
return castGUID == gather.castGUID
end
return IsNumber(spellID) and spellID == gather.spellID
end
local function castOf(castGUID, spellID)
if isCast(pending, castGUID, spellID) then
return pending
elseif isCast(queued, castGUID, spellID) then
return queued
end
end
local function onSucceeded(_, unit, castGUID, spellID)
if unit ~= "player" then
return
end
local gather = castOf(castGUID, spellID)
if trace and (pending or queued) then
trace("success", IsNumber(spellID) and spellID or "?", gather and "yes" or "no")
end
if not gather then
return
end
if gather == queued then
pending, queued = gather, nil
end
gather.succeeded = GetTime()
if gather.looted then
tell(gather)
return
end
local fishing = gather.kind == "fish"
C_Timer.After(fishing and FISH_WAIT or WAIT, function()
if pending == gather or queued == gather then
if queued == gather then
queued = nil
end
if fishing then
if pending == gather then
pending = nil
end
elseif not gather.told then
tell(gather)
end
end
end)
end
local failed, failedAt
local function onFailed(_, unit, castGUID, spellID)
local gather = unit == "player" and castOf(castGUID, spellID)
if not gather then
return
end
failed, failedAt = gather, GetTime()
if gather == pending then
pending, queued = queued, nil
else
queued = nil
end
if trace then
trace("failed", IsNumber(spellID) and spellID or "?")
end
end
local ERROR_WAIT = 1
local LINES = { Professions.MINING, Professions.HERBALISM }
function Gathering.Requirement(message)
for _, line in ipairs(LINES) do
local skill = Professions.LineName(line)
local at = skill and message:find(skill, 1, true)
if at then
local need = tonumber(message:match("(%d+)", at + #skill))
if need then
return line, need
end
end
end
end
local function refused(line)
local now = GetTime()
local gather
if pending and not pending.succeeded and now - pending.sent <= ERROR_WAIT then
gather = pending
elseif failed and now - failedAt <= ERROR_WAIT then
gather = failed
end
if gather then
return gather.line == line and gather or nil
end
local name, from = targetName(nil)
if not name or Professions.KindLine(Professions.Kind(name)) ~= line then
return nil
end
local mapID, x, y = playerSpot()
return { name = name, from = from, kind = Professions.LineKind(line), line = line, mapID = mapID,
x = x, y = y, items = {} }
end
local function onError(_, _, message)
if not IsText(message, true) then
return
end
local line, need = Gathering.Requirement(ns.Text.Plain(message))
if not line then
return
end
local inInstance = IsInInstance and IsInInstance()
local gather = inInstance ~= true and refused(line)
if trace then
trace("refused", message, gather and gather.name or "-")
end
if not (gather and gather.name) then
return
end
if pending == gather then
pending = nil
end
failed = nil
Professions.LearnRequirement(gather.name, Professions.LineName(line), need)
gather.castGUID, gather.requires = nil, need
for fn in pairs(listeners) do
fn(gather)
end
end
local function lootSource()
local guid = GetLootSourceInfo and GetLootSourceInfo(1)
if not IsText(guid) then
return nil, nil
end
if not guid:find("^GameObject") then
return false, nil
end
return true, tonumber(guid:match("^GameObject%-[^%-]*%-[^%-]*%-[^%-]*%-[^%-]*%-(%d+)%-"))
end
local function slotItem(slot)
local icon, _, count = GetLootSlotInfo(slot)
local link = GetLootSlotLink and GetLootSlotLink(slot)
local id = IsText(link) and C_Item.GetItemInfoInstant(link) or nil
return {
id = IsNumber(id) and id or nil,
count = IsNumber(count) and count or nil,
icon = ns.IsReadable(icon) and icon or nil,
}
end
local function onLoot(event)
local gather = pending
if queued and queued.succeeded and not queued.looted and not (pending and pending.succeeded) then
gather = queued
end
if trace then
local guid = GetLootSourceInfo and GetLootSourceInfo(1)
trace("loot", IsText(guid) and guid or "?", GetNumLootItems(),
(event or "") .. ", " .. (gather and (gather.succeeded and "after success" or "before success")
or "no gather"))
end
local wait = gather and gather.kind == "fish" and FISH_WAIT or WAIT
if not gather or gather.looted or (gather.succeeded and GetTime() - gather.succeeded > wait) then
return
end
local fromObject, objectID = lootSource()
if fromObject == false then
return
end
if gather.kind == "fish" then
local now = GetTime()
lastCatch = now
if not objectID or BOBBERS:Get(objectID) then
local name = gather.name
if not name and hovered and hoveredAt >= gather.sent - HOVER_WAIT
and Professions.Pool(hovered) then
name = hovered
elseif not name and hovered and now - hoveredAt <= HOVER_WAIT then
bobberName = hovered
end
if trace then
trace("catch", name or "-", hovered or "-")
end
if not name then
drop(gather)
return
end
gather.name = name
else
local name = gather.name or Professions.PoolByObject(objectID) or gather.aimed
if not name then
drop(gather)
return
end
Professions.LearnPool(name, objectID)
gather.name = name
end
end
gather.looted = true
gather.objectID = objectID
for slot = 1, GetNumLootItems() do
local item = slotItem(slot)
if item.id or item.icon then
gather.items[#gather.items + 1] = item
end
end
if gather.succeeded then
tell(gather)
end
end
local listening = false
local tooltipHooked = false
local function listen(on)
if on == listening then
return
end
listening = on
local change = on and ns.OnUnit or ns.OffUnit
change("UNIT_SPELLCAST_SENT", { "player" }, onSent)
change("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onSucceeded)
change("UNIT_SPELLCAST_FAILED", { "player" }, onFailed)
change("UNIT_SPELLCAST_INTERRUPTED", { "player" }, onFailed)
if ns.HasEvent("UNIT_SPELLCAST_FAILED_QUIET") then
change("UNIT_SPELLCAST_FAILED_QUIET", { "player" }, onFailed)
end
if on then
ns.On("UI_ERROR_MESSAGE", onError)
ns.On("LOOT_OPENED", onLoot)
if ns.HasEvent("LOOT_READY") then
ns.On("LOOT_READY", onLoot)
end
else
ns.Off("UI_ERROR_MESSAGE", onError)
ns.Off("LOOT_OPENED", onLoot)
ns.Off("LOOT_READY", onLoot)
pending, queued, hovered, failed = nil, nil, nil, nil
end
if on and not tooltipHooked and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Object then
tooltipHooked = true
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, function(tooltip, data)
if listening then
onObjectTooltip(tooltip, data)
end
end)
end
end
local floor, sqrt = math.floor, math.sqrt
Gathering.RADIUS = 15
local WEIGHT = 10
local VISIT = 120
function Gathering.Round(v)
return floor(v * 10000 + 0.5) / 10000
end
function Gathering.Distance(x1, y1, x2, y2, width, height)
local dx, dy = (x1 - x2) * width, (y1 - y2) * height
return sqrt(dx * dx + dy * dy)
end
function Gathering.Nearest(list, x, y, width, height, radius, match)
local best, bestYards
for i = 1, #list do
local node = list[i]
local yards = Gathering.Distance(x, y, node.x, node.y, width, height)
if yards <= radius and (not bestYards or yards < bestYards) and (not match or match(node)) then
best, bestYards = node, yards
end
end
return best, bestYards
end
local function average(node, x, y)
local weight = node.count + (node.sightings or 0)
if weight > WEIGHT then
weight = WEIGHT
end
node.x = Gathering.Round((node.x * weight + x) / (weight + 1))
node.y = Gathering.Round((node.y * weight + y) / (weight + 1))
end
local function sameSpawn(name)
return function(known)
return Professions.SharesSpawn(known.name, name)
end
end
local function noteName(node, name, kind, gathered)
if node.name == name and not node.names then
return
end
local names = node.names
if not names then
names = { [node.name] = node.count }
node.names = names
end
names[name] = (names[name] or 0) + (gathered and 1 or 0)
if names[name] > (names[node.name] or 0) then
node.name, node.kind = name, kind
end
end
function Gathering.Add(list, name, kind, x, y, width, height, now)
local node = Gathering.Nearest(list, x, y, width, height, Gathering.RADIUS, sameSpawn(name))
if node and node.time and now - node.time < VISIT then
node.time = now
return node, false
elseif node then
average(node, x, y)
noteName(node, name, kind, true)
node.count = node.count + 1
if not node.names then
node.kind = kind
end
node.time = now
return node, false
end
node = { name = name, kind = kind, x = Gathering.Round(x), y = Gathering.Round(y), count = 1, time = now }
list[#list + 1] = node
return node, true
end
function Gathering.See(list, name, kind, x, y, width, height, now)
local node = Gathering.Nearest(list, x, y, width, height, Gathering.RADIUS, sameSpawn(name))
if node then
noteName(node, name, kind, false)
if not (node.seen and now - node.seen < VISIT) then
average(node, x, y)
node.sightings = (node.sightings or 0) + 1
end
node.seen = now
return node, false
end
node = { name = name, kind = kind, x = Gathering.Round(x), y = Gathering.Round(y), count = 0,
sightings = 1, seen = now }
list[#list + 1] = node
return node, true
end
local KIND_LETTERS = { herb = "h", ore = "o", treasure = "t", fish = "f" }
local LETTER_KINDS = {}
for kind, letter in pairs(KIND_LETTERS) do
LETTER_KINDS[letter] = kind
end
local HEADER = "GM1"
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local concat = table.concat
local function base36(n)
n = floor(n)
if n <= 0 then
return "0"
end
local out = ""
while n > 0 do
local digit = n % 36
out = DIGITS:sub(digit + 1, digit + 1) .. out
n = (n - digit) / 36
end
return out
end
function Gathering.Encode(maps, keep)
local names, index = {}, {}
local parts, count = {}, 0
local ids = {}
for mapID in pairs(maps) do
ids[#ids + 1] = mapID
end
table.sort(ids)
for _, mapID in ipairs(ids) do
local nodes = {}
for _, node in ipairs(maps[mapID]) do
local letter = KIND_LETTERS[node.kind]
if letter and type(node.name) == "string" and not node.name:find("[/~]")
and (not keep or keep(node)) then
local key = letter .. node.name
local i = index[key]
if not i then
names[#names + 1] = key
i = #names - 1
index[key] = i
end
local x = node.x < 0 and 0 or node.x > 1 and 1 or node.x
local y = node.y < 0 and 0 or node.y > 1 and 1 or node.y
nodes[#nodes + 1] = concat({ base36(i), base36(x * 10000 + 0.5),
base36(y * 10000 + 0.5), base36(node.count or 0), base36(node.time or 0) }, ",")
end
end
if #nodes > 0 then
parts[#parts + 1] = mapID .. ":" .. concat(nodes, ";")
count = count + #nodes
end
end
return HEADER .. "/" .. concat(names, "~") .. "/" .. concat(parts, "/"), count
end
local MAX_COUNT = 1000000
function Gathering.Decode(text, now)
if type(text) ~= "string" then
return nil, 0
end
text = text:gsub("^%s+", ""):gsub("%s+$", "")
local header, namePart, rest = text:match("^([^/]+)/([^/]*)/?(.*)$")
if header ~= HEADER then
return nil, 0
end
local names = {}
for key in namePart:gmatch("[^~]+") do
local kind = LETTER_KINDS[key:sub(1, 1)]
local name = (ns.Text.Plain(key:sub(2)):gsub("|", ""))
if not kind or name == "" then
return nil, 0
end
names[#names + 1] = { name, kind }
end
local maps, count = {}, 0
for part in rest:gmatch("[^/]+") do
local mapID, body = part:match("^(%d+):(.*)$")
mapID = tonumber(mapID)
if not mapID then
return nil, 0
end
local list = maps[mapID] or {}
maps[mapID] = list
for each in body:gmatch("[^;]+") do
local i, x, y, gathers, when = each:match("^(%w+),(%w+),(%w+),(%w+),(%w+)$")
local entry = i and names[(tonumber(i, 36) or -1) + 1]
x, y = x and tonumber(x, 36), y and tonumber(y, 36)
if not (entry and x and y) then
return nil, 0
end
if x <= 10000 and y <= 10000 then
local last = tonumber(when, 36)
if last and now and last > now then
last = now
end
local gathered = tonumber(gathers, 36) or 0
list[#list + 1] = { name = entry[1], kind = entry[2], x = x / 10000, y = y / 10000,
count = gathered > MAX_COUNT and MAX_COUNT or gathered,
time = last and last > 0 and last or nil }
count = count + 1
end
end
end
return maps, count
end
function Gathering.Merge(list, node, width, height)
local known = Gathering.Nearest(list, node.x, node.y, width, height, Gathering.RADIUS,
sameSpawn(node.name))
if known then
if (node.count or 0) > (known.count or 0) then
known.count = node.count
end
if node.time and (not known.time or node.time > known.time) then
known.time = node.time
end
return false
end
list[#list + 1] = { name = node.name, kind = node.kind, x = Gathering.Round(node.x),
y = Gathering.Round(node.y), count = node.count or 0, time = node.time }
return true
end
function Gathering.Listen(fn, on)
listeners[fn] = on and true or nil
listen(next(listeners) ~= nil)
end
