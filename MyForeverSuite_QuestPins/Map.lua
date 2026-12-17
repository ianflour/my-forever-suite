local _, ns = ...
-- Quest pins on the zone map.
local ipairs, setmetatable = ipairs, setmetatable
local L = ns.L
local module = ns.modules.QuestPins
local internal = module.internal
local MAP_PIXELS = 16
local infos = setmetatable({}, { __mode = "k" })
local function click(pin)
local info = pin.info
if info and info.pin then
internal.OpenQuest(internal.MainQuest(info.pin))
end
end
local function lines(info)
return internal.Lines(info.pin)
end
local function infoFor(pin, size)
local info = infos[pin]
if not info then
info = { waypoint = true, click = click, clickHint = L.QUESTPINS_CLICK_HINT, lines = lines }
infos[pin] = info
end
local art = internal.ART[pin.kind]
info.pin = pin
info.atlas, info.texture, info.round, info.trim = art.atlas, art.texture, art.round, art.trim
info.desaturated, info.alpha = art.desaturated, art.alpha or 1
-- Objective pins a little smaller than givers and turn-ins.
info.size = size * ((internal.RANK[pin.kind] or 0) >= 3 and 1 or 0.8)
info.title = internal.Title(pin)
info.below = internal.RANK[pin.kind] < 3
return info
end
local function fill(mapID, add)
local db = module.db
local size = MAP_PIXELS * db.mapSize / 100
for _, pin in ipairs(internal.Pins(mapID)) do
add(pin.x, pin.y, infoFor(pin, size))
end
end
local layer = ns.MapPins.New(fill)
local function apply()
if module.enabled and module.db.worldMap then
layer:Enable()
layer:Refresh()
else
layer:Disable()
end
end
function internal.EnableMap()
apply()
end
function internal.DisableMap()
layer:Disable()
end
internal.OnChanged(function()
if module.enabled then
apply()
end
end)
