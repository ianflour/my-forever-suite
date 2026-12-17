local _, ns = ...
local pairs, ipairs, type, time, format, tostring = pairs, ipairs, type, time, string.format, tostring
local C_Map, IsShiftKeyDown = C_Map, IsShiftKeyDown
local Minimap, GameTooltip, NORMAL_FONT_COLOR = Minimap, GameTooltip, NORMAL_FONT_COLOR
local ITEM_MIN_SKILL, setmetatable = ITEM_MIN_SKILL, setmetatable
local L = ns.L
local Gathering = ns.Gathering
local module = ns.NewModule("GatheringMap", L.GATHERINGMAP_DESC, {
enabled = false,
onlyMine = true,
onlyTracking = true,
tooHigh = "gray",
trivial = "show",
justMinutes = 5,
justMinimap = "ring",
justMinimapAlpha = 70,
justWorld = "faded",
justWorldAlpha = 65,
icon = "item",
ring = true,
worldMap = true,
mapSize = 70,
mapAlpha = 85,
mapContinents = false,
minimap = true,
minimapSize = 10,
minimapAlpha = 100,
minimapEdge = false,
minimapTooltips = true,
minimapEmptyTips = true,
tipSkill = "always",
tipGathered = "always",
tipLast = "always",
tipAlso = "always",
tipDistance = "shift",
nearby = "ring",
nearYards = 150,
ringAlpha = 70,
chat = true,
log = false,
nodes = {},
hidden = {},
hiddenKinds = {},
hiddenWorld = {},
hiddenMinimap = {},
})
module.perCharacter = { hidden = true, hiddenKinds = true, hiddenWorld = true, hiddenMinimap = true }
module.title = L.GATHERINGMAP_TITLE
module.category = "map"
module.presets = { developer = { options = { minimapEmptyTips = false, tipGathered = "shift" } } }
module.quickToggle = "gathering"
module.added = "1.2.0"
module.internal = {}
local internal = module.internal
local OTHERS = { "GatherMate2", "GatherLite", "Gatherer" }
local function otherAddon()
for _, name in ipairs(OTHERS) do
if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name) then
return name
end
end
end
module.notice = {
text = L.GATHERINGMAP_OTHER,
description = L.GATHERINGMAP_OTHER_DESC,
shown = function()
return otherAddon() ~= nil
end,
}
local LOOK, MINIMAP, WORLD = L.GATHERINGMAP_SECTION_LOOK, L.GATHERINGMAP_SECTION_MINIMAP,
L.GATHERINGMAP_SECTION_WORLDMAP
local TIPS = L.GATHERINGMAP_SECTION_TOOLTIPS
local function tipOption(key, name, description)
return {
key = key, name = name, description = description, section = TIPS,
choices = {
{ "always", L.GATHERINGMAP_TIP_ALWAYS },
{ "shift", L.GATHERINGMAP_TIP_SHIFT },
{ "never", L.GATHERINGMAP_TIP_NEVER },
},
}
end
local function justOption(key, section, requires)
return {
key = key, name = L.GATHERINGMAP_JUST, description = L.GATHERINGMAP_JUST_DESC, section = section,
requires = requires,
choices = {
{ "faded", L.GATHERINGMAP_JUST_FADED },
{ "ring", L.GATHERINGMAP_JUST_RING },
{ "hide", L.GATHERINGMAP_JUST_HIDE },
{ "show", L.GATHERINGMAP_JUST_SHOW },
},
}
end
local function justAlphaOption(key, look, section, requires)
return {
key = key, name = L.GATHERINGMAP_JUST_ALPHA, description = L.GATHERINGMAP_JUST_ALPHA_DESC,
section = section, requires = requires, min = 10, max = 100, step = 5, format = "%d%%",
shown = function(db)
return db[look] == "faded" or db[look] == "ring"
end,
}
end
local function skillOption(key, name, description)
return {
key = key, name = name, description = description, section = L.GATHERINGMAP_SECTION_GENERAL,
choices = {
{ "show", L.GATHERINGMAP_SKILL_SHOW },
{ "gray", L.GATHERINGMAP_SKILL_GRAY },
{ "hide", L.GATHERINGMAP_SKILL_HIDE },
},
}
end
local NODES = L.GATHERINGMAP_SECTION_NODES
local chatOption = ns.ChatOption(L.GATHERINGMAP_CHAT_DESC, NODES)
module.options = {
{
key = "onlyMine", name = L.GATHERINGMAP_ONLY_MINE, description = L.GATHERINGMAP_ONLY_MINE_DESC,
section = L.GATHERINGMAP_SECTION_GENERAL,
},
{
key = "onlyTracking", name = L.GATHERINGMAP_ONLY_TRACKING, description = L.GATHERINGMAP_ONLY_TRACKING_DESC,
section = L.GATHERINGMAP_SECTION_GENERAL,
},
skillOption("tooHigh", L.GATHERINGMAP_TOO_HIGH, L.GATHERINGMAP_TOO_HIGH_DESC),
skillOption("trivial", L.GATHERINGMAP_TRIVIAL, L.GATHERINGMAP_TRIVIAL_DESC),
{
key = "icon", name = L.GATHERINGMAP_ICON, description = L.GATHERINGMAP_ICON_DESC, section = LOOK,
choices = {
{ "item", L.GATHERINGMAP_ICON_ITEM },
{ "circle", L.GATHERINGMAP_ICON_CIRCLE },
},
},
{ key = "ring", name = L.GATHERINGMAP_RING, description = L.GATHERINGMAP_RING_DESC, section = LOOK },
{
key = "justMinutes", name = L.GATHERINGMAP_JUST_MINUTES, description = L.GATHERINGMAP_JUST_MINUTES_DESC,
section = LOOK, min = 1, max = 30, step = 1, format = ns.Text.Minutes,
},
{
key = "minimap", name = L.GATHERINGMAP_MINIMAP, description = L.GATHERINGMAP_MINIMAP_DESC,
section = MINIMAP, slider = "minimapSize",
},
{
key = "minimapSize", name = L.GATHERINGMAP_SIZE, description = L.GATHERINGMAP_MINIMAP_SIZE_DESC,
section = MINIMAP, requires = "minimap", min = 8, max = 32, step = 2, format = L.ICONMARK_PIXELS,
},
{
key = "minimapAlpha", name = L.GATHERINGMAP_ALPHA, description = L.GATHERINGMAP_ALPHA_DESC,
section = MINIMAP, requires = "minimap", min = 10, max = 100, step = 5, format = "%d%%",
},
{
key = "nearby", name = L.GATHERINGMAP_NEAR, description = L.GATHERINGMAP_NEAR_DESC,
section = MINIMAP, requires = "minimap",
choices = {
{ "ring", L.GATHERINGMAP_NEAR_RING },
{ "hide", L.GATHERINGMAP_NEAR_HIDE },
{ "all", L.GATHERINGMAP_NEAR_ALL },
{ "show", L.GATHERINGMAP_NEAR_SHOW },
},
},
{
key = "nearYards", name = L.GATHERINGMAP_NEAR_YARDS, description = L.GATHERINGMAP_NEAR_YARDS_DESC,
section = MINIMAP, requires = "minimap", min = 10, max = 200, step = 10, format = L.SLIDER_YARDS,
shown = function(db)
return db.nearby == "ring" or db.nearby == "hide"
end,
},
{
key = "ringAlpha", name = L.GATHERINGMAP_RING_ALPHA, description = L.GATHERINGMAP_RING_ALPHA_DESC,
section = MINIMAP, requires = "minimap", min = 10, max = 100, step = 5, format = "%d%%",
shown = function(db)
return db.nearby == "ring" or db.nearby == "all"
end,
},
justOption("justMinimap", MINIMAP, "minimap"),
justAlphaOption("justMinimapAlpha", "justMinimap", MINIMAP, "minimap"),
{
key = "minimapEdge", name = L.GATHERINGMAP_EDGE, description = L.GATHERINGMAP_EDGE_DESC,
section = MINIMAP, requires = "minimap",
},
{
key = "minimapTooltips", name = L.GATHERINGMAP_TOOLTIPS, description = L.GATHERINGMAP_TOOLTIPS_DESC,
section = MINIMAP, requires = "minimap",
},
{
key = "minimapEmptyTips", name = L.GATHERINGMAP_EMPTY_TIPS, description = L.GATHERINGMAP_EMPTY_TIPS_DESC,
section = MINIMAP, requires = "minimapTooltips", added = "1.7.0",
},
{
key = "worldMap", name = L.GATHERINGMAP_WORLDMAP, description = L.GATHERINGMAP_WORLDMAP_DESC,
section = WORLD, slider = "mapSize",
},
ns.MapPins.SizeOption("mapSize", WORLD, {
requires = "worldMap", description = L.GATHERINGMAP_MAP_SIZE_DESC,
}),
ns.MapPins.OpacityOption("mapAlpha", WORLD, { requires = "worldMap" }),
justOption("justWorld", WORLD, "worldMap"),
justAlphaOption("justWorldAlpha", "justWorld", WORLD, "worldMap"),
ns.MapPins.ContinentOption("mapContinents", WORLD, {
requires = "worldMap", description = L.GATHERINGMAP_CONTINENTS_DESC,
}),
(function()
local option = tipOption("tipSkill", L.GATHERINGMAP_TIP_SKILL_NAME, L.GATHERINGMAP_TIP_SKILL_DESC)
option.added = "1.6.0"
return option
end)(),
tipOption("tipGathered", L.GATHERINGMAP_TIP_GATHERED_NAME, L.GATHERINGMAP_TIP_GATHERED_DESC),
tipOption("tipLast", L.GATHERINGMAP_TIP_LAST_NAME, L.GATHERINGMAP_TIP_LAST_DESC),
tipOption("tipAlso", L.GATHERINGMAP_TIP_ALSO_NAME, L.GATHERINGMAP_TIP_ALSO_DESC),
tipOption("tipDistance", L.GATHERINGMAP_TIP_DISTANCE_NAME, L.GATHERINGMAP_TIP_DISTANCE_DESC),
chatOption,
{
key = "log", name = L.GATHERINGMAP_LOG, description = L.GATHERINGMAP_LOG_DESC,
debug = true, section = L.DEBUG_SECTION_LOGGING,
},
}
function internal.Forget(mapID, node)
local nodes = module.db.nodes
local list = nodes[mapID]
if not list then
return
end
for i = #list, 1, -1 do
if list[i] == node then
table.remove(list, i)
end
end
if #list == 0 then
nodes[mapID] = nil
end
module:Print(format(L.GATHERINGMAP_FORGOT_ONE, node.name))
internal.NodesChanged(mapID)
end
local function forgetAll(mapID)
local nodes = module.db.nodes
local forgot = 0
for id, list in pairs(nodes) do
if not mapID or id == mapID then
forgot = forgot + #list
nodes[id] = nil
end
end
ns.Print(format(ns.Text.Plural(L.GATHERINGMAP_FORGOT, forgot), forgot))
internal.NodesChanged(nil)
end
local function exportNodes()
local text, count = Gathering.Encode(module.db.nodes)
if count == 0 then
ns.Print(L.GATHERINGMAP_EXPORT_NONE)
return
end
ns.Prompt("GATHERINGMAP_EXPORT", format(L.GATHERINGMAP_EXPORT_PROMPT, count), text, nil, true)
end
local function importNodes(text)
local maps = Gathering.Decode(text, time())
if not maps then
ns.Print(L.GATHERINGMAP_IMPORT_BAD)
return
end
local nodes = module.db.nodes
local added, known = 0, 0
for mapID, list in pairs(maps) do
local width, height = ns.WorldMap.Size(mapID)
if width then
local mine = nodes[mapID] or {}
for _, node in ipairs(list) do
if Gathering.Merge(mine, node, width, height) then
added = added + 1
else
known = known + 1
end
end
nodes[mapID] = #mine > 0 and mine or nil
end
end
ns.Print(format(L.GATHERINGMAP_IMPORTED, added, known))
internal.NodesChanged(nil)
end
module.actions = {
{
name = L.GATHERINGMAP_EXPORT,
button = L.GATHERINGMAP_EXPORT_BUTTON,
description = L.GATHERINGMAP_EXPORT_DESC,
section = NODES,
fn = exportNodes,
},
{
name = L.GATHERINGMAP_IMPORT,
button = L.GATHERINGMAP_IMPORT_BUTTON,
description = L.GATHERINGMAP_IMPORT_DESC,
section = NODES,
fn = function()
ns.Prompt("GATHERINGMAP_IMPORT", L.GATHERINGMAP_IMPORT_PROMPT, "", importNodes, true)
end,
},
{
name = L.GATHERINGMAP_FORGET_ZONE,
button = L.GATHERINGMAP_FORGET_BUTTON,
description = L.GATHERINGMAP_FORGET_ZONE_DESC,
confirm = L.GATHERINGMAP_FORGET_ZONE_CONFIRM,
section = NODES,
fn = function()
local zone = internal.ZoneMap()
if zone then
forgetAll(zone)
end
end,
},
{
name = L.GATHERINGMAP_FORGET_ALL,
button = L.GATHERINGMAP_FORGET_BUTTON,
description = L.GATHERINGMAP_FORGET_ALL_DESC,
confirm = L.GATHERINGMAP_FORGET_ALL_CONFIRM,
section = NODES,
fn = function()
forgetAll(nil)
end,
},
{
name = L.GATHERINGMAP_CLEAR_LEARNED,
button = L.GATHERINGMAP_CLEAR_LEARNED_BUTTON,
description = L.GATHERINGMAP_CLEAR_LEARNED_DESC,
confirm = L.GATHERINGMAP_CLEAR_LEARNED_CONFIRM,
section = NODES,
fn = function()
ns.Professions.ForgetNodes()
ns.Print(L.GATHERINGMAP_CLEAR_LEARNED_DONE)
end,
},
}
local HERBS = ns.Data.Spell("FIND_HERBS")
local MINERALS = ns.Data.Spell("FIND_MINERALS")
local tracking = {}
local function readTracking()
tracking = {}
ns.MinimapPins.EachTracking(function(info)
if info.active then
if info.spellID == HERBS then
tracking.herb = true
elseif info.spellID == MINERALS then
tracking.ore = true
end
end
end)
end
local function onTracking()
readTracking()
internal.Changed(nil)
end
local function onSkills()
internal.Changed(nil)
end
module:OnWhile("onlyTracking", { MINIMAP_UPDATE_TRACKING = onTracking, PLAYER_ENTERING_WORLD = onTracking })
module:OnWhile(function(db)
return db.onlyMine or db.tooHigh ~= "show" or db.trivial ~= "show"
end, { SKILL_LINES_CHANGED = onSkills })
local RECORDED = { herb = true, ore = true, treasure = true, fish = true }
local redraws = {}
function internal.OnChanged(fn)
redraws[#redraws + 1] = fn
end
function internal.Changed(mapID)
for i = 1, #redraws do
redraws[i](mapID)
end
end
function internal.NodesChanged(mapID)
internal.Changed(mapID)
ns.Providers.Changed("gatheringNodes")
end
local KINDS = {
{ kind = "herb", name = L.GATHERINGMAP_PAGE_HERBS, line = ns.Professions.HERBALISM },
{ kind = "ore", name = L.GATHERINGMAP_PAGE_ORE, line = ns.Professions.MINING },
{ kind = "treasure", name = L.GATHERINGMAP_PAGE_TREASURE },
{ kind = "fish", name = L.GATHERINGMAP_PAGE_FISH, line = ns.Professions.FISHING },
}
internal.KINDS = KINDS
local provider = {
Maps = function()
return module.db.nodes
end,
Kinds = function()
local db = module.db
local list = {}
for _, each in ipairs(KINDS) do
if not (db.onlyMine and each.line) or ns.Professions.Rank(each.line) then
list[#list + 1] = {
name = each.name,
IsShown = function()
return not db.hiddenKinds[each.kind]
end,
Toggle = function()
db.hiddenKinds[each.kind] = not db.hiddenKinds[each.kind] or nil
internal.Changed(nil)
end,
}
end
end
return list
end,
}
local next = next
local C_Item = C_Item
local Professions = ns.Professions
local COLORS = {
herb = { 0.35, 0.85, 0.35 },
ore = { 0.95, 0.6, 0.25 },
treasure = { 1, 0.82, 0 },
fish = { 0.35, 0.65, 1 },
}
local CIRCLE = "Interface\\Buttons\\WHITE8X8"
internal.COLORS, internal.CIRCLE = COLORS, CIRCLE
local icons = {}
local CHEST_ICON = "Interface\\Icons\\INV_Box_02"
local FISH_ICON = "Interface\\Icons\\INV_Misc_Fish_02"
local function poolIcon(node)
local best, most
for item, count in pairs(node.loot or {}) do
if not most or count > most then
best, most = item, count
end
end
local icon = best and C_Item.GetItemIconByID(best)
return icon and ns.IsReadable(icon) and icon or FISH_ICON
end
local function itemIcon(node)
if node.kind == "treasure" or Professions.Chest(node.name) then
return CHEST_ICON
elseif node.kind == "fish" or Professions.Pool(node.name) then
return poolIcon(node)
end
local icon = icons[node.name]
if icon then
return icon
end
local known = Professions.Node(node.name)
local item = known and known[3]
if not item and node.loot then
item = next(node.loot)
end
icon = item and C_Item.GetItemIconByID(item)
if icon and ns.IsReadable(icon) then
icons[node.name] = icon
return icon
end
end
internal.ItemIcon = itemIcon
function internal.JustGathered(node)
return node.time ~= nil and time() - node.time < module.db.justMinutes * 60
end
function internal.Hollow(look)
look.round, look.ring, look.hollow = true, true, true
return look
end
function internal.Look(node, look, where)
local db = module.db
local icon = db.icon == "item" and itemIcon(node) or nil
look.atlas, look.round = nil, true
local standing = internal.Standing(node)
look.desaturated = standing ~= nil and db[standing] == "gray"
if icon then
look.texture, look.trim, look.color = icon, true, nil
else
look.texture, look.trim, look.color = CIRCLE, false, COLORS[node.kind] or COLORS.herb
end
look.ring, look.hollow = db.ring, false
local just = internal.JustLook(where)
look.just = (just == "faded" or just == "ring") and internal.JustGathered(node)
if look.just and just == "ring" then
internal.Hollow(look)
end
return look
end
function internal.JustLook(where)
local db = module.db
if where == "world" then
return db.justWorld, db.justWorldAlpha / 100
end
return db.justMinimap, db.justMinimapAlpha / 100
end
function internal.Standing(node)
local known = Professions.Node(node.name)
local line, need = known and known[1], known and known[2]
if not (line and need) then
return nil
end
local rank = Professions.Rank(line)
if not rank then
return nil
elseif rank < need then
return "tooHigh"
elseif Professions.Difficulty(rank, need) == Professions.TRIVIAL then
return "trivial"
end
end
local TRACKED = { herb = true, ore = true }
function internal.Shown(node, where)
local db = module.db
local kind = node.kind
if db.hiddenKinds[kind] or db.hidden[node.name] then
return false
end
if (where == "world" and db.hiddenWorld or db.hiddenMinimap)[node.name] then
return false
end
if db.onlyMine and kind ~= "treasure" then
local line = Professions.KindLine(kind)
if not (line and Professions.Rank(line)) then
return false
end
end
if where ~= "world" and db.onlyTracking and TRACKED[kind] and not tracking[kind] then
return false
end
if internal.JustLook(where) == "hide" and internal.JustGathered(node) then
return false
end
local standing = internal.Standing(node)
if standing and db[standing] == "hide" then
return false
end
return true
end
function internal.ShownOnWorld(node)
return internal.Shown(node, "world")
end
function internal.ShownOnMinimap(node)
return internal.Shown(node, "minimap")
end
function provider.Shown(node)
return internal.ShownOnMinimap(node) and not internal.JustGathered(node)
end
provider.Icon = itemIcon
local function wants(key)
local when = module.db[key]
return when == "always" or (when == "shift" and ns.Keys.Detail())
end
function internal.Title(node)
return { node.name, NORMAL_FONT_COLOR }
end
local function requiresLine(node)
local known = Professions.Node(node.name)
local line, need = known and known[1], known and known[2]
local skill = line and Professions.LineName(line)
if not known then
local _, lock = Professions.Chest(node.name)
if lock then
local rank, name = Professions.Rank(Professions.LOCKPICKING)
line, need, skill = Professions.LOCKPICKING, lock, name or L.GATHERINGMAP_LOCKPICKING
return { format(ITEM_MIN_SKILL or L.GATHERINGMAP_REQUIRES, skill, need),
Professions.Difficulty(rank, need) }
end
end
if not (skill and need) then
return nil
end
return { format(ITEM_MIN_SKILL or L.GATHERINGMAP_REQUIRES, skill, need),
Professions.Difficulty(Professions.Rank(line), need) }
end
internal.Requires = requiresLine
function internal.TooltipLines(node, yards)
local Tip = ns.MapTooltip
local lines = {}
if wants("tipSkill") then
lines[#lines + 1] = requiresLine(node)
end
if node.count == 0 then
lines[#lines + 1] = Tip.Detail(L.GATHERINGMAP_SEEN)
elseif wants("tipGathered") then
lines[#lines + 1] = Tip.Pair(L.GATHERINGMAP_TIP_GATHERED, node.count == 1 and L.GATHERINGMAP_TIP_ONCE
or format(ns.Text.Plural(L.GATHERINGMAP_TIP_TIMES, node.count), node.count))
end
if node.time and wants("tipLast") then
lines[#lines + 1] = Tip.Pair(L.GATHERINGMAP_TIP_LAST, ns.Text.Ago(time() - node.time))
end
if node.names and wants("tipAlso") then
for name, count in pairs(node.names) do
if name ~= node.name then
lines[#lines + 1] = Tip.Pair(L.GATHERINGMAP_TIP_ALSO,
format(L.GATHERINGMAP_TIP_ALSO_VALUE, name, count))
end
end
end
if yards and wants("tipDistance") then
lines[#lines + 1] = Tip.Pair(L.GATHERINGMAP_TIP_DISTANCE, ns.Text.Yards(yards))
end
if yards and IsShiftKeyDown() then
lines[#lines + 1] = Tip.Hint(L.GATHERINGMAP_FORGET_HINT)
end
return lines
end
local function nodeAtCursor()
local v = ns.MinimapPins.View(internal.ZoneMap())
local list = v and module.db.nodes[v.mapID]
if not list then
return nil
end
local x, y = ns.MinimapPins.FromMinimap(v, ns.MinimapPins.CursorOffset())
local reach = module.db.minimapSize / v.scale
local node = Gathering.Nearest(list, x, y, v.width, v.height, reach, internal.ShownOnMinimap)
if node then
return node, Gathering.Distance(node.x, node.y, v.x, v.y, v.width, v.height), v.mapID
end
end
local function onMinimapTooltip(tooltip)
if not (module.enabled and module.db.minimap and module.db.minimapTooltips and Minimap:IsMouseOver()) then
return
end
local node, yards = nodeAtCursor()
if node and not module.db.minimapEmptyTips and (node.kind == "herb" or node.kind == "ore") then
node = nil
end
if not node then
return
end
local title = internal.Title(node)
tooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
tooltip:SetText(title[1], title[2].r, title[2].g, title[2].b)
ns.MapTooltip.AddLines(tooltip, internal.TooltipLines(node, yards))
tooltip:Show()
end
local function onMinimapClick(_, button)
if button ~= "RightButton" or not IsShiftKeyDown() or not module.db.minimap then
return
end
local node, _, mapID = nodeAtCursor()
if node then
internal.Forget(mapID, node)
end
end
local function log(gather, result)
if not module.db.log then
return
end
local where = gather.mapID
and format("%s %.1f, %.1f", ns.WorldMap.MapName(gather.mapID, gather.mapID), gather.x * 100,
gather.y * 100)
or L.GATHERINGMAP_LOG_NOWHERE
ns.Print(format(L.GATHERINGMAP_LOG_LINE, gather.name or "?", gather.kind, gather.from,
gather.objectID or "-", where, result))
end
local function mapNodes(mapID, make)
local width, height = ns.WorldMap.Size(mapID)
if not width then
return nil
end
local nodes = module.db.nodes
local list = nodes[mapID]
if not list and make then
list = {}
nodes[mapID] = list
end
return list, width, height
end
function internal.ZoneMap()
local best = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
if not (ns.IsNumber(best) and best) then
return nil
end
return ns.WorldMap.Zone(best) or best
end
local function onGather(gather)
if not RECORDED[gather.kind] then
log(gather, L.GATHERINGMAP_LOG_KIND)
return
elseif not gather.name then
log(gather, L.GATHERINGMAP_LOG_UNNAMED)
return
elseif gather.kind == "treasure" and not Professions.Chest(gather.name) then
log(gather, L.GATHERINGMAP_LOG_NOT_CHEST)
return
end
local mapID = gather.mapID
local list, width, height
if mapID then
list, width, height = mapNodes(mapID, true)
end
if not list then
log(gather, L.GATHERINGMAP_LOG_NOWHERE)
return
end
if gather.requires then
local _, new = Gathering.See(list, gather.name, gather.kind, gather.x, gather.y, width, height,
time())
log(gather, format(L.GATHERINGMAP_LOG_REQUIRES, gather.requires))
if new then
internal.NodesChanged(mapID)
end
return
end
local node, new = Gathering.Add(list, gather.name, gather.kind, gather.x, gather.y, width, height, time())
for _, item in pairs(gather.items) do
if item.id then
node.loot = node.loot or {}
node.loot[item.id] = (node.loot[item.id] or 0) + (item.count or 1)
end
end
log(gather, new and L.GATHERINGMAP_LOG_NEW
or node.count == 1 and L.GATHERINGMAP_LOG_ONCE
or format(ns.Text.Plural(L.GATHERINGMAP_LOG_AGAIN, node.count), node.count))
internal.NodesChanged(mapID)
end
local TRACE = {
cast = L.GATHERINGMAP_TRACE_CAST,
success = L.GATHERINGMAP_TRACE_SUCCESS,
failed = L.GATHERINGMAP_TRACE_FAILED,
loot = L.GATHERINGMAP_TRACE_LOOT,
refused = L.GATHERINGMAP_TRACE_REFUSED,
catch = L.GATHERINGMAP_TRACE_CATCH,
}
local function traceStep(step, a, b, c)
if module.db.log then
ns.Print(format(TRACE[step], tostring(a), tostring(b), tostring(c)))
end
end
local function setTrace()
Gathering.SetTrace(module.enabled and module.db.log and traceStep or nil)
end
function module:OnEnable()
setTrace()
readTracking()
self:Hook(GameTooltip, "SetMinimapMouseover", onMinimapTooltip)
self:HookScript(Minimap, "OnMouseUp", onMinimapClick)
Gathering.Listen(onGather, true)
ns.Providers.Set("gatheringNodes", provider)
if internal.EnableMap then
internal.EnableMap()
end
if internal.EnableMinimap then
internal.EnableMinimap()
end
end
function module:OnDisable()
Gathering.SetTrace(nil)
Gathering.Listen(onGather, false)
ns.Providers.Set("gatheringNodes", nil)
if internal.DisableMap then
internal.DisableMap()
end
if internal.DisableMinimap then
internal.DisableMinimap()
end
end
function module:OnOptionChanged(key)
if key == "onlyTracking" then
readTracking()
elseif key == "log" then
setTrace()
end
internal.Changed(nil)
end
