local _, ns = ...
local pairs, sort, setmetatable = pairs, table.sort, setmetatable
local CreateFrame, Minimap = CreateFrame, Minimap
local module = ns.modules.GatheringMap
local internal = module.internal
local MinimapPins = ns.MinimapPins
local ToMinimap, Inside = MinimapPins.ToMinimap, MinimapPins.Inside
local Distance = ns.Gathering.Distance
local NEAR = 1.5
local REFRESH = 1
local LEVELS = 12
local frame
local pins = {}
local near = {}
local nearMap
local look = {}
local sinceRefresh = REFRESH
local redraw = true
local moved = MinimapPins.NewMotion()
local zoneMap = internal.ZoneMap
local away = setmetatable({}, { __mode = "k" })
local function byAway(a, b)
return (away[a] or 0) < (away[b] or 0)
end
local function findNear(v)
local count = 0
local list = module.db.nodes[v.mapID]
if list then
local reach = v.half * NEAR
local reach2 = reach * reach
local shown = internal.ShownOnMinimap
for _, node in pairs(list) do
if shown(node) then
local right, up = ToMinimap(v, node.x, node.y)
local far2 = right * right + up * up
if far2 <= reach2 then
count = count + 1
near[count] = node
away[node] = far2
end
end
end
end
for i = count + 1, #near do
near[i] = nil
end
sort(near, byAway)
nearMap = v.mapID
end
local function getPin(i)
local pin = pins[i]
if not pin then
pin = CreateFrame("Frame", nil, frame)
pin:EnableMouse(false)
pin:SetFrameLevel(frame:GetFrameLevel() + 1 + (i - 1) % LEVELS)
local texture = pin:CreateTexture(nil, "ARTWORK")
texture:SetAllPoints()
pin.texture = texture
pins[i] = pin
end
return pin
end
local function style(pin, node, size, alpha, close)
internal.Look(node, look, "minimap")
if close then
internal.Hollow(look)
end
local db = module.db
look.alpha = close and db.ringAlpha / 100 or look.just and select(2, internal.JustLook("minimap"))
or alpha
ns.MapPins.SetArt(pin, look)
pin:SetSize(size, size)
if pin.ring then
MinimapPins.PlaceRing(pin.ring, pin, size)
end
end
local function hidePins(from)
for i = from, #pins do
local pin = pins[i]
if pin.node then
pin.node = nil
pin:Hide()
end
end
end
local OVERLAP = 0.75
local placed = {}
local function overlaps(right, up, count, gap)
for i = 1, count, 2 do
local dr, du = placed[i] - right, placed[i + 1] - up
if dr * dr + du * du < gap * gap then
return true
end
end
return false
end
local function draw(v, restyle)
local db = module.db
local size, alpha = db.minimapSize, db.minimapAlpha / 100
local inset = size / 2
local nearby, nearYards, edge = db.nearby, db.nearYards, db.minimapEdge
local gap = size * OVERLAP
local shown, count = 0, 0
for i = 1, #near do
local node = near[i]
local right, up = ToMinimap(v, node.x, node.y)
local close = (node.kind == "herb" or node.kind == "ore") and (nearby == "all" or (nearby ~= "show"
and Distance(node.x, node.y, v.x, v.y, v.width, v.height) <= nearYards))
local inside = Inside(right, up, inset)
if not inside and edge and not close then
right, up = MinimapPins.ToEdge(right, up, inset)
inside = true
end
if inside and not (close and nearby == "hide") and not overlaps(right, up, count, gap) then
placed[count + 1], placed[count + 2] = right, up
count = count + 2
shown = shown + 1
local pin = getPin(shown)
if restyle or pin.node ~= node or pin.near ~= close then
pin.node, pin.near = node, close
style(pin, node, size, alpha, close)
pin:Show()
pin.right = nil
end
if pin.right ~= right or pin.up ~= up then
pin.right, pin.up = right, up
pin:SetPoint("CENTER", Minimap, "CENTER", right, up)
end
end
end
hidePins(shown + 1)
end
local restyle = true
local function onUpdate(_, elapsed)
sinceRefresh = sinceRefresh + elapsed
local due = sinceRefresh >= REFRESH
if not (due or redraw or moved()) then
return
end
local v = MinimapPins.View(zoneMap())
if not v then
hidePins(1)
return
end
if due or redraw or v.mapID ~= nearMap then
sinceRefresh = 0
findNear(v)
restyle = true
end
draw(v, restyle)
redraw, restyle = false, false
end
local wrapped
local function apply()
local on = module.enabled and module.db.minimap
if on and not frame then
frame = CreateFrame("Frame", nil, Minimap)
frame:SetAllPoints(Minimap)
frame:SetFrameLevel(Minimap:GetFrameLevel() + 4)
end
if not frame then
return
end
if on then
wrapped = wrapped or ns.Profiler.Wrap(module, onUpdate)
frame:SetScript("OnUpdate", wrapped)
frame:Show()
redraw, restyle = true, true
else
frame:SetScript("OnUpdate", nil)
frame:Hide()
hidePins(1)
near, nearMap = {}, nil
end
end
local function onZoom()
redraw = true
end
function internal.EnableMinimap()
apply()
module:On("MINIMAP_UPDATE_ZOOM", onZoom)
end
function internal.DisableMinimap()
apply()
end
internal.OnChanged(function()
if module.enabled then
apply()
end
end)
