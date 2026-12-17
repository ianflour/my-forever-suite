local _, ns = ...
local pairs, ipairs, type, tostring, pcall = pairs, ipairs, type, tostring, pcall
local GetRealZoneText, GetTime, format = GetRealZoneText, GetTime, string.format
local L = ns.L
local Instances = ns.Data.instances
do
local lowest = ns.TableData and ns.TableData.instanceLevels or {}
for _, instance in pairs(Instances) do
local low = instance[3] or lowest[instance[1]] or instance[4]
instance[3] = low > instance[4] and instance[4] or low
end
end
ns.Instances = {
byKey = Instances,
}
local seed = {}
local byID = {}
for _, instance in pairs(Instances) do
seed[instance[1]] = { low = instance[3], high = instance[4] }
byID[instance[1]] = instance
end
local learned = ns.GameData.New("instances", seed, { label = "Dungeons" })
local TYPE_DUNGEON = 1
local SUBTYPE_DUNGEON, SUBTYPE_RAID = 1, 3
local MAX_SPAN = 15
local SPAN = 5
local RETRY = 30
local byName
local function apply()
for id, value in learned:Pairs() do
local instance = byID[id]
if not instance and value.name then
instance = { type(id) == "number" and id or nil, value.name }
Instances["lfg" .. tostring(id)] = instance
byID[id] = instance
byName = nil
end
if instance and value.low and value.high then
instance[3], instance[4] = value.low, value.high
instance[5] = instance[5] or value.raid or nil
end
end
end
local function range(minLevel, maxLevel, maxRecLevel)
for _, high in ipairs({ maxRecLevel, maxLevel }) do
if type(high) == "number" and high >= minLevel and high - minLevel <= MAX_SPAN then
return minLevel, high
end
end
end
local function fromFinder()
if not (GetLFDChoiceOrder and GetLFGDungeonInfo) then
return true
end
local ok, list = pcall(GetLFDChoiceOrder)
if not ok or type(list) ~= "table" or not list[1] then
return false
end
for _, dungeonID in ipairs(list) do
if type(dungeonID) == "number" and dungeonID > 0 then
local info = { GetLFGDungeonInfo(dungeonID) }
local name, typeID, subtypeID, minLevel, maxLevel = info[1], info[2], info[3], info[4], info[5]
local maxRecLevel, expansion, mapID = info[8], info[9], info[22]
if ns.IsText(name, true) and typeID == TYPE_DUNGEON
and (subtypeID == SUBTYPE_DUNGEON or subtypeID == SUBTYPE_RAID)
and (expansion == nil or expansion == 0) and type(minLevel) == "number" then
local id = type(mapID) == "number" and mapID > 0 and mapID or nil
if not id then
local instance = ns.Instances.ByName(name)
id = instance and instance[1] or ("d" .. dungeonID)
end
local low, high = range(minLevel, maxLevel, maxRecLevel)
if not seed[id] then
learned:Learn(id, { name = name, low = minLevel, high = high or minLevel + SPAN,
raid = subtypeID == SUBTYPE_RAID or nil })
elseif low then
learned:Learn(id, { low = low, high = high })
end
end
end
end
return true
end
local applied, done, tried
local function refresh()
if done or not ns.db then
return
end
if not applied then
applied = true
apply()
end
local now = GetTime and GetTime() or 0
if tried and now - tried < RETRY then
return
end
tried = now
done = fromFinder()
if done then
apply()
end
end
ns.Instances.Refresh = refresh
function ns.Instances.Here()
if not IsInInstance then
return nil
end
local inside, kind = IsInInstance()
if ns.IsTrue(inside) and ns.IsText(kind) and kind ~= "none" then
return kind
end
return nil
end
function ns.Instances.Icon(instance, size)
return format("|A:%s:%d:%d|a", instance[5] and "Raid" or "Dungeon", size, size)
end
function ns.Instances.Name(instance)
refresh()
local name = instance[1] and GetRealZoneText and GetRealZoneText(instance[1])
if not name or name == "" then
name = instance[2]
end
return name
end
function ns.Instances.Levels(instance, compact)
refresh()
local low, high = instance[3], instance[4]
local text
if compact then
text = low == high and tostring(low) or format(L.INSTANCES_RANGE, low, high)
else
text = low == high and format(L.INSTANCES_LEVEL, low) or format(L.INSTANCES_LEVELS, low, high)
end
local color = ns.Colors.LevelRange(low, high)
if not color then
return text
end
return ns.Colors.Text(color, text)
end
ns.Instances.ICON_SIZE = 14
function ns.Instances.Line(instance, name)
return format("%s %s  %s", ns.Instances.Icon(instance, ns.Instances.ICON_SIZE),
ns.MapTooltip.NoBreak(name or ns.Instances.Name(instance)), ns.Instances.Levels(instance, true))
end
function ns.Instances.ByName(name)
if type(name) ~= "string" or name == "" then
return nil
end
refresh()
if not byName then
byName = {}
for _, instance in pairs(Instances) do
byName[ns.Instances.Name(instance):lower()] = instance
byName[instance[2]:lower()] = instance
end
end
return byName[name:lower()]
end
