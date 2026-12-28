local _, ns = ...
local format, ipairs, pairs, sort, match, tonumber = string.format, ipairs, pairs, table.sort, string.match, tonumber
local C_Map, Enum = C_Map, Enum
local L = ns.L
local MapPins, MapTooltip = ns.MapPins, ns.MapTooltip
local module = ns.modules.RecipeSources
local internal = module.internal

-- World map pins on vendors that sell recipes this character can learn now (or soon).

local PIXELS = 18
local ICON = 134939
local MAX_LINES = 12

local byMap

-- Vendors with recipes for this character, per map.
local function build()
byMap = {}
local entry = internal.remember()
local guid = internal.me()
if not entry then
return
end
local db = module.db
local perNpc = {}
-- only the rows that make pins are read (the first number of a row is its recipe spell)
for item, text in internal.itemsEach(true) do
local spell = tonumber(match(text, "^%d+"))
local state = internal.State(guid, entry, spell)
if state == "now" or (db.pinsSoon and state == "soon") then
local row = internal.items[item]
for _, npc in ipairs(row[4]) do
local list = perNpc[npc] or {}
perNpc[npc] = list
list[#list + 1] = { item = item, spell = spell, state = state, cost = row[3] }
end
end
end
for npc, recipes in pairs(perNpc) do
local n = internal.npcs[npc]
if n and n[6] > 0 and n[7] > 0 and (db.otherFaction or internal.Friendly(n[3])) then
local list = byMap[n[6]] or {}
byMap[n[6]] = list
sort(recipes, function(a, b)
return internal.spells[a.spell][2] < internal.spells[b.spell][2]
end)
list[#list + 1] = { npc = npc, name = n[1], title = n[2], x = n[7] / 1000, y = n[8] / 1000,
recipes = recipes, event = n[9] > 0 and internal.events[n[9]] or nil }
end
end
end

local function lines(info)
local spot = info.spot
local out = {}
if spot.title ~= "" then
out[#out + 1] = MapTooltip.Detail(spot.title)
end
if spot.event then
out[#out + 1] = MapTooltip.Detail(spot.event)
end
for i, recipe in ipairs(spot.recipes) do
if i > MAX_LINES then
out[#out + 1] = MapTooltip.Detail(format(L.RECIPESOURCES_PIN_MORE, #spot.recipes - MAX_LINES))
break
end
local color = internal.STATE_COLORS[recipe.state]
local need = internal.spells[recipe.spell][2]
local name = internal.ItemName(recipe.item) or internal.SpellName(recipe.spell)
local text = format("%s %s", color:WrapTextInColorCode(format("[%d]", need)), name)
if recipe.cost > 0 then
text = text .. "  " .. ns.Money(recipe.cost)
end
out[#out + 1] = MapTooltip.Detail(text)
end
return out
end

local function mapsFor(mapID)
local maps = { mapID }
local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
local types = Enum.UIMapType
if info and types and info.mapType == types.Continent and ns.WorldMap.Stitched() and C_Map.GetMapChildrenInfo then
for _, child in ipairs(C_Map.GetMapChildrenInfo(mapID, nil, true) or {}) do
maps[#maps + 1] = child.mapID
end
end
return maps
end

local function fill(mapID, add)
if not byMap then
build()
end
local size = PIXELS * module.db.pinsSize / 100
for _, zone in ipairs(mapsFor(mapID)) do
for _, spot in ipairs(byMap[zone] or {}) do
local x, y = spot.x, spot.y
if zone ~= mapID then
x, y = MapPins.Translate(zone, mapID, x, y)
end
if x then
add(x, y, {
texture = ICON, round = true, trim = true, size = size, title = spot.name,
kind = format(L.RECIPESOURCES_PIN_KIND, #spot.recipes), spot = spot, lines = lines, waypoint = true,
})
end
end
end
end

local layer
local function apply()
byMap = nil
if not layer then
return
end
if module.enabled and module.db.pins then
layer:Enable()
layer:Refresh()
else
layer:Disable()
end
end

ns.WorldMap.AddFilter(5, function()
return module.enabled and true or false
end, function(root)
ns.WorldMap.FilterLayer(root, L.RECIPESOURCES_PINS, function()
return module.db.pins
end, function(on)
ns.SetOption(module.name, "pins", on)
end, {})
end)

internal.WhenEnabled(function()
layer = layer or MapPins.New(fill)
apply()
end, function()
byMap = nil
if layer then
layer:Disable()
end
end)

internal.OnChanged(apply)
