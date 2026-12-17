local _, ns = ...
local ipairs, format, floor = ipairs, string.format, math.floor
local atan2, deg, rad, cos, sin = math.atan2, math.deg, math.rad, math.cos, math.sin
local CreateFrame, GetCursorPosition, GetBindingKey = CreateFrame, GetCursorPosition, GetBindingKey
local IsShiftKeyDown, IsInGroup = IsShiftKeyDown, IsInGroup
local L = ns.L
local module = ns.NewModule("TargetMarkers", L.TARGETMARKERS_DESC, {
enabled = false,
mouseover = true,
scale = 90,
})
module.title = L.TARGETMARKERS_TITLE
module.presets = { developer = { enabled = true } }
module.category = "units"
module.added = "1.3.0"
local BUTTON = "MyForeverSuiteMarkerButton"
local BINDING = "CLICK " .. BUTTON .. ":LeftButton"
BINDING_HEADER_MYFOREVERSUITE = ns.title
_G["BINDING_NAME_" .. BINDING] = L.TARGETMARKERS_BINDING
module.notice = {
ns.Gamepad.LimitedNotice(),
{
text = L.TARGETMARKERS_NO_KEY, description = L.TARGETMARKERS_NO_KEY_DESC,
button = L.TARGETMARKERS_BIND, fn = ns.Keys.OpenBindings,
shown = function() return module.db.enabled and not GetBindingKey(BINDING) end,
},
}
module.options = {
{ key = "mouseover", name = L.TARGETMARKERS_MOUSEOVER, description = L.TARGETMARKERS_MOUSEOVER_DESC },
{
key = "scale", name = L.TARGETMARKERS_SCALE, description = L.TARGETMARKERS_SCALE_DESC,
min = 50, max = 200, step = 10, format = "%d%%",
},
}
local ATLAS_BACKGROUND = "Radial_Wheel_BG"
local ATLAS_POINTER = "Radial_Wheel_Select_Pointer"
local ATLAS_DIVIDERS = "Radial_Wheel_Frame_Count_8"
local ATLAS_DIVIDERS_4 = "Radial_Wheel_Frame_Count_4"
local ATLAS_PICKED = "Radial_Wheel_Select_Wedge_Count_8"
local ATLAS_PICKED_4 = "Radial_Wheel_Select_Wedge_Count_4"
local SQUEEZE = 0.414
local GLOW_REACH = 100
local ATLAS_CLOSE = "Radial_Wheel_Icon_Close"
local ATLAS_CLOSE_PICKED = "Radial_Wheel_Select_Close"
local ATLAS_CLOSE_FALLBACK = "common-icon-redx"
local ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_%d"
local SIZE = 300
local ICON_SIZE, UNPICKED = 48, 0.9
local NAME_FONT, NAME_FALLBACK = "Game18Font", "GameFontHighlightLarge"
local RADIUS, MIDDLE = 0.35, 0.12
local LINE_COLOR = { 0.32, 0.29, 0.25, 0.9 }
local LINE_FROM, LINE_TO, LINE_WIDTH = 0.1, 0.52, 2
local REACH = 1600
local WORLD_IDS = "56327148"
local function placeAt(dx, dy, middle)
if dx * dx + dy * dy <= middle * middle then
return 0
end
local angle = (90 - deg(atan2(dy, dx))) % 360
return floor((angle + 22.5) / 45) % 8 + 1
end
local SNIPPET = [[
    local ring = control
    if not self:GetAttribute("on") then
        ring:Hide()
        return false
    end
    if down then
        if ring:IsShown() then
            ring:Hide()
            return false
        end
        ring:ClearAllPoints()
        ring:SetPoint("CENTER", "$cursor")
        ring:Show()
        if self:GetAttribute("mouseover") and SecureCmdOptionParse("[@mouseover,exists] 1") == "1" then
            self:SetAttribute("useOnKeyDown", true)
            self:SetAttribute("type", "target")
            self:SetAttribute("unit", "mouseover")
            return
        end
        return false
    end
    if not ring:IsShown() then
        return false
    end
    local fx, fy = ring:GetMousePosition()
    ring:Hide()
    if not fx then
        return false
    end
    local reach, middle = %d, %f * ring:GetAttribute("wheel")
    local dx, dy = (fx - 0.5) * reach, (fy - 0.5) * reach
    local place = 0
    if dx * dx + dy * dy > middle * middle then
        local angle = (90 - math.deg(math.atan2(dy, dx))) %% 360
        place = math.floor((angle + 22.5) / 45) %% 8 + 1
    end
    self:SetAttribute("useOnKeyDown", false)
    self:SetAttribute("action", place > 0 and "set" or "clear")
    if IsShiftKeyDown() then
        self:SetAttribute("type", "worldmarker")
        self:SetAttribute("marker", place > 0 and tonumber(strsub("%s", place, place)) or nil)
    else
        self:SetAttribute("type", "raidtarget")
        self:SetAttribute("unit", "target")
        self:SetAttribute("marker", place > 0 and place or nil)
    end
]]
local ring
local function underText(place, world)
if not world then
return ""
end
if place == 0 then
return L.TARGETMARKERS_CLEAR_ALL
end
return format(L.TARGETMARKERS_ON_GROUND, _G["RAID_TARGET_" .. place] or "")
end
local function drawPicked(frame)
local scale = frame:GetEffectiveScale()
local x, y = GetCursorPosition()
local cx, cy = frame:GetCenter()
if not cx then
return
end
local dx, dy = x / scale - cx, y / scale - cy
local place = placeAt(dx, dy, MIDDLE * ring.wheel)
local world = IsShiftKeyDown() and true or false
if place > 0 then
ring.pointer:SetRotation(atan2(dy, dx))
end
if place == ring.place and world == ring.world then
return
end
ring.place, ring.world = place, world
for i, icon in ipairs(ring.icons) do
local picked = i == place
local size = picked and ICON_SIZE or ICON_SIZE * UNPICKED
icon:SetSize(size, size)
ring.names[i]:SetScale(picked and 1 or UNPICKED)
end
ring.closePicked:SetShown(place == 0 and ring.hasClosePicked)
ring.pointer:SetShown(place > 0 and ring.hasPointer)
if ring.glow then
ring.glow:SetShown(place > 0)
if place > 0 then
local angle = ring.angles[place]
ring.glow:ClearAllPoints()
ring.glow:SetPoint("CENTER", cos(angle) * GLOW_REACH, sin(angle) * GLOW_REACH)
ring.glow:SetRotation(angle)
end
end
ring.label:SetText(underText(place, world))
end
local NAME_GAP_SIDE, NAME_GAP_END = 18, 12
local function placeName(name, icon, angle)
local quarter = math.pi / 4
name:ClearAllPoints()
if angle > quarter + 0.01 and angle < 3 * quarter - 0.01 then
name:SetPoint("BOTTOM", icon, "TOP", 0, NAME_GAP_END)
elseif angle >= 3 * quarter - 0.01 and angle <= 5 * quarter + 0.01 then
name:SetPoint("RIGHT", icon, "LEFT", -NAME_GAP_SIDE, 0)
elseif angle > 5 * quarter + 0.01 and angle < 7 * quarter - 0.01 then
name:SetPoint("TOP", icon, "BOTTOM", 0, -NAME_GAP_END)
else
name:SetPoint("LEFT", icon, "RIGHT", NAME_GAP_SIDE, 0)
end
end
local function drawDividers(art, wheel)
for k = 0, 7 do
local angle = rad(90 - 22.5 - k * 45)
local line = art:CreateLine(nil, "BORDER")
local r, g, b, a = LINE_COLOR[1], LINE_COLOR[2], LINE_COLOR[3], LINE_COLOR[4]
line:SetColorTexture(r, g, b, a)
line:SetThickness(LINE_WIDTH)
line:SetStartPoint("CENTER", art, cos(angle) * LINE_FROM * wheel, sin(angle) * LINE_FROM * wheel)
line:SetEndPoint("CENTER", art, cos(angle) * LINE_TO * wheel, sin(angle) * LINE_TO * wheel)
end
end
local function buildRing()
local frame = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
frame:SetSize(REACH, REACH)
frame:SetFrameStrata("DIALOG")
frame:Hide()
ring = { frame = frame, icons = {}, names = {}, angles = {} }
local art = CreateFrame("Frame", nil, frame)
art:SetPoint("CENTER")
local background = art:CreateTexture(nil, "BACKGROUND")
background:SetPoint("CENTER")
local wheel = SIZE
if ns.Frames.HasAtlas(ATLAS_BACKGROUND) then
background:SetAtlas(ATLAS_BACKGROUND, true)
wheel = background:GetWidth()
end
ring.wheel = wheel
art:SetSize(wheel, wheel)
frame:SetAttribute("wheel", wheel)
ring.pointer = art:CreateTexture(nil, "OVERLAY", nil, 2)
ring.pointer:SetPoint("CENTER")
ring.hasPointer = ns.Frames.HasAtlas(ATLAS_POINTER)
if ring.hasPointer then
ring.pointer:SetAtlas(ATLAS_POINTER, true)
end
ring.pointer:Hide()
if ns.Frames.HasAtlas(ATLAS_DIVIDERS) then
local dividers = art:CreateTexture(nil, "BORDER")
dividers:SetPoint("CENTER")
dividers:SetAtlas(ATLAS_DIVIDERS, true)
elseif ns.Frames.HasAtlas(ATLAS_DIVIDERS_4) then
for _, turn in ipairs({ 22.5, -22.5 }) do
local dividers = art:CreateTexture(nil, "BORDER")
dividers:SetPoint("CENTER")
dividers:SetAtlas(ATLAS_DIVIDERS_4, true)
dividers:SetRotation(rad(turn))
end
else
drawDividers(art, wheel)
end
if ns.Frames.HasAtlas(ATLAS_PICKED) then
ring.glow = art:CreateTexture(nil, "ARTWORK", nil, -1)
ring.glow:SetAtlas(ATLAS_PICKED, true)
ring.glow:Hide()
elseif ns.Frames.HasAtlas(ATLAS_PICKED_4) then
ring.glow = art:CreateTexture(nil, "ARTWORK", nil, -1)
ring.glow:SetAtlas(ATLAS_PICKED_4, true)
ring.glow:SetHeight(ring.glow:GetHeight() * SQUEEZE)
ring.glow:Hide()
end
for i = 1, 8 do
local icon = art:CreateTexture(nil, "ARTWORK")
icon:SetTexture(ICON:format(i))
icon:SetSize(ICON_SIZE * UNPICKED, ICON_SIZE * UNPICKED)
local angle = rad(90 - (i - 1) * 45) % (2 * math.pi)
icon:SetPoint("CENTER", cos(angle) * RADIUS * wheel, sin(angle) * RADIUS * wheel)
local name = art:CreateFontString(nil, "OVERLAY", _G[NAME_FONT] and NAME_FONT or NAME_FALLBACK)
name:SetText(_G["RAID_TARGET_" .. i] or "")
name:SetScale(UNPICKED)
placeName(name, icon, angle)
ring.icons[i], ring.names[i], ring.angles[i] = icon, name, angle
end
local close = art:CreateTexture(nil, "ARTWORK")
close:SetPoint("CENTER")
if ns.Frames.HasAtlas(ATLAS_CLOSE) then
close:SetAtlas(ATLAS_CLOSE, true)
else
close:SetAtlas(ATLAS_CLOSE_FALLBACK)
close:SetSize(ICON_SIZE * 0.6, ICON_SIZE * 0.6)
end
ring.closePicked = art:CreateTexture(nil, "ARTWORK", nil, -1)
ring.closePicked:SetPoint("CENTER")
ring.hasClosePicked = ns.Frames.HasAtlas(ATLAS_CLOSE_PICKED)
if ring.hasClosePicked then
ring.closePicked:SetAtlas(ATLAS_CLOSE_PICKED, true)
end
ring.closePicked:Hide()
ring.label = art:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ring.label:SetPoint("TOP", art, "BOTTOM", 0, -2)
ring.hint = art:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ring.hint:SetPoint("TOP", ring.label, "BOTTOM", 0, -2)
ring.hint:SetText(L.TARGETMARKERS_SHIFT_HINT)
frame:SetScript("OnShow", function(self)
ring.place, ring.world = nil, nil
ring.hint:SetShown(IsInGroup() and true or false)
drawPicked(self)
end)
frame:SetScript("OnUpdate", drawPicked)
local button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
button:RegisterForClicks("AnyDown", "AnyUp")
frame:WrapScript(button, "OnClick", format(SNIPPET, REACH, MIDDLE, WORLD_IDS))
ring.button = button
end
local function apply()
ns.AfterCombat(function()
local on = module.enabled
if on and not ring then
buildRing()
end
if not ring then
return
end
ring.button:SetAttribute("on", on)
ring.button:SetAttribute("mouseover", module.db.mouseover)
ring.frame:SetScale(module.db.scale / 100)
if not on then
ring.frame:Hide()
end
end)
end
function module:OnEnable()
apply()
end
function module:OnDisable()
apply()
end
function module:OnOptionChanged()
apply()
end
