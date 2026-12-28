local _, ns = ...
local _G, setmetatable = _G, setmetatable
local InCombatLockdown = InCombatLockdown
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
-- Shows and hides at once (no fade): HOLD seconds after the mouse leaves.
local HOLD = 1
local POLL = 0.1
local watcher
local saved = setmetatable({}, { __mode = "k" })
local alpha = 1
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
local function fadeTo(value)
if alpha ~= value then
set(value)
end
end
-- Walks GetChildren()'s results without packing them into a new table ten times a second.
local function anyOver(window, ...)
if window == nil then
return false
end
if window:IsVisible() and window:IsMouseOver() then
return true
end
local source = window.SourceWindow
if source and source.IsVisible and source:IsVisible() and source:IsMouseOver() then
return true
end
return anyOver(...)
end
local function mouseOver(frame)
return anyOver(frame:GetChildren())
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
alpha, away = show and 1 or 0, show and 0 or HOLD
set(alpha)
watcher:SetShown(frame:IsShown())
end
function module:OnEnable()
if not watcher then
watcher = ns.Frames.Watcher(self, POLL, poll)
end
ns.AddOns.WhenLoaded(ADDON, attach)
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, attach)
watcher:Hide()
alpha = 1
local frame = meter()
if frame and saved[frame] ~= nil then
frame:SetAlpha(saved[frame])
saved[frame] = nil
end
end
