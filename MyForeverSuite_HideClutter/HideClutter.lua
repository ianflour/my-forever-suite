local _, ns = ...
local gmatch, ipairs, pairs, type = string.gmatch, ipairs, pairs, type
local L = ns.L
local module = ns.NewModule("HideClutter", L.HIDECLUTTER_DESC, {
enabled = false,
errors = true,
hitIndicators = true,
macroText = false,
keybindText = false,
restAnimation = false,
bossBanner = false,
eventToasts = false,
alerts = false,
talkingHead = false,
bagCleanup = false,
})
module.title = L.HIDECLUTTER_TITLE
module.category = "interface"
module.added = "1.12.0"
local SCREEN, FRAMES = L.HIDECLUTTER_SECTION_SCREEN, L.HIDECLUTTER_SECTION_FRAMES
module.options = {
{ key = "errors", name = L.HIDECLUTTER_ERRORS, description = L.HIDECLUTTER_ERRORS_DESC, section = SCREEN },
{ key = "bossBanner", name = L.HIDECLUTTER_BOSS_BANNER, description = L.HIDECLUTTER_BOSS_BANNER_DESC,
section = SCREEN },
{ key = "eventToasts", name = L.HIDECLUTTER_EVENT_TOASTS, description = L.HIDECLUTTER_EVENT_TOASTS_DESC,
section = SCREEN },
{ key = "alerts", name = L.HIDECLUTTER_ALERTS, description = L.HIDECLUTTER_ALERTS_DESC, section = SCREEN },
{ key = "talkingHead", name = L.HIDECLUTTER_TALKING_HEAD, description = L.HIDECLUTTER_TALKING_HEAD_DESC,
section = SCREEN },
{ key = "hitIndicators", name = L.HIDECLUTTER_HIT_INDICATORS, description = L.HIDECLUTTER_HIT_INDICATORS_DESC,
section = FRAMES },
{ key = "restAnimation", name = L.HIDECLUTTER_REST, description = L.HIDECLUTTER_REST_DESC, section = FRAMES },
{ key = "macroText", name = L.HIDECLUTTER_MACRO_TEXT, description = L.HIDECLUTTER_MACRO_TEXT_DESC,
section = FRAMES },
{ key = "keybindText", name = L.HIDECLUTTER_KEYBIND_TEXT, description = L.HIDECLUTTER_KEYBIND_TEXT_DESC,
section = FRAMES },
{ key = "bagCleanup", name = L.HIDECLUTTER_BAG_CLEANUP, description = L.HIDECLUTTER_BAG_CLEANUP_DESC,
section = FRAMES },
}
-- Frames found by dotted paths from _G; the first path that exists for each wins,
-- so the same option works on older and newer unit frames.
local function find(path)
local object = _G
for part in gmatch(path, "[^%.]+") do
if type(object) ~= "table" then
return nil
end
object = object[part]
end
return type(object) == "table" and object or nil
end
module.find = find
local FADED = {
hitIndicators = {
{ "PlayerHitIndicator", "PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.HitIndicator" },
{ "PetHitIndicator", "PetFrame.feedbackText" },
},
restAnimation = {
{ "PlayerRestGlow" },
{ "PlayerRestIcon", "PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.PlayerRestLoop" },
},
bossBanner = { { "BossBanner" } },
eventToasts = { { "EventToastManagerFrame" } },
bagCleanup = { { "BagItemAutoSortButton" }, { "ContainerFrameCombinedBags.SortButton" } },
}
local ACTION_BARS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
"MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button",
"PetActionButton", "StanceButton" }
local function setFaded(object, faded)
if not (object and object.SetAlpha) then
return
end
object:SetAlpha(faded and 0 or 1)
if object.EnableMouse and object.IsMouseEnabled and object:GetObjectType() == "Button" then
object:EnableMouse(not faded)
end
end
local function eachActionButton(fn)
for _, prefix in ipairs(ACTION_BARS) do
for i = 1, 12 do
local button = _G[prefix .. i]
if button then
fn(button)
end
end
end
end
local errorsOff = false
local function applyErrors(hide)
local frame = UIErrorsFrame
if not frame then
return
end
if hide and not errorsOff then
frame:UnregisterEvent("UI_ERROR_MESSAGE")
errorsOff = true
elseif not hide and errorsOff then
frame:RegisterEvent("UI_ERROR_MESSAGE")
errorsOff = false
end
end
local function on(key)
return module.enabled and module.db[key] and true or false
end
local function apply()
for key, groups in pairs(FADED) do
for _, paths in ipairs(groups) do
for _, path in ipairs(paths) do
local object = find(path)
if object then
setFaded(object, on(key))
break
end
end
end
end
local macro, keybind = on("macroText"), on("keybindText")
eachActionButton(function(button)
local name = button.Name or _G[button:GetName() .. "Name"]
local hotkey = button.HotKey or _G[button:GetName() .. "HotKey"]
if name then
name:SetAlpha(macro and 0 or 1)
end
if hotkey then
hotkey:SetAlpha(keybind and 0 or 1)
end
end)
applyErrors(on("errors"))
end
module.apply = apply
local function onAlert(_, frame)
if module.db.alerts and frame and frame.Hide then
frame:Hide()
end
end
local function onTalkingHead()
if module.db.talkingHead and TalkingHeadFrame and TalkingHeadFrame.CloseImmediately then
TalkingHeadFrame:CloseImmediately()
end
end
function module:OnEnable()
if AlertFrame then
self:Hook(AlertFrame, "AddAlertFrame", onAlert)
end
if TalkingHeadFrame then
self:Hook(TalkingHeadFrame, "PlayCurrent", onTalkingHead)
end
self:On("PLAYER_ENTERING_WORLD", apply)
self:On("UNIT_PET", apply)
apply()
end
module.OnDisable = apply
module.OnOptionChanged = apply
