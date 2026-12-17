local _, ns = ...
local type, concat, _G = type, table.concat, _G
local IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown = IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown
local L = ns.L
local Keys = {}
ns.Keys = Keys
Keys.CHOICES = {
{ "shift", L.KEY_SHIFT },
{ "ctrl", L.KEY_CTRL },
{ "alt", L.KEY_ALT },
{ "none", L.KEY_NONE },
}
local DOWN = { shift = IsShiftKeyDown, ctrl = IsControlKeyDown, alt = IsAltKeyDown }
function Keys.IsDown(key)
local down = DOWN[key]
if down == nil then
return false
end
return down() and true or ns.Gamepad.TriggerHeld()
end
function Keys.Detail()
return IsShiftKeyDown() and true or ns.Gamepad.On()
end
function Keys.Option(key, name, description, section, changed)
local Gamepad = ns.Gamepad
if Gamepad and Gamepad.On() then
description = description .. " " .. L.KEY_PAD_NOTE:format(Gamepad.Label(Gamepad.BUTTON.LEFT_TRIGGER),
Gamepad.Label(Gamepad.BUTTON.RIGHT_TRIGGER))
end
return { key = key, name = name, description = description, choices = Keys.CHOICES,
section = section, changed = changed }
end
local SHORT_MODIFIERS = {
SHIFT = L.KEY_SHORT_SHIFT, LSHIFT = L.KEY_SHORT_SHIFT, RSHIFT = L.KEY_SHORT_SHIFT,
CTRL = L.KEY_SHORT_CTRL, LCTRL = L.KEY_SHORT_CTRL, RCTRL = L.KEY_SHORT_CTRL,
ALT = L.KEY_SHORT_ALT, LALT = L.KEY_SHORT_ALT, RALT = L.KEY_SHORT_ALT,
META = L.KEY_SHORT_META, LMETA = L.KEY_SHORT_META, RMETA = L.KEY_SHORT_META,
}
local SHORT_KEYS = {
BUTTON3 = L.KEY_SHORT_MOUSE_MIDDLE,
MOUSEWHEELUP = L.KEY_SHORT_WHEEL_UP, MOUSEWHEELDOWN = L.KEY_SHORT_WHEEL_DOWN,
SPACE = L.KEY_SHORT_SPACE, PAGEUP = L.KEY_SHORT_PAGEUP, PAGEDOWN = L.KEY_SHORT_PAGEDOWN,
INSERT = L.KEY_SHORT_INSERT, DELETE = L.KEY_SHORT_DELETE, HOME = L.KEY_SHORT_HOME,
END = L.KEY_SHORT_END, BACKSPACE = L.KEY_SHORT_BACKSPACE, ESCAPE = L.KEY_SHORT_ESCAPE,
ENTER = L.KEY_SHORT_ENTER, TAB = L.KEY_SHORT_TAB, CAPSLOCK = L.KEY_SHORT_CAPSLOCK,
UP = L.KEY_SHORT_UP, DOWN = L.KEY_SHORT_DOWN, LEFT = L.KEY_SHORT_LEFT, RIGHT = L.KEY_SHORT_RIGHT,
}
local NUMPAD_SIGNS = { PLUS = "+", MINUS = "-", MULTIPLY = "*", DIVIDE = "/", DECIMAL = "." }
local ONE_CHARACTER = "^[%z\1-\127\194-\244][\128-\191]*$"
local function shortKey(key)
if key:find("^PAD") then
return nil
end
if key:find(ONE_CHARACTER) or key:find("^F%d+$") then
return key
end
local short = SHORT_KEYS[key]
if short then
return short
end
local button = key:match("^BUTTON(%d+)$")
if button then
return L.KEY_SHORT_MOUSE:format(button)
end
local pad = key:match("^NUMPAD(.+)$")
if pad then
local sign = NUMPAD_SIGNS[pad] or (pad:find("^%d$") and pad)
if sign then
return L.KEY_SHORT_NUMPAD:format(sign)
end
end
local getText = _G.GetBindingText
local text = getText and getText(key)
return type(text) == "string" and text ~= "" and text or key
end
function Keys.Short(binding)
if type(binding) ~= "string" or binding == "" then
return nil
end
local modifiers, rest = {}, binding
while true do
local modifier, after = rest:match("^(%u+)%-(.+)$")
local short = modifier and SHORT_MODIFIERS[modifier]
if not short then
break
end
modifiers[#modifiers + 1] = short
rest = after
end
local key = shortKey(rest)
if not key then
return nil
end
return concat(modifiers) .. key
end
function Keys.OpenBindings()
local settings = _G.Settings
if settings and settings.KEYBINDINGS_CATEGORY_ID and ns.OpenSettingsCategory then
ns.OpenSettingsCategory(settings.KEYBINDINGS_CATEGORY_ID)
end
end
function Keys.MigrateShift(saved, module, old, new)
local db = saved[module]
if not (db and type(db[old]) == "boolean") then
return
end
db[new] = db[old] and "shift" or "none"
db[old] = nil
end
