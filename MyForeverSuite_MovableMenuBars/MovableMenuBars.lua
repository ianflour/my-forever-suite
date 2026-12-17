local _, ns = ...
local ipairs, type = ipairs, type
local CreateFrame, UIParent, InCombatLockdown, C_Timer = CreateFrame, UIParent, InCombatLockdown, C_Timer
local L = ns.L
-- Move the micro menu and the bag bar anywhere, and scale them, in the suite's Layout Mode, the
-- way action bars move. Only the bars' anchors and scale change: nothing is written into
-- Blizzard's frames, so nothing gets tainted. When the game puts a bar back in its place (Edit
-- Mode applying its layout), a post-hook moves it to yours again. Reset gives the game's place back.
local module = ns.NewModule("MovableMenuBars", L.MOVABLEMENUBARS_DESC, {
-- On by default: a bar is only taken over once you move it in Layout Mode.
enabled = true,
micro = true,
bags = true,
positions = {},
})
module.title = L.MOVABLEMENUBARS_TITLE
module.category = "interface"
module.added = "1.12.0"
module.options = {
{ key = "micro", name = L.MOVABLEMENUBARS_MICRO, description = L.MOVABLEMENUBARS_MICRO_DESC },
{ key = "bags", name = L.MOVABLEMENUBARS_BAGS, description = L.MOVABLEMENUBARS_BAGS_DESC },
}
local BARS = {
{ key = "micro", label = L.MOVABLEMENUBARS_MICRO, frame = function() return _G.MicroMenuContainer or _G.MicroMenu end },
{ key = "bags", label = L.MOVABLEMENUBARS_BAGS, frame = function() return _G.BagsBar end },
}
module.bars = BARS
local function position(bar)
local positions = module.db.positions
local pos = positions[bar.key]
if type(pos) ~= "table" then
pos = {}
positions[bar.key] = pos
end
return pos
end
local function wanted(bar)
return module.enabled and module.db[bar.key] and bar.frame() ~= nil
end
local function moved(bar)
local pos = position(bar)
return wanted(bar) and pos.x ~= nil and pos.y ~= nil
end
local function ratio(frame)
return UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
end
-- The stand-in Layout Mode drags: as big as the bar and where it is.
local function syncHolder(bar)
local frame, holder = bar.frame(), bar.holder
if not (frame and holder) then
return
end
local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
holder:SetSize(math.max(frame:GetWidth() * scale, 16), math.max(frame:GetHeight() * scale, 16))
local pos = position(bar)
if moved(bar) then
ns.EditMode.Place(holder, pos.x, pos.y)
else
local cx, cy = frame:GetCenter()
local ux, uy = UIParent:GetCenter()
if cx and cy and ux and uy then
holder:ClearAllPoints()
holder:SetPoint("CENTER", UIParent, "CENTER", cx * scale - ux, cy * scale - uy)
end
end
end
local function protectedNow(frame)
return InCombatLockdown() and frame.IsProtected and frame:IsProtected()
end
local apply
local function restore(bar)
local frame = bar.frame()
if not (frame and bar.taken) then
return
end
if protectedNow(frame) then
ns.AfterCombat(function() restore(bar) end)
return
end
bar.applying = true
if bar.original and bar.original[1] then
ns.Frames.SetPoints(frame, bar.original)
end
if bar.baseScale then
frame:SetScale(bar.baseScale)
end
bar.applying = false
bar.taken = false
syncHolder(bar)
end
function apply(bar)
local frame = bar.frame()
if not frame then
return
end
if not moved(bar) then
restore(bar)
return
end
if protectedNow(frame) then
ns.AfterCombat(function() apply(bar) end)
return
end
if not bar.taken then
bar.original = ns.Frames.GetPoints(frame)
bar.baseScale = frame:GetScale()
end
local pos = position(bar)
bar.applying = true
frame:SetScale(bar.baseScale * (pos.scale or 100) / 100)
local r = ratio(frame)
frame:ClearAllPoints()
frame:SetPoint("CENTER", UIParent, "CENTER", pos.x * r, pos.y * r)
bar.applying = false
bar.taken = true
syncHolder(bar)
end
module.apply = apply
-- The game moved or rescaled the bar (Edit Mode's layout, a size change): keep its new place
-- and size as what Reset goes back to, and put the bar back where you put it.
-- The game often sets two points in a row: wait until it's done (next frame), then take its
-- whole anchor as the new default and move the bar back.
local function gameMoved(bar)
if bar.applying then
return
end
if not bar.taken then
syncHolder(bar)
return
end
if bar.pending then
return
end
bar.pending = true
C_Timer.After(0, function()
bar.pending = false
if bar.taken and not bar.applying and moved(bar) then
bar.original = ns.Frames.GetPoints(bar.frame())
apply(bar)
end
end)
end
local function gameScaled(bar)
if bar.applying or not bar.taken then
syncHolder(bar)
return
end
bar.baseScale = bar.frame():GetScale()
apply(bar)
end
local function register(bar)
if not wanted(bar) then
if bar.holder then
ns.EditMode.Unregister(bar.holder)
bar.holder:Hide()
end
restore(bar)
return
end
local frame = bar.frame()
if not bar.holder then
bar.holder = CreateFrame("Frame", nil, UIParent)
bar.holder:SetSize(16, 16)
end
bar.holder:Show()
if not bar.hooked then
bar.hooked = true
module:Hook(frame, "SetPoint", function() gameMoved(bar) end)
module:Hook(frame, "SetScale", function() gameScaled(bar) end)
module:HookScript(frame, "OnSizeChanged", function() syncHolder(bar) end)
-- Blizzard's Edit Mode places its bars through ApplySystemAnchor: after it has (a frame
-- later, outside its secure call), put the bar back where you put it.
if frame.ApplySystemAnchor then
module:Hook(frame, "ApplySystemAnchor", function()
C_Timer.After(0, function()
if moved(bar) then
apply(bar)
end
end)
end)
end
end
ns.EditMode.Register(bar.holder, bar.label, function(x, y)
local pos = position(bar)
pos.x, pos.y = x, y
apply(bar)
end, {
onChange = function() syncHolder(bar) end,
reset = function()
local pos = position(bar)
pos.x, pos.y, pos.scale = nil, nil, nil
restore(bar)
ns.EditMode.Refresh()
end,
scale = {
min = 50, max = 200, step = 5, format = "%d%%",
get = function() return position(bar).scale or 100 end,
set = function(value)
local pos = position(bar)
pos.scale = value
if not moved(bar) then
-- Scaling an unmoved bar takes it over where it stands.
local cx, cy = bar.holder:GetCenter()
local ux, uy = UIParent:GetCenter()
if cx and cy and ux and uy then
pos.x, pos.y = cx - ux, cy - uy
end
end
apply(bar)
end,
},
})
syncHolder(bar)
apply(bar)
end
local function refresh()
for _, bar in ipairs(BARS) do
register(bar)
end
end
function module:IsAvailable()
for _, bar in ipairs(BARS) do
if bar.frame() then
return true
end
end
return false
end
function module:OnEnable()
refresh()
self:On("PLAYER_ENTERING_WORLD", function()
refresh()
-- Edit Mode lays the bars out a little after a loading screen: once more after it.
C_Timer.After(1, refresh)
end)
self:On("EDIT_MODE_LAYOUTS_UPDATED", function() C_Timer.After(0, refresh) end)
self:On("UI_SCALE_CHANGED", refresh)
self:On("DISPLAY_SIZE_CHANGED", refresh)
end
function module:OnDisable()
for _, bar in ipairs(BARS) do
if bar.holder then
ns.EditMode.Unregister(bar.holder)
bar.holder:Hide()
end
restore(bar)
end
end
function module:OnOptionChanged()
refresh()
end
