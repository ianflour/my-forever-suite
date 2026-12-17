local _, ns = ...
local format, max = string.format, math.max
local CreateFrame, UIParent = CreateFrame, UIParent
local L = ns.L
local module = ns.NewModule("MovableFramerate", L.MOVABLEFRAMERATE_DESC, {
enabled = false,
moved = false,
x = 0,
y = 0,
scale = 100,
})
module.title = L.MOVABLEFRAMERATE_TITLE
module.category = "interface"
local ADDON = "Blizzard_FramerateFrame"
local SAMPLE = 144
local holder
local baseScale
local original
local ready = false
local function point()
if not module.db.moved then
return (FramerateFrame:GetPoint(1)) or "CENTER"
end
local cx = holder:GetCenter()
if cx and cx > UIParent:GetWidth() / 2 then
return "RIGHT"
end
return "LEFT"
end
local function layout()
if not ready then
return
end
local ratio = FramerateFrame:GetEffectiveScale() / holder:GetEffectiveScale()
holder.inner:SetScale(ratio)
local _, size = holder.sample:GetFont()
holder:SetSize(max(holder.sample:GetStringWidth(), 1) * ratio,
max(holder.sample:GetStringHeight(), size or 12) * ratio)
local at = point()
if module.db.moved then
FramerateFrame:ClearAllPoints()
FramerateFrame:SetPoint(at, holder, at)
else
holder:ClearAllPoints()
holder:SetPoint(at, FramerateFrame, at)
end
holder.sample:ClearAllPoints()
holder.sample:SetPoint(at)
end
local function applyScale()
FramerateFrame:SetScale(baseScale * module.db.scale / 100)
layout()
end
local function restoreAnchor()
if original then
ns.Frames.SetPoints(FramerateFrame, original)
end
if MicroMenu and MicroMenu.UpdateFramerateFrameAnchor and MicroMenuContainer
and MicroMenuContainer.GetPosition then
MicroMenu:UpdateFramerateFrameAnchor(MicroMenuContainer:GetPosition())
end
end
local function showSample(active)
if holder then
layout()
holder.sample:SetShown(active and not FramerateFrame:IsShown())
end
end
local function updateSample()
showSample(ns.EditMode.IsActive())
end
local function newHolder()
local f = CreateFrame("Frame", nil, UIParent)
f:SetSize(1, 1)
f.inner = CreateFrame("Frame", nil, f)
f.inner:SetAllPoints()
f.sample = f.inner:CreateFontString(nil, "ARTWORK", "SystemFont_Shadow_Med1")
f.sample:SetText((FRAMERATE_LABEL or "") .. format("%.1f", SAMPLE))
f.sample:Hide()
return f
end
local function moved(x, y)
module.db.moved, module.db.x, module.db.y = true, x, y
layout()
end
local function resetPosition()
module.db.moved, module.db.x, module.db.y = nil, nil, nil
if ready then
restoreAnchor()
layout()
end
end
local editModeOptions = {
onChange = showSample,
reset = resetPosition,
scale = {
min = 50, max = 200, step = 10, format = "%d%%",
get = function() return module.db.scale end,
set = function(value)
module.db.scale = value
if ready then
applyScale()
end
end,
},
}
local function setup()
if not FramerateFrame or not module.enabled then
return
end
holder = holder or newHolder()
baseScale = baseScale or FramerateFrame:GetScale()
if not original then
local points = ns.Frames.GetPoints(FramerateFrame)
if points[1] then
original = points
end
end
ready = true
holder:Show()
if module.db.moved then
ns.EditMode.Place(holder, module.db.x, module.db.y)
end
applyScale()
module:Hook(FramerateFrame, "UpdatePosition", layout)
module:HookScript(FramerateFrame, "OnShow", updateSample)
module:HookScript(FramerateFrame, "OnHide", updateSample)
module:On("UI_SCALE_CHANGED", layout)
module:On("DISPLAY_SIZE_CHANGED", layout)
ns.EditMode.Register(holder, L.MOVABLEFRAMERATE_TITLE, moved, editModeOptions)
end
function module:OnEnable()
ns.AddOns.WhenLoaded(ADDON, setup)
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, setup)
if not ready then
return
end
ready = false
ns.EditMode.Unregister(holder)
holder.sample:Hide()
holder:ClearAllPoints()
holder:Hide()
FramerateFrame:SetScale(baseScale)
restoreAnchor()
end
