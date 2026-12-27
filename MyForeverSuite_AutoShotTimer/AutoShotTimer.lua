local _, ns = ...
-- Auto Shot Timer: a bar for the hunter's Auto Shot. After each shot the bow reloads (the
-- weapon's speed less half a second): you can move freely. Then comes the aim, the last half
-- second, when you must stand still or the shot waits; moving there turns the bar red.
local CreateFrame, UIParent, GetTime = CreateFrame, UIParent, GetTime
local format, max, min = string.format, math.max, math.min
local L = ns.L
local module = ns.NewModule("AutoShotTimer", L.AUTOSHOTTIMER_DESC, {
enabled = false,
hideIdle = true,
text = true,
width = 200,
height = 12,
scale = 100,
x = 0,
y = -200,
})
module.title = L.AUTOSHOTTIMER_TITLE
module.category = "character"
module.added = "1.12.0"
module.options = {
{ key = "hideIdle", name = L.AUTOSHOTTIMER_HIDE_IDLE, description = L.AUTOSHOTTIMER_HIDE_IDLE_DESC },
{ key = "text", name = L.AUTOSHOTTIMER_TEXT, description = L.AUTOSHOTTIMER_TEXT_DESC },
{ key = "width", name = L.AUTOSHOTTIMER_WIDTH, description = L.AUTOSHOTTIMER_WIDTH_DESC,
min = 80, max = 400, step = 10, format = "%d", editMode = true },
{ key = "height", name = L.AUTOSHOTTIMER_HEIGHT, description = L.AUTOSHOTTIMER_HEIGHT_DESC,
min = 4, max = 30, step = 1, format = "%d", editMode = true },
}
module.internal = {}
local internal = module.internal
local AUTO_SHOT = 75
local AIM = 0.5
internal.AIM = AIM
local RELOAD_COLOR = { 0.9, 0.75, 0.2 }
local AIM_COLOR = { 0.2, 0.9, 0.3 }
local WAIT_COLOR = { 0.95, 0.2, 0.2 }

-- The state: shooting (Auto Shot is on), shotAt (the last shot), reload (its length),
-- aimFrom (when the aim began; nil while reloading or moving).
local state = { shooting = false }
internal.state = state
local function speed()
local s = _G.UnitRangedDamage and _G.UnitRangedDamage("player")
return ns.IsNumber(s) and s > AIM and s or 2
end
local function moving()
local s = _G.GetUnitSpeed and _G.GetUnitSpeed("player")
return ns.IsNumber(s) and s > 0
end
internal.Moving = moving
-- Where the swing is at `now`: phase ("reload", "aim", "wait" or "idle"), how far through the
-- whole swing (0-1) and the seconds left.
function internal.Phase(now)
local total = speed()
if state.shotAt and now < state.shotAt + state.reload then
local done = now - state.shotAt
return "reload", done / total, total - done
end
if not state.shooting then
return "idle", 0, 0
end
if moving() then
state.aimFrom = nil
return "wait", (total - AIM) / total, AIM
end
state.aimFrom = state.aimFrom or now
local aimed = min(AIM, now - state.aimFrom)
return "aim", (total - AIM + aimed) / total, AIM - aimed
end
function internal.Shot(now)
state.shotAt = now
state.reload = max(0, speed() - AIM)
state.aimFrom = nil
end

local frame
local sampling = false
local COLORS = { reload = RELOAD_COLOR, aim = AIM_COLOR, wait = WAIT_COLOR }
local function update(self)
local now = GetTime()
local phase, progress, left = internal.Phase(now)
if sampling then
phase, progress, left = "reload", 0.6, 1.1
end
if phase == "idle" and module.db.hideIdle then
self:Hide()
return
end
local c = COLORS[phase] or RELOAD_COLOR
frame.bar:SetStatusBarColor(c[1], c[2], c[3])
frame.bar:SetValue(progress)
frame.mark:SetPoint("LEFT", frame.bar, "LEFT", (1 - AIM / speed()) * frame.bar:GetWidth(), 0)
if module.db.text then
frame.text:SetText(phase == "wait" and L.AUTOSHOTTIMER_STOP or phase == "idle" and "" or format("%.1f", left))
end
frame.text:SetShown(module.db.text)
end
local function wake()
if frame and module.enabled and (state.shooting or state.shotAt or sampling or not module.db.hideIdle) then
frame:Show()
end
end
local function newFrame()
local f = CreateFrame("Frame", nil, UIParent)
f:SetFrameStrata("MEDIUM")
f.inner = CreateFrame("Frame", nil, f)
f.inner:SetPoint("CENTER")
local bg = f.inner:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0, 0, 0, 0.6)
f.bar = CreateFrame("StatusBar", nil, f.inner)
f.bar:SetPoint("TOPLEFT", 1, -1)
f.bar:SetPoint("BOTTOMRIGHT", -1, 1)
f.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
f.bar:SetMinMaxValues(0, 1)
-- Where the aim starts: from here on, stand still.
f.mark = f.bar:CreateTexture(nil, "OVERLAY")
f.mark:SetColorTexture(1, 1, 1, 0.8)
f.mark:SetWidth(2)
f.mark:SetPoint("TOP")
f.mark:SetPoint("BOTTOM")
f.text = f.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.text:SetPoint("CENTER")
f:SetScript("OnUpdate", update)
f:Hide()
return f
end
local function place()
local db = module.db
frame:SetSize(db.width, db.height)
frame.inner:SetSize(db.width, db.height)
frame.inner:SetScale(db.scale / 100)
frame:ClearAllPoints()
frame:SetPoint("CENTER", UIParent, "CENTER", db.x, db.y)
end
local function sample(active)
sampling = active and true or false
wake()
end
local function onCast(_, _, _, spellID)
if ns.IsNumber(spellID) and spellID == AUTO_SHOT then
internal.Shot(GetTime())
wake()
end
end
local function onStart()
state.shooting = true
state.aimFrom = nil
wake()
end
local function onStop()
state.shooting = false
state.aimFrom = nil
end
internal.OnStart, internal.OnStop, internal.OnCast = onStart, onStop, onCast
function module:IsAvailable()
local _, class = _G.UnitClass("player")
return class == "HUNTER"
end
function module:OnEnable()
frame = frame or newFrame()
place()
self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onCast)
self:On("START_AUTOREPEAT_SPELL", onStart)
self:On("STOP_AUTOREPEAT_SPELL", onStop)
ns.EditMode.RegisterModule(self, frame, L.AUTOSHOTTIMER_TITLE, place, sample)
wake()
end
function module:OnDisable()
if frame then
ns.EditMode.Unregister(frame)
frame:Hide()
end
state.shooting, state.shotAt, state.aimFrom, sampling = false, nil, nil, false
end
function module:OnOptionChanged(key)
if key == "width" or key == "height" then
place()
end
wake()
end
