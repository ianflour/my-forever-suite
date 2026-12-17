local _, ns = ...
local StaticPopupDialogs, StaticPopup_Show, YES, NO = StaticPopupDialogs, StaticPopup_Show, YES, NO
local CANCEL, ACCEPT, CLOSE, strtrim, error = CANCEL, ACCEPT, CLOSE, strtrim, error
local CreateFrame, UIParent, ipairs, format, max = CreateFrame, UIParent, ipairs, string.format, math.max
local WIDTH, PAD, BUTTON_WIDTH, BUTTON_GAP = 340, 18, 110, 8
local BUTTON_PAD = 28
local own
local function ownPopup()
if own then
return own
end
local template = ns.Frames.HasTemplate("TooltipBackdropTemplate") and "TooltipBackdropTemplate" or nil
own = CreateFrame("Frame", nil, UIParent, template)
own:SetFrameStrata("FULLSCREEN_DIALOG")
own:SetFrameLevel(200)
own:SetWidth(WIDTH)
own:SetPoint("TOP", UIParent, "TOP", 0, -135)
own:EnableMouse(true)
own:Hide()
if not template then
local back = own:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints()
back:SetColorTexture(0.05, 0.05, 0.05, 0.95)
end
own.text = own:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
own.text:SetPoint("TOP", 0, -PAD)
own.text:SetWidth(WIDTH - PAD * 2)
own.box = CreateFrame("EditBox", nil, own, ns.Frames.HasTemplate("InputBoxTemplate") and "InputBoxTemplate" or nil)
own.box:SetSize(WIDTH - PAD * 3, 22)
own.box:SetAutoFocus(false)
own.box:SetFontObject("ChatFontNormal")
own.box:SetScript("OnEscapePressed", function()
own:Hide()
end)
own.box:SetScript("OnEnterPressed", function()
own.press(1)
end)
own.buttons = {}
for i = 1, 4 do
own.buttons[i] = ns.Frames.Button(own, nil, BUTTON_WIDTH, function()
own.press(i)
end)
end
if own.EnableGamePadButton then
local pad = ns.Gamepad.BUTTON
own:SetScript("OnGamePadButtonDown", function(_, button)
if button == pad.FACE_BOTTOM then
own.press(own.focus)
elseif button == pad.FACE_RIGHT then
own:Hide()
elseif button == pad.DPAD_LEFT or button == pad.DPAD_RIGHT then
own.buttons[own.focus]:UnlockHighlight()
own.focus = (own.focus - 1 + (button == pad.DPAD_RIGHT and 1 or -1)) % own.count + 1
own.buttons[own.focus]:LockHighlight()
end
end)
own:SetScript("OnShow", function(self)
self:EnableGamePadButton(true)
end)
own:SetScript("OnHide", function(self)
self:EnableGamePadButton(false)
end)
end
return own
end
local function ask(text, buttons, edit)
local popup = ownPopup()
local count = #buttons
local width = BUTTON_WIDTH
for i, spec in ipairs(buttons) do
local button = popup.buttons[i]
button:SetText(spec.text)
width = max(width, (button:GetTextWidth() or 0) + BUTTON_PAD)
end
local popupWidth = max(WIDTH, (width + BUTTON_GAP) * count - BUTTON_GAP + PAD * 2)
popup:SetWidth(popupWidth)
popup.text:SetWidth(popupWidth - PAD * 2)
popup.text:SetText(text)
local y = PAD + popup.text:GetStringHeight() + 12
local box = popup.box
box:SetShown(edit ~= nil)
if edit then
box:ClearAllPoints()
box:SetPoint("TOP", 0, -y)
box:SetMaxLetters(edit.long and 0 or 2000)
box:SetText(edit.initial or "")
y = y + 22 + 12
end
local left = -((width + BUTTON_GAP) * count - BUTTON_GAP) / 2
for i, button in ipairs(popup.buttons) do
local spec = buttons[i]
button:SetShown(spec ~= nil)
button:UnlockHighlight()
if spec then
button:SetWidth(width)
button:ClearAllPoints()
button:SetPoint("TOPLEFT", popup, "TOP", left + (i - 1) * (width + BUTTON_GAP), -y)
end
end
popup.press = function(index)
local spec = buttons[index]
local typed = edit and box:GetText() or nil
popup:Hide()
if spec and spec.fn then
spec.fn(typed)
end
end
popup.count, popup.focus = count, 1
if popup.EnableGamePadButton then
popup.buttons[1]:LockHighlight()
end
popup:SetHeight(y + 22 + PAD)
popup:Show()
if edit then
box:HighlightText()
box:SetFocus()
end
end
local function gamepad()
return ns.Gamepad.On()
end
local function show(key, text, build, data, textArg)
local which = "MYFOREVERSUITE_" .. key
if not StaticPopupDialogs[which] then
local dialog = build()
dialog.timeout = 0
dialog.whileDead = true
dialog.hideOnEscape = true
dialog.preferredIndex = 3
StaticPopupDialogs[which] = dialog
end
StaticPopupDialogs[which].text = text
StaticPopup_Show(which, textArg, nil, data)
end
function ns.ClosePopup(which)
if gamepad() then
return false
end
if type(which) == "table" then
if not _G.StaticPopupSpecial_Hide then
return false
end
_G.StaticPopupSpecial_Hide(which)
else
if not _G.StaticPopup_Hide then
return false
end
_G.StaticPopup_Hide(which)
end
return true
end
function ns.Confirm(key, text, onAccept, textArg)
if gamepad() then
ask(textArg and format(text, textArg) or text, { { text = YES, fn = onAccept }, { text = NO, fn = false } })
return
end
if not (StaticPopupDialogs and StaticPopup_Show) then
onAccept()
return
end
show(key, text, function()
return {
text = text,
button1 = YES,
button2 = NO,
OnAccept = function(_, data)
data.onAccept()
end,
}
end, { onAccept = onAccept }, textArg)
end
local choices = {}
function ns.ConfirmChoice(key, text, first, onFirst, second, onSecond, third, onThird)
if gamepad() then
local buttons = {
{ text = first, fn = onFirst }, { text = CANCEL, fn = false }, { text = second, fn = onSecond },
}
if third then
buttons[4] = { text = third, fn = onThird }
end
ask(text, buttons)
return
end
if not (StaticPopupDialogs and StaticPopup_Show) then
return
end
choices[key] = { onFirst, onSecond, onThird }
local made = StaticPopupDialogs["MYFOREVERSUITE_" .. key]
if made then
made.button1, made.button3, made.button4 = first, second, third
end
show(key, text, function()
local dialog = {
text = text,
button1 = first,
button2 = CANCEL,
button3 = second,
button4 = third,
OnAccept = function()
choices[key][1]()
end,
OnAlt = function()
choices[key][2]()
end,
}
if third then
dialog.selectCallbackByIndex = true
dialog.OnButton3 = dialog.OnAlt
dialog.OnButton4 = function()
choices[key][3]()
end
end
return dialog
end)
end
function ns.ConfirmButtons(key, text, buttons)
local first, second, third = buttons[1], buttons[2], buttons[3]
if not (first and second) then
error("My Forever Suite: ConfirmButtons needs two or three buttons", 2)
end
ns.ConfirmChoice(key, text, first.text, first.fn, second.text, second.fn,
third and third.text, third and third.fn)
end
local function editBoxOf(dialog)
return dialog.GetEditBox and dialog:GetEditBox() or dialog.editBox
end
function ns.Prompt(key, text, initial, onAccept, long)
if gamepad() then
local buttons = onAccept and { { text = ACCEPT, fn = onAccept }, { text = CANCEL, fn = false } }
or { { text = CLOSE, fn = false } }
ask(text, buttons, { initial = initial, long = long })
return
end
if not (StaticPopupDialogs and StaticPopup_Show) then
return
end
show(key, text, function()
return {
text = text,
button1 = onAccept and ACCEPT or CLOSE,
button2 = onAccept and CANCEL or nil,
hasEditBox = true,
maxLetters = long and 0 or 2000,
OnShow = function(dialog, data)
local box = editBoxOf(dialog)
if box then
box:SetText(data.initial or "")
box:HighlightText()
box:SetFocus()
end
end,
OnAccept = function(dialog, data)
local box = editBoxOf(dialog)
if data.onAccept and box then
data.onAccept(box:GetText())
end
end,
EditBoxOnEnterPressed = function(box, data)
if data.onAccept then
data.onAccept(box:GetText())
end
box:GetParent():Hide()
end,
EditBoxOnEscapePressed = function(box)
box:GetParent():Hide()
end,
}
end, { initial = initial, onAccept = onAccept })
end
function ns.PromptName(key, text, initial, onName)
ns.Prompt(key, text, initial, function(input)
local name = strtrim(input or "")
if name ~= "" then
onName(name)
end
end)
end
