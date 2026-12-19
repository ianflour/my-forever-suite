local addonName, ns = ...
local type, pairs, ipairs, pcall, error = type, pairs, ipairs, pcall, error
local tonumber, tostring, setmetatable, floor = tonumber, tostring, setmetatable, math.floor
local match, sort = string.match, table.sort
local C_Item, InCombatLockdown = C_Item, InCombatLockdown
local API = {}
ns.API = API
local v1 = {}
local function report(err)
local handler = geterrorhandler and geterrorhandler()
if handler then
handler(err)
end
end
local function finish(ok, ...)
if ok then
return ...
end
report(...)
return nil
end
local function export(name, fn)
v1[name] = function(...)
return finish(pcall(fn, ...))
end
end
local function readOnly(contents, label)
return setmetatable({}, {
__index = contents,
__newindex = function()
error(label .. " is read only", 2)
end,
__metatable = false,
})
end
local function itemID(item)
if type(item) == "number" then
return item > 0 and floor(item) or nil
end
if type(item) ~= "string" or item == "" then
return nil
end
local id = tonumber(item) or tonumber(match(item, "item:(%d+)"))
if id then
return id
end
return ns.Prices.ItemByName(item)
end
local function colorValues(color)
if type(color) ~= "table" then
return nil
end
local r, g, b
if color.GetRGB then
r, g, b = color:GetRGB()
else
r, g, b = color.r, color.g, color.b
end
if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
return nil
end
return r, g, b, ns.Colors.Hex(r, g, b)
end
export("GetVersion", function()
return 1, ns.version or ns.Metadata("Version")
end)
export("IsReady", function()
return ns.db ~= nil
end)
local MOVED_MODULES = {
RecipeColors = { module = "Professions", part = "recipeColors", title = "PROFESSIONS_COLORS",
description = "PROFESSIONS_COLORS_DESC", options = { highlight = "highlight", gray = "gray" } },
}
local MOVED_OPTIONS = {
ItemTooltips = { crafting = { "Professions", "crafting" } },
}
local function movedModule(name)
local moved = type(name) == "string" and MOVED_MODULES[name]
local module = moved and ns.modules[moved.module]
if module and not module.unavailable then
return module, moved
end
end
local function movedEnabled(module, moved)
return module.enabled and ns.PartOn(module, moved.part) and true or false
end
export("IsModuleEnabled", function(name)
local module = type(name) == "string" and ns.modules[name]
if not module or module.unavailable then
local new, moved = movedModule(name)
if new then
return movedEnabled(new, moved)
end
return nil
end
return module.enabled and true or false
end)
export("GetProfile", function()
if not ns.db then
return nil
end
local Profiles = ns.Profiles
return Profiles.Name(Profiles.Current()), Profiles.Count()
end)
export("GetProfilePreset", function()
if not ns.db then
return nil
end
local Profiles = ns.Profiles
local name = Profiles.Preset(Profiles.Current())
if not name then
return nil
end
return { name = name, title = ns.Presets.Title(name) }
end)
export("GetPresets", function()
local list = {}
for _, name in ipairs(ns.Presets.List()) do
list[#list + 1] = { name = name, title = ns.Presets.Title(name),
description = ns.Presets.Description(name) }
end
return list
end)
local function findModule(name)
local module = type(name) == "string" and ns.modules[name]
if module and not module.unavailable then
return module
end
end
local function findOption(module, key)
for _, option in ipairs(module.options or {}) do
if option.key == key and not option.debug then
return option
end
end
end
local function optionInfo(module, option, key)
local choices
if option.choices then
choices = {}
for i, choice in ipairs(option.choices) do
choices[i] = choice[1]
end
end
return {
key = key or option.key,
name = option.name,
kind = ns.OptionKind(option),
value = module.db and module.db[option.key],
default = module.defaults[option.key],
choices = choices,
min = option.min,
max = option.max,
}
end
export("GetModuleInfo", function(name)
local module = findModule(name)
local moved
if not module then
module, moved = movedModule(name)
if not module then
return nil
end
end
local options = {}
if moved then
for _, option in ipairs(module.options or {}) do
for old, new in pairs(moved.options) do
if option.key == new and not option.debug then
options[#options + 1] = optionInfo(module, option, old)
end
end
end
else
for _, option in ipairs(module.options or {}) do
if not option.debug then
options[#options + 1] = optionInfo(module, option)
end
end
end
local enabled = module.enabled and true or false
local title, description = module.title or name, module.description
if moved then
enabled = movedEnabled(module, moved)
title, description = ns.L[moved.title] or title, ns.L[moved.description] or description
end
return {
name = name,
title = title,
description = description,
category = module.category,
enabled = enabled,
locked = module.locked and true or false,
problem = module.Problem and module:Problem() and true or false,
options = options,
}
end)
export("GetModuleOption", function(name, key)
local module = findModule(name)
local moved = MOVED_OPTIONS[name] and MOVED_OPTIONS[name][key]
if moved then
module, key = findModule(moved[1]), moved[2]
elseif not module then
local into
module, into = movedModule(name)
key = into and into.options[key]
end
if not (module and module.db and key and findOption(module, key)) then
return nil
end
return module.db[key]
end)
export("OpenSettings", function(name)
if InCombatLockdown and InCombatLockdown() then
return false
end
if not ns.OpenSettings then
return false
end
if not findModule(name) then
name = movedModule(name) and MOVED_MODULES[name].module or nil
end
return ns.OpenSettings(name) and true or false
end)
export("GetModules", function()
local list = {}
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
if not module.unavailable then
list[#list + 1] = {
name = name,
title = module.title or name,
category = module.category,
enabled = module.enabled and true or false,
}
end
end
return list
end)
export("HasAuctionPrices", function()
return ns.Prices.Available()
end)
export("GetAuctionPriceSource", function()
if not ns.Prices.Available() then
return nil
end
return ns.Prices.UsingAuctionator() and "Auctionator" or "MyForeverSuite"
end)
export("GetAuctionPrice", function(item)
local id = itemID(item)
if not id then
return nil
end
local copper, seenAt = ns.Prices.Auction(id)
if type(copper) ~= "number" then
return nil
end
return copper, seenAt
end)
local function outcomes(item)
local id = itemID(item)
if not (id and C_Item and C_Item.GetItemInfo) then
return nil
end
local _, _, quality, itemLevel, _, _, _, _, equipLoc, _, _, classID = C_Item.GetItemInfo(id)
if not quality then
return nil
end
return ns.Disenchant.ForItem(classID, quality, equipLoc, itemLevel)
end
export("CanDisenchant", function(item)
local id = itemID(item)
if not (id and C_Item and C_Item.GetItemInfo) or not C_Item.GetItemInfo(id) then
return nil
end
local _, bracket = outcomes(item)
return bracket ~= nil
end)
export("GetDisenchantResults", function(item)
local list = outcomes(item)
if not list then
return nil
end
local copy = {}
for i, each in ipairs(list) do
copy[i] = { itemID = each.item, chance = each.chance, min = each.min, max = each.max, seen = each.seen }
end
return copy
end)
export("GetDisenchantValue", function(item)
if not ns.Prices.Available() then
return nil
end
local list = outcomes(item)
if not list then
return nil
end
return ns.Disenchant.Value(list, ns.Prices.Auction)
end)
local function itemLink(item)
if type(item) == "string" and match(item, "item:%d+") then
return item
end
local id = itemID(item)
if not (id and C_Item and C_Item.GetItemInfo) then
return nil
end
local _, link = C_Item.GetItemInfo(id)
return link
end
export("HasUpgradeScores", function()
return ns.Providers.Get("upgrades") ~= nil
end)
export("GetItemUpgradeInfo", function(item)
local upgrades = ns.Providers.Get("upgrades")
local link = upgrades and itemLink(item)
if not link then
return nil
end
local result = upgrades.Evaluate(link)
if result == false then
return { canUpgrade = false, isUpgrade = false, isDowngrade = false }
elseif not result then
return nil
end
return {
canUpgrade = true,
isUpgrade = result.upgrade and true or false,
isDowngrade = result.downgrade and true or false,
percent = result.percent,
score = result.score,
equippedScore = result.rival,
}
end)
export("GetItemScore", function(item)
local upgrades = ns.Providers.Get("upgrades")
local link = upgrades and itemLink(item)
if not link then
return nil
end
return upgrades.Score(link)
end)
export("GetUpgradeProfile", function()
local upgrades = ns.Providers.Get("upgrades")
return upgrades and upgrades.Profile() or nil
end)
export("GetFlightTime", function(fromNodeID, toNodeID)
local flights = ns.Providers.Get("flights")
if not (flights and type(fromNodeID) == "number" and type(toNodeID) == "number") then
return nil
end
return flights.Time(fromNodeID, toNodeID)
end)
export("GetFlightEstimate", function(fromNodeID, toNodeID)
if type(fromNodeID) ~= "number" or type(toNodeID) ~= "number" then
return nil
end
return (ns.Taxi.FlightEstimate({ fromNodeID, toNodeID }))
end)
export("GetCurrentFlight", function()
local flights = ns.Providers.Get("flights")
local current = flights and flights.Current()
if not current then
return nil
end
local remaining = current.total and current.total - current.elapsed
return {
fromNodeID = current.from,
toNodeID = current.to,
duration = current.total,
estimate = current.estimate,
elapsed = current.elapsed,
remaining = remaining and (remaining > 0 and remaining or 0) or nil,
}
end)
export("GetFlightTimes", function()
local flights = ns.Providers.Get("flights")
if not (flights and flights.AllTimes) then
return nil
end
local list = {}
for route, seconds in pairs(flights.AllTimes()) do
local from, to = match(route, "^(%d+)>(%d+)$")
if from and type(seconds) == "number" then
list[#list + 1] = { fromNodeID = tonumber(from), toNodeID = tonumber(to), seconds = seconds }
end
end
sort(list, function(a, b)
if a.fromNodeID ~= b.fromNodeID then
return a.fromNodeID < b.fromNodeID
end
return a.toNodeID < b.toNodeID
end)
return list
end)
export("GetKnownFlightPoints", function()
local points = ns.Providers.Get("flightPoints")
if not points then
return nil
end
local known = {}
for nodeID in pairs(points.Known() or {}) do
if type(nodeID) == "number" then
known[nodeID] = true
end
end
return known
end)
export("GetTalentTabs", function()
local tabs = ns.Talents.Tabs()
if not tabs then
return nil
end
local list = {}
for i, tab in ipairs(tabs) do
list[i] = { index = tab.index, name = tab.name, spent = tab.spent }
end
local dominant = ns.Talents.Dominant()
return list, dominant and dominant.index
end)
export("FindZone", function(name)
if type(name) ~= "string" then
return nil
end
return ns.WorldMap.FindMap(name)
end)
export("GetPlayerPosition", function()
return ns.WorldMap.PlayerPosition()
end)
export("SetWaypoint", function(map, x, y, name)
if type(x) ~= "number" or type(y) ~= "number" then
return false, "range"
end
local mapID = map
if type(map) == "string" then
mapID = ns.WorldMap.FindMap(map)
elseif map == nil then
mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
end
if type(mapID) ~= "number" then
return false, "zone"
end
return ns.WorldMap.SetWaypoint(mapID, x, y, type(name) == "string" and name or nil)
end)
export("GetWaypoint", function()
if not (C_Map and C_Map.GetUserWaypoint) then
return nil
end
local point = C_Map.GetUserWaypoint()
local position = point and point.position
if not (position and type(position.x) == "number" and type(position.y) == "number") then
return nil
end
return point.uiMapID, position.x, position.y, ns.WorldMap.WaypointNote(point)
end)
export("ClearWaypoint", function()
if C_Map and C_Map.ClearUserWaypoint then
C_Map.ClearUserWaypoint()
end
end)
export("GetWaypointTarget", function()
local waypoints = ns.Providers.Get("waypoints")
return waypoints and waypoints.Target() or nil
end)
export("GetPlayerInfo", function(name, guid)
if type(name) ~= "string" then
name = nil
end
if type(guid) ~= "string" then
guid = nil
end
if not (name or guid) then
return nil
end
local entry = ns.Players.Get(guid, name)
if not entry then
return nil
end
return {
class = entry.class,
className = ns.Players.ClassName(entry.class),
level = entry.level,
race = entry.race,
guild = entry.guild,
lastSeen = entry.seen,
}
end)
export("GetPlayerClassColor", function(name, guid)
local info = v1.GetPlayerInfo(name, guid)
if not (info and info.class) then
return nil
end
return colorValues(ns.Colors.ClassToken(info.class))
end)
export("GetClassColor", function(classToken)
if type(classToken) ~= "string" then
return nil
end
return colorValues(ns.Colors.ClassToken(classToken))
end)
export("GetLevelColor", function(low, high)
if type(low) ~= "number" then
return nil
end
if type(high) ~= "number" then
high = low
end
return colorValues(ns.Colors.LevelRange(low, high))
end)
local function instanceInfo(key, instance)
return {
key = key,
instanceID = instance[1],
name = ns.Instances.Name(instance),
englishName = instance[2],
minLevel = instance[3],
maxLevel = instance[4],
isRaid = instance[5] and true or false,
}
end
export("GetInstances", function()
ns.Instances.Refresh()
local list = {}
for key, instance in pairs(ns.Instances.byKey) do
list[#list + 1] = instanceInfo(key, instance)
end
sort(list, function(a, b)
if a.minLevel ~= b.minLevel then
return (a.minLevel or 0) < (b.minLevel or 0)
end
return a.englishName < b.englishName
end)
return list
end)
export("GetInstanceInfo", function(instance)
ns.Instances.Refresh()
if type(instance) == "string" then
local found = ns.Instances.ByName(instance)
if not found then
return nil
end
for key, each in pairs(ns.Instances.byKey) do
if each == found then
return instanceInfo(key, each)
end
end
elseif type(instance) == "number" then
for key, each in pairs(ns.Instances.byKey) do
if each[1] == instance then
return instanceInfo(key, each)
end
end
end
return nil
end)
export("GetGatheringNode", function(name)
if type(name) ~= "string" then
return nil
end
local node = ns.Professions.Node(name)
if not node then
return nil
end
return { skillLine = node[1], skill = node[2], itemID = node[3] }
end)
export("GetItemGatheringSkill", function(item)
local id = itemID(item)
if not id then
return nil
end
return ns.Professions.ItemSkill(id)
end)
export("GetSkinningSkill", function(level)
if type(level) ~= "number" then
return nil
end
return ns.Professions.SkinningNeed(level)
end)
export("GetGatheringMaps", function()
local nodes = ns.Providers.Get("gatheringNodes")
if not nodes then
return nil
end
local ids = {}
for mapID in pairs(nodes.Maps()) do
ids[#ids + 1] = mapID
end
sort(ids)
return ids
end)
export("GetGatheringNodes", function(mapID)
local nodes = ns.Providers.Get("gatheringNodes")
if not (nodes and type(mapID) == "number") then
return nil
end
local list = {}
for _, node in ipairs(nodes.Maps()[mapID] or {}) do
local loot = {}
for item, count in pairs(node.loot or {}) do
if type(item) == "number" and type(count) == "number" then
loot[item] = count
end
end
list[#list + 1] = { name = node.name, kind = node.kind, x = node.x, y = node.y,
timesGathered = node.count or 0, lastGathered = node.time, loot = loot }
end
return list
end)
export("GetWorldNodeInfo", function(name)
if type(name) ~= "string" then
return nil
end
local Professions = ns.Professions
local node = Professions.Node(name)
if node then
return { kind = Professions.LineKind(node[1]), skillLine = node[1], skill = node[2],
itemID = node[3] }
end
local chest, lock = Professions.Chest(name)
if chest then
return { kind = "treasure", skillLine = lock and Professions.LOCKPICKING or nil,
lockpicking = lock }
end
if Professions.Pool(name) then
return { kind = "fish", skillLine = Professions.FISHING }
end
return nil
end)
export("GetFishingPoolByObject", function(objectID)
if type(objectID) ~= "number" then
return nil
end
return ns.Professions.PoolByObject(objectID)
end)
export("GetProfessionSkill", function(skillLine)
if type(skillLine) ~= "number" then
return nil
end
local rank, name = ns.Professions.Rank(skillLine)
if not rank then
return nil
end
local level, max = ns.Professions.Progress(skillLine)
return { rank = rank, level = level or rank, max = max, name = name }
end)
export("GetRecipeLevels", function(skillLineAbilityID)
local recipes = ns.Providers.Get("recipeLevels")
if not (recipes and type(skillLineAbilityID) == "number") then
return nil
end
local levels, skillLine = recipes.Levels(skillLineAbilityID)
if not levels then
return nil
end
return { yellow = levels.yellow, green = levels.green, gray = levels.gray, skillLine = skillLine }
end)
export("GetZoneInfo", function(mapID)
local zones = ns.Providers.Get("zoneInfo")
if not (zones and type(mapID) == "number") then
return nil
end
return zones.Zone(mapID)
end)
local listen = {}
listen.WAYPOINT_CHANGED = function()
if ns.HasEvent("USER_WAYPOINT_UPDATED") then
ns.On("USER_WAYPOINT_UPDATED", function()
API.Fire("WAYPOINT_CHANGED")
end)
end
end
local function gatherInfo(gather)
local items = {}
for i, item in ipairs(gather.items or {}) do
items[i] = { id = item.id, count = item.count }
end
return {
name = gather.name,
kind = gather.kind,
skillLine = gather.line,
mapID = gather.mapID,
x = gather.x,
y = gather.y,
objectID = gather.objectID,
items = items,
requires = gather.requires,
}
end
listen.GATHERED = function()
ns.Gathering.Listen(function(gather)
if gather.name then
API.Fire("GATHERED", gatherInfo(gather))
end
end, true)
end
local EVENTS = { READY = true, PRICES_UPDATED = true, UPGRADES_UPDATED = true, MODULE_TOGGLED = true,
OPTION_CHANGED = true, WAYPOINT_CHANGED = true, GATHERING_NODES_UPDATED = true, GATHERED = true,
FLIGHT_STARTED = true, FLIGHT_ENDED = true, PROFILE_CHANGED = true, WISHLIST_CHANGED = true }
local callbacks = {}
local profileName
function API.Fire(event, ...)
if event == "READY" then
profileName = ns.Profiles.Name(ns.Profiles.Current())
end
local owners = callbacks[event]
if not owners then
return
end
local fns = {}
for _, fn in pairs(owners) do
fns[#fns + 1] = fn
end
for i = 1, #fns do
finish(pcall(fns[i], event, ...))
end
end
export("RegisterCallback", function(event, fn, owner)
if not EVENTS[event] then
error(addonName .. ": no API event called " .. tostring(event), 0)
end
if type(fn) ~= "function" then
error(addonName .. ": RegisterCallback needs a function", 0)
end
callbacks[event] = callbacks[event] or {}
callbacks[event][owner or fn] = fn
if listen[event] then
local start = listen[event]
listen[event] = nil
start()
end
return true
end)
export("UnregisterCallback", function(event, owner)
local owners = callbacks[event]
if owners and owner ~= nil then
owners[owner] = nil
end
end)
local pricesChanged = ns.Frames.Coalesce(function()
API.Fire("PRICES_UPDATED")
end, 1)
ns.Prices.OnChanged(pricesChanged)
ns.Providers.OnChanged("upgrades", ns.Frames.Coalesce(function()
API.Fire("UPGRADES_UPDATED")
end, 0.5))
local flying
ns.Providers.OnChanged("flights", function()
local flights = ns.Providers.Get("flights")
local current = flights and flights.Current()
if current and not flying then
flying = current
API.Fire("FLIGHT_STARTED", current.from, current.to)
elseif not current and flying then
local last = flights and flights.Last and flights.Last()
local from, to = flying.from, flying.to
flying = nil
API.Fire("FLIGHT_ENDED", from, to, last and last.from == from and last.to == to and last.seconds
or nil)
end
end)
ns.Providers.OnChanged("gatheringNodes", ns.Frames.Coalesce(function()
API.Fire("GATHERING_NODES_UPDATED")
end, 0.5))
ns.Profiles.OnChanged(function(switched)
local name = ns.Profiles.Name(ns.Profiles.Current())
if switched or name ~= profileName then
profileName = name
API.Fire("PROFILE_CHANGED", name)
end
end)
ns.OnModuleChanged(function(name, key)
local module = ns.modules[name]
if key == nil then
API.Fire("MODULE_TOGGLED", name, module.enabled and true or false)
elseif findOption(module, key) then
API.Fire("OPTION_CHANGED", name, key, module.db[key])
end
end)
-- Alt Items: who on this account carries an item, most first: { { character, name, class, bags, bank,
-- mail, worn, total } }. With skipCurrent, not this character. nil while Alt Items is off.
export("GetItemHolders", function(item, skipCurrent)
local id = itemID(item)
local module = ns.modules.AltItems
local internal = module and module.enabled and module.internal
if not (id and internal and internal.Holders) then
return nil
end
local list = {}
for i, e in ipairs(internal.Holders(id, skipCurrent)) do
list[i] = { character = e.key, name = match(e.key, "^([^%-]+)") or e.key, class = e.class, bags = e.bags,
bank = e.bank, mail = e.mail, worn = e.worn, total = e.total }
end
return list
end)
-- Wishlist: this character's list. nil while the Wishlist module is off.
local function wishlist()
local module = ns.modules.Wishlist
return module and module.enabled and module.Has and module or nil
end
export("IsOnWishlist", function(item)
local id, module = itemID(item), wishlist()
if not (id and module) then
return nil
end
return module.Has(UnitGUID("player"), id) and true or false
end)
export("AddToWishlist", function(item)
local id, module = itemID(item), wishlist()
if not (id and module) then
return nil
end
return module.Add(UnitGUID("player"), id) and true or false
end)
export("RemoveFromWishlist", function(item)
local id, module = itemID(item), wishlist()
if not (id and module) then
return nil
end
return module.Remove(UnitGUID("player"), id) and true or false
end)
export("RegisterModule", function(name, description, defaults, addon)
return ns.Plugins.Register(name, description, defaults, addon)
end)
export("GetPluginKit", function()
return ns.Plugins.Kit()
end)
MyForeverSuiteAPI = readOnly({ v1 = readOnly(v1, "MyForeverSuiteAPI.v1") }, "MyForeverSuiteAPI")
