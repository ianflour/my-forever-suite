local _, ns = ...
local _G, ipairs, pairs, setmetatable = _G, ipairs, pairs, setmetatable
local CreateFrame, GetActionInfo, InCombatLockdown = CreateFrame, GetActionInfo, InCombatLockdown
local C_ActionBar, GetActionText, EventRegistry = C_ActionBar, GetActionText, EventRegistry
local GetBindingKey = GetBindingKey
local ActionButtons = {}
ns.ActionButtons = ActionButtons
local readable = ns.IsReadable
local BARS = {
"ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
"MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button",
"MultiBar7Button",
}
local BUTTONS = 12
local LEVELS_ABOVE = 20
local PAD_BARS = { "topBar", "leftBar", "rightBar", "bottomBar", "stanceBar" }
local function eachPadButton(fn)
local frame = GamepadMainActionBarFrame
local unit = frame and frame.PageUnit
local bars = unit and unit.actionBars
if not bars then
return
end
for bar, key in ipairs(PAD_BARS) do
local buttons = bars[key] and bars[key].actionButtons
if buttons then
for index, button in ipairs(buttons) do
fn(button, bar, index)
end
end
end
end
-- Action bar addons that build their own buttons. Each name pattern takes the button's number;
-- every one keeps the button's action slot in button.action, as the game's buttons do.
-- ElvUI: ElvUI_Bar<bar>Button<index>. Bartender4, Dominos, EllesmereUI: one running number.
local ADDON_BARS = {
{ addon = "ElvUI", bars = 15, name = function(bar, index) return "ElvUI_Bar" .. bar .. "Button" .. index end },
{ addon = "Bartender4", total = 180, prefix = "BT4Button" },
{ addon = "Dominos", total = 168, prefix = "DominosActionButton" },
{ addon = "EllesmereUIActionBars", total = 180, prefix = "EABButton" },
}
local function addonLoaded(name)
local C = _G.C_AddOns
return C and C.IsAddOnLoaded and C.IsAddOnLoaded(name) and true or false
end
local function eachAddonButton(fn)
for _, source in ipairs(ADDON_BARS) do
if addonLoaded(source.addon) then
if source.bars then
for bar = 1, source.bars do
for index = 1, BUTTONS do
local button = _G[source.name(bar, index)]
if button then
fn(button, bar, index)
end
end
end
else
for n = 1, source.total do
local button = _G[source.prefix .. n]
if button then
fn(button, (n - 1 - (n - 1) % BUTTONS) / BUTTONS + 1, (n - 1) % BUTTONS + 1)
end
end
end
end
end
end
function ActionButtons.EachBar(fn)
for bar, prefix in ipairs(BARS) do
for index = 1, BUTTONS do
local button = _G[prefix .. index]
if button then
fn(button, bar, index)
end
end
end
eachAddonButton(fn)
end
function ActionButtons.Each(fn, all)
local pad = ns.Gamepad.On()
if all or not pad then
ActionButtons.EachBar(fn)
end
if all or pad then
eachPadButton(fn)
end
end
local watchers = {}
local watching = false
function ActionButtons.Watch(module, fn)
watchers[module] = fn
if watching or not ns.Gamepad.On() or not (EventRegistry and EventRegistry.RegisterCallback) then
return
end
watching = true
EventRegistry:RegisterCallback("ActionButton.OnActionChanged", function()
for watcher, changed in pairs(watchers) do
if watcher.enabled then
changed()
end
end
end, ActionButtons)
end
function ActionButtons.Content(button)
local action = button.action
if not (action and readable(action)) or action == 0 then
return nil
end
local kind, id, subType = GetActionInfo(action)
if not (kind and readable(kind) and readable(id)) then
return nil
end
return kind, id, subType
end
function ActionButtons.MacroName(button)
local action = button.action
local get = C_ActionBar and C_ActionBar.GetActionText or GetActionText
if not (get and action and readable(action)) then
return nil
end
local name = get(action)
return ns.IsText(name, true) and name or nil
end
function ActionButtons.Key(button)
local command = button.bindingAction
local key = ns.IsText(command, true) and GetBindingKey(command) or nil
if not key then
local name = button.GetName and button:GetName()
key = name and GetBindingKey("CLICK " .. name .. ":LeftButton") or nil
end
return key
end
function ActionButtons.MacroKey(name)
local found
ActionButtons.Each(function(button)
if not found and ActionButtons.MacroName(button) == name then
found = ActionButtons.Key(button)
end
end)
return found
end
function ActionButtons.Marks(build)
local frames = setmetatable({}, { __mode = "k" })
local marks = {}
function marks.Find(button)
return frames[button]
end
function marks.Get(button)
local frame = frames[button]
if frame or InCombatLockdown() then
return frame
end
frame = CreateFrame("Frame", nil, button)
frame:SetAllPoints()
frame:SetFrameLevel(button:GetFrameLevel() + LEVELS_ABOVE)
frame:EnableMouse(false)
build(frame)
frames[button] = frame
return frame
end
function marks.HideAll()
for _, frame in pairs(frames) do
frame:Hide()
end
end
return marks
end
