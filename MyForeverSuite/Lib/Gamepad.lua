local _, ns = ...
local type, setmetatable = type, setmetatable
local _G = _G
local Gamepad = {}
ns.Gamepad = Gamepad
Gamepad.BUTTON = {
FACE_BOTTOM = "PAD1",
FACE_RIGHT = "PAD2",
FACE_LEFT = "PAD3",
FACE_TOP = "PAD4",
DPAD_UP = "PADDUP",
DPAD_DOWN = "PADDDOWN",
DPAD_LEFT = "PADDLEFT",
DPAD_RIGHT = "PADDRIGHT",
RIGHT_STICK = "PADRSTICK",
LEFT_TRIGGER = "PADLTRIGGER",
RIGHT_TRIGGER = "PADRTRIGGER",
}
local BUTTON = Gamepad.BUTTON
function Gamepad.On()
local C, types = _G.C_InputInterfaceStyle, _G.Enum and _G.Enum.InputDeviceInterfaceType
if not (C and C.GetCurrentStyle and types and types.Gamepad) then
return false
end
return ns.IsTrue(C.GetCurrentStyle() == types.Gamepad)
end
function Gamepad.HidesNotice()
return {
text = ns.L.SETTINGS_CONTROLLER_HIDDEN, description = ns.L.SETTINGS_CONTROLLER_HIDDEN_DESC,
shown = Gamepad.On,
}
end
function Gamepad.LimitedNotice()
return {
text = ns.L.SETTINGS_CONTROLLER_LIMITED, description = ns.L.SETTINGS_CONTROLLER_LIMITED_DESC,
shown = Gamepad.On,
}
end
local padIndex = {}
function Gamepad.Down(button)
local pad = Gamepad.On() and C_GamePad
if not (pad and pad.GetDeviceMappedState and pad.ButtonBindingToIndex) then
return false
end
local index = padIndex[button]
if index == nil then
index = pad.ButtonBindingToIndex(button)
index = index and index + 1 or false
padIndex[button] = index
end
local state = index and pad.GetDeviceMappedState()
return state and state.buttons and state.buttons[index] and true or false
end
local Press = {}
Press.__index = Press
function Press:Fired()
local down = Gamepad.Down(self.button)
local fired = down and not self.was
self.was = down
return fired
end
function Press:Reset(held)
if held == nil then
held = Gamepad.Down(self.button)
end
self.was = held and true or false
end
function Gamepad.Press(button, held)
return setmetatable({ button = button, was = held and true or false }, Press)
end
local PAD_NAMES = {
[BUTTON.FACE_BOTTOM] = "A", [BUTTON.FACE_RIGHT] = "B", [BUTTON.FACE_LEFT] = "X",
[BUTTON.FACE_TOP] = "Y", [BUTTON.RIGHT_STICK] = "R3",
}
function Gamepad.Label(button)
local getText = _G.GetBindingText
local text = getText and getText(button, "KEY_", true)
if type(text) == "string" and text ~= "" and text ~= button then
return text
end
return PAD_NAMES[button] or button
end
function Gamepad.Hint(text, button)
if not Gamepad.On() then
return text
end
local rest = text:match("^<.- to (.+)$")
return rest and ("<" .. Gamepad.Label(button or BUTTON.FACE_BOTTOM) .. " to " .. rest) or text
end
function Gamepad.TriggerHeld()
local mode = Gamepad.On() and _G.GamepadMode
if not mode then
return false
end
local hud, targeting = mode.IsHUDBindingModifierDown, mode.IsTargetingModifierDown
return ns.IsTrue(hud and hud()) or ns.IsTrue(targeting and targeting())
or Gamepad.Down(BUTTON.LEFT_TRIGGER) or Gamepad.Down(BUTTON.RIGHT_TRIGGER)
end
