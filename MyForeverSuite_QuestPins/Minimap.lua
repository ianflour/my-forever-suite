local _, ns = ...
-- Quest pins on the minimap: the ones within its view, with a tooltip on mouse-over.
local ipairs, sort = ipairs, table.sort
local CreateFrame, Minimap, C_Map, GameTooltip = CreateFrame, Minimap, C_Map, GameTooltip
local module = ns.modules.QuestPins
local internal = module.internal
local MinimapPins = ns.MinimapPins
local ToMinimap, Inside = MinimapPins.ToMinimap, MinimapPins.Inside
local REFRESH = 1
local OVERLAP = 0.6
local frame
local shown = {}
local since = REFRESH
local redraw = true
local moved = MinimapPins.NewMotion()
local function zoneMap()
local best = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
if not (ns.IsNumber(best) and best) then
return nil
end
return ns.WorldMap.Zone(best) or best
end
internal.ZoneMap = zoneMap
local function onEnter(self)
if self.pin then
ns.MapTooltip.Show(self, internal.Title(self.pin), internal.Lines(self.pin))
end
end
local function onLeave(self)
if GameTooltip:IsOwned(self) then
GameTooltip:Hide()
end
end
local function getPin(i)
local pin = shown[i]
if not pin then
pin = CreateFrame("Frame", nil, frame)
pin.texture = pin:CreateTexture(nil, "ARTWORK")
pin.texture:SetAllPoints()
pin:EnableMouse(true)
pin:SetScript("OnEnter", onEnter)
pin:SetScript("OnLeave", onLeave)
shown[i] = pin
end
return pin
end
local function hideFrom(i)
for n = i, #shown do
local pin = shown[n]
if pin.pin then
pin.pin = nil
pin:Hide()
end
end
end
local order = {}
local function byRank(a, b)
local ra, rb = internal.RANK[a.kind], internal.RANK[b.kind]
if ra ~= rb then
return ra > rb
end
return a.entity < b.entity
end
local placed = {}
-- The zone's pin list is cached and replaced by a new table when it changes, so it is only
-- copied and sorted again then, not on every frame the player moves.
local sortedFrom
local function draw(v)
local db = module.db
local size = db.minimapSize
local inset = size / 2
local gap = size * OVERLAP
local pins = internal.Pins(v.mapID)
if pins ~= sortedFrom then
sortedFrom = pins
for i = #order, 1, -1 do
order[i] = nil
end
for _, pin in ipairs(pins) do
order[#order + 1] = pin
end
sort(order, byRank)
end
local count, used = 0, 0
for _, pin in ipairs(order) do
local right, up = ToMinimap(v, pin.x, pin.y)
if Inside(right, up, inset) then
local clear = true
for i = 1, count, 2 do
local dr, du = placed[i] - right, placed[i + 1] - up
if dr * dr + du * du < gap * gap then
clear = false
break
end
end
if clear then
placed[count + 1], placed[count + 2] = right, up
count = count + 2
used = used + 1
local frame = getPin(used)
if frame.pin ~= pin then
frame.pin = pin
local art = internal.ART[pin.kind]
ns.MapPins.SetArt(frame, art)
local small = internal.RANK[pin.kind] < 3
local edge = small and size * 0.8 or size
frame:SetSize(edge, edge)
frame:SetFrameLevel(Minimap:GetFrameLevel() + 5 + (small and 0 or 2))
frame:Show()
end
frame:ClearAllPoints()
frame:SetPoint("CENTER", Minimap, "CENTER", right, up)
end
end
end
hideFrom(used + 1)
end
local function onUpdate(_, elapsed)
since = since + elapsed
if not (since >= REFRESH or redraw or moved()) then
return
end
since, redraw = 0, false
local v = MinimapPins.View(zoneMap())
if not v then
hideFrom(1)
return
end
draw(v)
end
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
frame:SetScript("OnUpdate", ns.Profiler.Wrap(module, onUpdate))
frame:Show()
redraw = true
else
frame:SetScript("OnUpdate", nil)
frame:Hide()
hideFrom(1)
end
end
function internal.EnableMinimap()
apply()
module:On("MINIMAP_UPDATE_ZOOM", function() redraw = true end)
end
function internal.DisableMinimap()
apply()
end
internal.OnChanged(function()
redraw = true
if module.enabled then
apply()
end
end)
