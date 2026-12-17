local _, ns = ...
local ipairs = ipairs
local L = ns.L
local module = ns.NewModule("HideMenuBars", L.HIDEMENUBARS_DESC, {
enabled = false,
bags = true,
micro = true,
status = false,
stance = false,
mouseover = true,
})
module.title = L.HIDEMENUBARS_TITLE
module.category = "interface"
module.added = "1.8.0"
module.notice = ns.Gamepad.HidesNotice()
module.options = {
{ key = "bags", name = L.HIDEMENUBARS_BAGS, description = L.HIDEMENUBARS_BAGS_DESC },
{ key = "micro", name = L.HIDEMENUBARS_MICRO, description = L.HIDEMENUBARS_MICRO_DESC },
{ key = "status", name = L.HIDEMENUBARS_STATUS, description = L.HIDEMENUBARS_STATUS_DESC, added = "1.11.0" },
{ key = "stance", name = L.HIDEMENUBARS_STANCE, description = L.HIDEMENUBARS_STANCE_DESC, added = "1.12.0" },
{ key = "mouseover", name = L.HIDEMENUBARS_MOUSEOVER, description = L.HIDEMENUBARS_MOUSEOVER_DESC },
}
local WATCH = 0.2
local DEPTH = 3
local bars = {
{ key = "bags", frame = function() return BagsBar end },
{ key = "micro", frame = function() return MicroMenu end },
{ key = "status", frame = function() return MainStatusTrackingBarContainer end, contents = true },
{ key = "status", frame = function() return SecondaryStatusTrackingBarContainer end, contents = true },
-- The stance bar's buttons are protected: hidden by alpha (allowed in combat), and made unclickable
-- only after combat (setMouse goes through ns.AfterCombat). Key bindings keep working.
{ key = "stance", frame = function() return StanceBar or StanceBarFrame or ShapeshiftBarFrame end },
}
local function setAlpha(bar, frame, alpha)
if not bar.contents then
frame:SetAlpha(alpha)
return
end
for _, child in ipairs({ frame:GetChildren() }) do
if child ~= frame.Selection then
child:SetAlpha(alpha)
end
end
for _, region in ipairs({ frame:GetRegions() }) do
region:SetAlpha(alpha)
end
end
for _, bar in ipairs(bars) do
bar.over = false
bar.mouseOff = false
bar.watch = ns.Frames.Timer(module)
end
function module:IsAvailable()
for _, bar in ipairs(bars) do
local frame = bar.frame()
if frame and frame.SetAlpha then
return true
end
end
return false
end
local function collect(frame, skip, list, depth)
for _, child in ipairs({ frame:GetChildren() }) do
if child ~= skip then
if child.IsMouseEnabled and child:IsMouseEnabled() and child.HookScript then
list[#list + 1] = child
end
if depth > 1 then
collect(child, skip, list, depth - 1)
end
end
end
end
local apply
local function setMouse(bar)
local want = module.enabled and module.db[bar.key] and not module.db.mouseover
if want == bar.mouseOff then
return
end
bar.mouseOff = want
for _, button in ipairs(bar.buttons) do
button:EnableMouse(not want)
end
end
function apply(bar)
local frame = bar.frame()
if not (frame and bar.buttons) then
return
end
local hide = module.enabled and module.db[bar.key] and not ns.EditMode.BlizzardActive()
and not (module.db.mouseover and bar.over)
setAlpha(bar, frame, hide and 0 or 1)
ns.AfterCombat(function() setMouse(bar) end)
end
local function applyAll()
for _, bar in ipairs(bars) do
apply(bar)
end
end
local function check(bar)
local frame = bar.frame()
if module.db.mouseover and frame and frame:IsMouseOver() then
bar.watch:Start(WATCH, function() check(bar) end)
return
end
bar.over = false
apply(bar)
end
local function onEnter(bar)
if module.db.mouseover and module.db[bar.key] and not bar.over then
bar.over = true
apply(bar)
bar.watch:Start(WATCH, function() check(bar) end)
end
end
function module:OnEnable()
for _, bar in ipairs(bars) do
local frame = bar.frame()
if frame and frame.SetAlpha and not bar.buttons then
bar.buttons = {}
collect(frame, frame.Selection, bar.buttons, DEPTH)
for _, button in ipairs(bar.buttons) do
self:HookScript(button, "OnEnter", function() onEnter(bar) end)
end
end
end
if EditModeManagerFrame then
self:HookScript(EditModeManagerFrame, "OnShow", applyAll)
self:HookScript(EditModeManagerFrame, "OnHide", applyAll)
end
applyAll()
end
local function reset()
for _, bar in ipairs(bars) do
bar.over = false
bar.watch:Cancel()
end
applyAll()
end
function module:OnDisable()
reset()
end
function module:OnOptionChanged()
reset()
end
