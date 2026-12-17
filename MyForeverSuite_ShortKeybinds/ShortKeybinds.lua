local _, ns = ...
local _G, pairs, setmetatable = _G, pairs, setmetatable
local GetBindingKey, GetBindingText = GetBindingKey, GetBindingText
local L = ns.L
local Keys = ns.Keys
local module = ns.NewModule("ShortKeybinds", L.SHORTKEYBINDS_DESC, {
enabled = false,
})
module.title = L.SHORTKEYBINDS_TITLE
module.presets = { developer = { enabled = true } }
module.category = "interface"
module.added = "1.10.0"
local PET_BUTTONS = 10
local provider = {}
local pet = setmetatable({}, { __mode = "k" })
local shortened = setmetatable({}, { __mode = "k" })
local function bindingKey(button)
if pet[button] then
return GetBindingKey("BONUSACTIONBUTTON" .. button:GetID())
end
local action = button.bindingAction
local key = action and GetBindingKey(action)
if not key then
local name = button:GetName()
key = name and GetBindingKey("CLICK " .. name .. ":LeftButton")
end
return key
end
local function isPadKey(key)
local forPad = _G.IsBindingForGamePad
return forPad and forPad(key) and true or false
end
local function shorten(button)
local hotkey = button.HotKey
local key = hotkey and bindingKey(button)
local short = key and not isPadKey(key) and Keys.Short(key)
if short then
hotkey:SetText(short)
shortened[button] = true
else
shortened[button] = nil
end
end
local function eachButton(fn)
ns.ActionButtons.EachBar(function(button)
fn(button, "UpdateHotkeys")
end)
if _G.ExtraActionButton1 then
fn(_G.ExtraActionButton1, "UpdateHotkeys")
end
for index = 1, PET_BUTTONS do
local button = _G["PetActionButton" .. index]
if button then
pet[button] = true
fn(button, "SetHotkeys")
end
end
end
function module:OnEnable()
eachButton(function(button, method)
self:Hook(button, method, shorten)
shorten(button)
end)
ns.Providers.Set("shortKeybinds", provider)
end
function module:OnDisable()
ns.Providers.Set("shortKeybinds", nil)
for button in pairs(shortened) do
local key = bindingKey(button)
if key then
button.HotKey:SetText(GetBindingText(key, 1))
end
shortened[button] = nil
end
end
