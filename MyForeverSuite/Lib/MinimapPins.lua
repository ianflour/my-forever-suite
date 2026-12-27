local _, ns = ...
local sin, cos, pairs, next, type = math.sin, math.cos, pairs, next, type
local abs, max, sqrt, _G = math.abs, math.max, math.sqrt, _G
local Minimap, GetCVarBool, GetPlayerFacing, GetUnitSpeed = Minimap, GetCVarBool, GetPlayerFacing, GetUnitSpeed
local C_Minimap, GetCursorPosition = C_Minimap, GetCursorPosition
local readable = ns.IsReadable
local MinimapPins = {}
ns.MinimapPins = MinimapPins
local rotating
local listening = false
function MinimapPins.Rotating()
if not listening then
listening = true
ns.On("CVAR_UPDATE", function()
rotating = nil
end)
end
if rotating == nil then
rotating = GetCVarBool("rotateMinimap") and true or false
end
return rotating
end
local view = {}
function MinimapPins.View(mapID)
local x, y
mapID, x, y = ns.WorldMap.PlayerPosition(mapID)
if not mapID then
return nil
end
local width, height = ns.WorldMap.Size(mapID)
if not width then
return nil
end
local radius = C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
if not (radius and ns.IsNumber(radius) and radius > 0) then
return nil
end
local angle = 0
if MinimapPins.Rotating() then
angle = GetPlayerFacing and GetPlayerFacing()
if not (angle and readable(angle)) then
return nil
end
end
view.mapID, view.x, view.y, view.width, view.height = mapID, x, y, width, height
view.half = Minimap:GetWidth() / 2
view.scale = view.half / radius
view.angle = angle
return view
end
function MinimapPins.ToMinimap(v, x, y)
local east = (x - v.x) * v.width * v.scale
local north = (v.y - y) * v.height * v.scale
local c, s = cos(v.angle), sin(v.angle)
return east * c + north * s, north * c - east * s
end
function MinimapPins.FromMinimap(v, right, up)
local c, s = cos(v.angle), sin(v.angle)
local east, north = right * c - up * s, right * s + up * c
return v.x + east / (v.width * v.scale), v.y - north / (v.height * v.scale)
end
function MinimapPins.CursorOffset()
local x, y = GetCursorPosition()
local scale = Minimap:GetEffectiveScale()
local cx, cy = Minimap:GetCenter()
return x / scale - (cx or 0), y / scale - (cy or 0)
end
function MinimapPins.Square()
local shape = _G.GetMinimapShape and _G.GetMinimapShape()
return shape == "SQUARE"
end
local square = MinimapPins.Square
local shapeListeners = {}
function MinimapPins.OnShapeChanged(fn, on)
shapeListeners[fn] = on and true or nil
end
function MinimapPins.ShapeChanged()
for fn in pairs(shapeListeners) do
fn()
end
local LibStub = _G.LibStub
local icons = type(LibStub) == "table" and LibStub("LibDBIcon-1.0", true)
if icons and icons.SetButtonRadius and ns.IsNumber(icons.radius) then
icons:SetButtonRadius(icons.radius)
end
end
-- EllesmereUI's rectangular minimap shows only a band of the square map: it cuts the top and
-- bottom off by the same amount and sets that as the map's top and bottom hit insets.
local function crop()
local _, _, top, bottom = Minimap:GetHitRectInsets()
top, bottom = ns.IsNumber(top) and top or 0, ns.IsNumber(bottom) and bottom or 0
return max(top, bottom, 0)
end
MinimapPins.Crop = crop
function MinimapPins.Inside(right, up, inset)
local radius = Minimap:GetWidth() / 2 - (inset or 0)
if square() then
return abs(right) <= radius and abs(up) <= radius - crop()
end
return right * right + up * up <= radius * radius
end
function MinimapPins.ToEdge(right, up, inset)
local radius = Minimap:GetWidth() / 2 - (inset or 0)
if square() then
local tall = max(radius - crop(), 0)
local k
if right ~= 0 then
k = radius / abs(right)
end
if up ~= 0 and (not k or tall / abs(up) < k) then
k = tall / abs(up)
end
if not k then
return 0, 0
end
return right * k, up * k
end
local length = sqrt(right * right + up * up)
if length == 0 then
return 0, 0
end
return right * radius / length, up * radius / length
end
function MinimapPins.EachTracking(fn)
if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then
return
end
for i = 1, C_Minimap.GetNumTrackingTypes() do
local info = C_Minimap.GetTrackingInfo(i)
if type(info) == "table" then
fn(info, i)
end
end
end
local RING = "Interface\\Minimap\\MiniMap-TrackingBorder"
local RING_ICON, RING_FILE, RING_X, RING_Y = 24, 64, 19, 18
function MinimapPins.NewRing(frame)
local ring = frame:CreateTexture(nil, "OVERLAY")
ring:SetTexture(RING)
return ring
end
function MinimapPins.PlaceRing(ring, icon, size)
local k = size / RING_ICON
ring:SetSize(RING_FILE * k, RING_FILE * k)
ring:ClearAllPoints()
ring:SetPoint("TOPLEFT", icon, "CENTER", -RING_X * k, RING_Y * k)
end
function MinimapPins.NewMotion()
local lastFacing
return function()
local speed = GetUnitSpeed and GetUnitSpeed("player")
if not (ns.IsNumber(speed) and speed == 0) then
return true
end
if MinimapPins.Rotating() then
local facing = GetPlayerFacing and GetPlayerFacing()
if not (facing and readable(facing)) then
lastFacing = nil
return true
elseif facing ~= lastFacing then
lastFacing = facing
return true
end
end
return false
end
end
