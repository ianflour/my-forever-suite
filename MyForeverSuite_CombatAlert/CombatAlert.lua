local _, ns = ...
local CreateFrame, UIParent, C_Timer = CreateFrame, UIParent, C_Timer
local L = ns.L
local Colors = ns.Colors
local module = ns.NewModule("CombatAlert", L.COMBATALERT_DESC, {
enabled = false,
entering = true,
leaving = true,
sound = false,
enterSound = "raidwarning",
leaveSound = "whisper",
scale = 100,
duration = 2,
x = 0,
y = 120,
})
module.title = L.COMBATALERT_TITLE
module.category = "interface"
module.presets = { developer = { enabled = true } }
module.options = {
{ key = "entering", name = L.COMBATALERT_ENTERING, description = L.COMBATALERT_ENTERING_DESC },
{ key = "leaving", name = L.COMBATALERT_LEAVING, description = L.COMBATALERT_LEAVING_DESC },
{
key = "duration",
name = L.COMBATALERT_DURATION,
description = L.COMBATALERT_DURATION_DESC,
min = 1, max = 5, step = 1, format = ns.Text.Seconds,
},
{ key = "sound", name = L.COMBATALERT_SOUND, description = L.COMBATALERT_SOUND_DESC,
added = "0.9.0" },
ns.Sounds.Option("enterSound", L.COMBATALERT_ENTER_SOUND_DESC,
{ name = L.COMBATALERT_ENTER_SOUND, requires = "sound", added = "1.6.0" }),
ns.Sounds.Option("leaveSound", L.COMBATALERT_LEAVE_SOUND_DESC,
{ name = L.COMBATALERT_LEAVE_SOUND, requires = "sound", added = "1.6.0" }),
}
local WIDTH, HEIGHT = 400, 50
local frame, hideTimer
local function newFrame()
local f = CreateFrame("Frame", nil, UIParent)
f:SetSize(WIDTH, HEIGHT)
f:SetFrameStrata("HIGH")
f.inner = CreateFrame("Frame", nil, f)
f.inner:SetSize(WIDTH, HEIGHT)
f.inner:SetPoint("CENTER")
f.text = f.inner:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
f.text:SetPoint("CENTER")
f.text:SetShadowOffset(1, -1)
f:Hide()
return f
end
local function place()
frame.inner:SetScale(module.db.scale / 100)
frame:ClearAllPoints()
frame:SetPoint("CENTER", UIParent, "CENTER", module.db.x, module.db.y)
end
local function hide()
hideTimer = nil
if frame and not ns.EditMode.IsActive() then
frame:Hide()
end
end
local function alert(text, color, sound)
if module.db.sound then
ns.Sounds.PlayOption(module, sound)
end
if hideTimer then
hideTimer:Cancel()
end
frame.text:SetText(text)
frame.text:SetTextColor(color[1], color[2], color[3])
frame:Show()
hideTimer = C_Timer.NewTimer(module.db.duration, hide)
end
local function entering()
if module.db.entering then
alert(L.COMBATALERT_ENTER_TEXT, Colors.RED, "enterSound")
end
end
local function leaving()
if module.db.leaving then
alert(L.COMBATALERT_LEAVE_TEXT, Colors.GUILD_GREEN, "leaveSound")
end
end
module.actions = {
{
name = L.SAMPLE_NAME, button = L.SAMPLE_BUTTON, description = L.COMBATALERT_TEST_DESC,
fn = function()
if not frame then
return
end
entering()
C_Timer.After(module.db.duration + 0.5, function()
if module.enabled then
leaving()
end
end)
end,
},
}
local function sample(active)
if hideTimer then
hideTimer:Cancel()
hideTimer = nil
end
if active then
frame.text:SetText(L.COMBATALERT_ENTER_TEXT)
frame.text:SetTextColor(Colors.RED[1], Colors.RED[2], Colors.RED[3])
frame:Show()
else
frame:Hide()
end
end
function module:OnEnable()
frame = frame or newFrame()
place()
self:On("PLAYER_REGEN_DISABLED", entering)
self:On("PLAYER_REGEN_ENABLED", leaving)
ns.EditMode.RegisterModule(self, frame, L.COMBATALERT_TITLE, place, sample)
end
function module:OnDisable()
if frame then
ns.EditMode.Unregister(frame)
if hideTimer then
hideTimer:Cancel()
hideTimer = nil
end
frame:Hide()
end
end
