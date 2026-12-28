local _, ns = ...
local _G, ipairs, setmetatable = _G, ipairs, setmetatable
local InCombatLockdown = InCombatLockdown
local UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax = UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax
local L = ns.L
local module = ns.NewModule("HideUnitFrames", L.HIDEUNITFRAMES_DESC, {
enabled = false,
player = true,
target = true,
combat = true,
hurt = true,
alpha = 0,
})
module.title = L.HIDEUNITFRAMES_TITLE
module.category = "units"
module.added = "1.10.0"
module.notice = ns.Gamepad.LimitedNotice()
module.options = {
{ key = "player", name = L.HIDEUNITFRAMES_PLAYER, description = L.HIDEUNITFRAMES_PLAYER_DESC },
{ key = "target", name = L.HIDEUNITFRAMES_TARGET, description = L.HIDEUNITFRAMES_TARGET_DESC },
{ key = "combat", name = L.HIDEUNITFRAMES_COMBAT, description = L.HIDEUNITFRAMES_COMBAT_DESC },
{ key = "hurt", name = L.HIDEUNITFRAMES_HURT, description = L.HIDEUNITFRAMES_HURT_DESC,
requires = "player" },
{ key = "alpha", name = L.HIDEUNITFRAMES_ALPHA, description = L.HIDEUNITFRAMES_ALPHA_DESC,
min = 0, max = 90, step = 5, format = "%d%%" },
}
-- Shows and hides at once (no fade): HOLD seconds after the mouse leaves.
local HOLD = 1
local POLL = 0.1
local MANA = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
local frames = {
{ key = "player", frame = function() return _G.PlayerFrame end },
{ key = "target", frame = function() return _G.TargetFrame end },
}
for _, entry in ipairs(frames) do
entry.alpha, entry.goal, entry.away = 1, 1, HOLD
end
local watcher
local saved = setmetatable({}, { __mode = "k" })
function module:IsAvailable()
local player = _G.PlayerFrame
return player ~= nil and player.SetAlpha ~= nil
end
local function over(region)
return region and region.IsVisible and region:IsVisible() and ns.IsTrue(region:IsMouseOver())
end
-- Over any of the given frames: walks GetChildren()'s results without packing them into a new
-- table ten times a second.
local function anyOver(child, ...)
if child == nil then
return false
end
if over(child) then
return true
end
return anyOver(...)
end
local function mouseOver(entry, frame)
if ns.IsTrue(frame:IsMouseOver()) then
return true
end
if anyOver(frame:GetChildren()) then
return true
end
if entry.key == "target" then
local content = frame.TargetFrameContent
local contextual = content and content.TargetFrameContentContextual
local auras = contextual and contextual.Auras
if auras and auras.GetChildren and auras:IsVisible() and anyOver(auras:GetChildren()) then
return true
end
end
return false
end
local function hurt()
local health, most = UnitHealth("player"), UnitHealthMax("player")
if ns.IsNumber(health) and ns.IsNumber(most) and health < most then
return true
end
local mana, full = UnitPower("player", MANA), UnitPowerMax("player", MANA)
return ns.IsNumber(mana) and ns.IsNumber(full) and full > 0 and mana < full
end
local function hidden()
return (module.db.alpha or 0) / 100
end
local function wanted(entry, frame)
local db = module.db
return ns.EditMode.BlizzardActive() or ns.Gamepad.On()
or (db.combat and InCombatLockdown())
or (entry.key == "player" and db.hurt and hurt())
or mouseOver(entry, frame)
end
local function set(entry, value)
entry.alpha = value
local frame = entry.frame()
if frame and saved[frame] ~= nil then
frame:SetAlpha(value)
end
end
local function fadeTo(entry, value)
entry.goal = value
if entry.alpha ~= value then
set(entry, value)
end
end
local function poll()
for _, entry in ipairs(frames) do
local frame = entry.frame()
if frame and saved[frame] ~= nil and frame:IsVisible() then
if wanted(entry, frame) then
entry.away = 0
fadeTo(entry, 1)
else
entry.away = entry.away + POLL
if entry.away >= HOLD then
fadeTo(entry, hidden())
end
end
end
end
end
local function release(entry)
local frame = entry.frame()
if frame and saved[frame] ~= nil then
frame:SetAlpha(saved[frame])
saved[frame] = nil
end
entry.alpha, entry.goal, entry.away = 1, 1, HOLD
end
local function apply()
for _, entry in ipairs(frames) do
local frame = entry.frame()
if module.db[entry.key] and frame and frame.SetAlpha then
if saved[frame] == nil then
saved[frame] = frame:GetAlpha()
end
local show = wanted(entry, frame)
local value = show and 1 or hidden()
entry.alpha, entry.goal, entry.away = value, value, show and 0 or HOLD
frame:SetAlpha(value)
else
release(entry)
end
end
end
function module:OnEnable()
if not watcher then
watcher = ns.Frames.Watcher(self, POLL, poll)
end
apply()
watcher:Show()
end
function module:OnDisable()
watcher:Hide()
for _, entry in ipairs(frames) do
release(entry)
end
end
function module:OnOptionChanged()
if self.enabled and watcher then
apply()
end
end
