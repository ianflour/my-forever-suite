local _, ns = ...
local _G, ipairs, setmetatable = _G, ipairs, setmetatable
local CreateFrame, InCombatLockdown = CreateFrame, InCombatLockdown
local L = ns.L
local module = ns.NewModule("HideDamageMeter", L.HIDEDAMAGEMETER_DESC, {
enabled = false,
combat = true,
})
module.title = L.HIDEDAMAGEMETER_TITLE
module.category = "interface"
module.presets = { developer = { enabled = true } }
module.added = "1.10.0"
module.notice = ns.Gamepad.LimitedNotice()
module.options = {
{ key = "combat", name = L.HIDEDAMAGEMETER_COMBAT, description = L.HIDEDAMAGEMETER_COMBAT_DESC },
}
local ADDON = "Blizzard_DamageMeter"
local FADE_IN, FADE_OUT, HOLD = 0.15, 0.2, 1
local POLL = 0.1
local watcher
local fader
local saved = setmetatable({}, { __mode = "k" })
local alpha, goal = 1, 1
local away = 0
local function meter()
return _G.DamageMeter
end
function module:IsAvailable()
return _G.C_DamageMeter ~= nil
end
local function set(value)
alpha = value
local frame = meter()
if frame and saved[frame] ~= nil then
frame:SetAlpha(value)
end
end
local function onFade(self, elapsed)
local step = elapsed / (goal > alpha and FADE_IN or FADE_OUT)
if goal > alpha then
set(alpha + step < goal and alpha + step or goal)
else
set(alpha - step > goal and alpha - step or goal)
end
if alpha == goal then
self:Hide()
end
end
local function fadeTo(value)
goal = value
if alpha ~= value then
set(value)
end
if fader then
fader:Hide()
end
end
local function mouseOver(frame)
for _, window in ipairs({ frame:GetChildren() }) do
if window:IsVisible() and window:IsMouseOver() then
return true
end
local source = window.SourceWindow
if source and source.IsVisible and source:IsVisible() and source:IsMouseOver() then
return true
end
end
return false
end
local function wanted(frame)
return ns.EditMode.BlizzardActive() or ns.Gamepad.On()
or (module.db.combat and InCombatLockdown())
or mouseOver(frame)
end
local function poll()
local frame = meter()
if not frame then
return
end
if wanted(frame) then
away = 0
fadeTo(1)
else
away = away + POLL
if away >= HOLD then
fadeTo(0)
end
end
end
local function onShow()
if module.enabled then
poll()
watcher:Show()
end
end
local function onHide()
watcher:Hide()
end
local function attach()
local frame = meter()
if not (module.enabled and frame and frame.SetAlpha) or saved[frame] ~= nil then
return
end
saved[frame] = frame:GetAlpha()
module:HookScript(frame, "OnShow", onShow)
module:HookScript(frame, "OnHide", onHide)
local show = wanted(frame)
alpha, goal, away = show and 1 or 0, show and 1 or 0, show and 0 or HOLD
set(alpha)
watcher:SetShown(frame:IsShown())
end
function module:OnEnable()
if not watcher then
watcher = ns.Frames.Watcher(self, POLL, poll)
fader = CreateFrame("Frame")
fader:Hide()
fader:SetScript("OnUpdate", ns.Profiler.Wrap(self, onFade))
end
ns.AddOns.WhenLoaded(ADDON, attach)
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, attach)
watcher:Hide()
fader:Hide()
alpha, goal = 1, 1
local frame = meter()
if frame and saved[frame] ~= nil then
frame:SetAlpha(saved[frame])
saved[frame] = nil
end
end
