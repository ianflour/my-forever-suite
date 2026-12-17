local _, ns = ...
local ipairs, setmetatable, InCombatLockdown = ipairs, setmetatable, InCombatLockdown
local CreateFrame, GetBindingKey, GetBindingText = CreateFrame, GetBindingKey, GetBindingText
local GameToggles = {}
ns.GameToggles = GameToggles
local list, byKey = {}, {}
local loggedIn = false
BINDING_HEADER_MYFOREVERSUITE = ns.title
local Toggle = {}
Toggle.__index = Toggle
local function makeKeyButton(toggle)
if not toggle.button or _G[toggle.button] then
return
end
local button = CreateFrame("Button", toggle.button, UIParent)
button:Hide()
button:RegisterForClicks("LeftButtonUp")
button:SetScript("OnClick", function()
toggle:Click()
end)
end
function GameToggles.New(def)
local toggle = setmetatable(def, Toggle)
toggle.waiting, toggle.queued, toggle.swapped = false, false, false
list[#list + 1] = toggle
byKey[def.key] = toggle
if def.button then
local BINDING = "CLICK " .. def.button .. ":LeftButton"
toggle.action = BINDING
_G["BINDING_NAME_" .. BINDING] = def.binding
if loggedIn then
makeKeyButton(toggle)
end
end
return toggle
end
local function onLogin()
ns.Off("PLAYER_LOGIN", onLogin)
loggedIn = true
for _, toggle in ipairs(list) do
makeKeyButton(toggle)
end
end
ns.On("PLAYER_LOGIN", onLogin)
function Toggle:Key()
local key = self.action and GetBindingKey(self.action)
if not key then
return nil
end
return GetBindingText(key) or key
end
function GameToggles.Get(key)
return byKey[key]
end
function GameToggles.List()
local copy = {}
for i, toggle in ipairs(list) do
copy[i] = toggle
end
return copy
end
local listeners = {}
function GameToggles.OnChanged(fn)
listeners[#listeners + 1] = fn
end
function Toggle:IsClick(mouseButton)
return self:ClickedBy(mouseButton) == self
end
function Toggle:Changed()
for _, fn in ipairs(listeners) do
fn(self)
end
end
function Toggle:SwapClicks(on)
on = on == true
if on ~= self.swapped then
self.swapped = on
self:Changed()
end
end
function Toggle:ClickedBy(mouseButton)
local left, right = self, self.right
if self.swapped then
left, right = right, left
end
if mouseButton == "LeftButton" then
return left
elseif mouseButton == "RightButton" then
return right
end
return nil
end
function Toggle:Usable()
return self.Available == nil or self.Available() == true
end
function Toggle:Waiting()
return self.waiting
end
function Toggle:Click()
if not self:Usable() then
return
end
if self.inCombat or not InCombatLockdown() then
self.Switch()
return
end
self.waiting = not self.waiting
if self.queued then
return
end
self.queued = true
ns.AfterCombat(function()
self.queued = false
if self.waiting then
self.waiting = false
if self:Usable() then
self.Switch()
end
end
end)
end
