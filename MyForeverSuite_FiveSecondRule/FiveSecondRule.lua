local _, ns = ...
local CreateFrame, UIParent, GetTime = CreateFrame, UIParent, GetTime
local UnitPower, UnitPowerMax = UnitPower, UnitPowerMax
local L = ns.L
local module = ns.NewModule("FiveSecondRule", L.FIVESECONDRULE_DESC, {
enabled = false,
ticks = true,
hideFull = true,
width = 150,
height = 8,
scale = 100,
x = 0,
y = -160,
})
module.title = L.FIVESECONDRULE_TITLE
module.category = "character"
module.options = {
{ key = "ticks", name = L.FIVESECONDRULE_TICKS, description = L.FIVESECONDRULE_TICKS_DESC },
{ key = "hideFull", name = L.FIVESECONDRULE_HIDE_FULL, description = L.FIVESECONDRULE_HIDE_FULL_DESC },
{
key = "width", name = L.FIVESECONDRULE_WIDTH, description = L.FIVESECONDRULE_WIDTH_DESC,
min = 50, max = 400, step = 10, format = "%d", editMode = true,
},
{
key = "height", name = L.FIVESECONDRULE_HEIGHT, description = L.FIVESECONDRULE_HEIGHT_DESC,
min = 2, max = 30, step = 1, format = "%d", editMode = true,
},
}
local MANA = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
local RULE = 5
local TICK = 2
local CAST_WINDOW = 0.5
local getCost = C_Spell and C_Spell.GetSpellPowerCost or GetSpellPowerCost
local BLUE = { 0.25, 0.5, 1 }
local PALE = { 0.8, 0.8, 0.85 }
local frame
local ruleEnd
local lastTick
local lastCast = 0
local lastMana = 0
local lastMax = 0
local sampling
local function maxMana()
local most = UnitPowerMax("player", MANA)
if ns.IsNumber(most) then
lastMax = most
end
return lastMax
end
local function readMana()
local mana = UnitPower("player", MANA)
return ns.IsNumber(mana) and mana or nil
end
local function wanted(now)
if sampling then
return true
end
local most = maxMana()
if most <= 0 then
return false
end
if ruleEnd and now < ruleEnd then
return true
end
return not module.db.hideFull or lastMana < most
end
local function color(c)
frame.bar:SetStatusBarColor(c[1], c[2], c[3])
end
local function update(self)
local now = GetTime()
if not wanted(now) then
self:Hide()
return
end
if sampling then
color(BLUE)
frame.bar:SetValue(1)
elseif ruleEnd and now < ruleEnd then
color(BLUE)
frame.bar:SetValue((ruleEnd - now) / RULE)
else
ruleEnd = nil
if module.db.ticks and lastTick and lastMana < maxMana() then
color(PALE)
frame.bar:SetValue(((now - lastTick) % TICK) / TICK)
else
frame.bar:SetValue(0)
end
end
end
local function wake()
if frame and module.enabled then
frame:Show()
end
end
local function start()
ruleEnd = GetTime() + RULE
wake()
end
local function costsMana(spellID)
if not (getCost and spellID) then
return nil
end
local costs = getCost(spellID)
if type(costs) ~= "table" then
return nil
end
for _, cost in ipairs(costs) do
local amount, percent = cost.cost, cost.costPercent
if ns.IsNumber(cost.type) and cost.type == MANA
and ((ns.IsNumber(amount) and amount > 0) or (ns.IsNumber(percent) and percent > 0)) then
return true
end
end
return false
end
local function onCast(_, _, _, spellID)
lastCast = GetTime()
if ns.IsNumber(spellID) and costsMana(spellID) then
start()
end
end
local function onPower(_, _, kind)
if kind and kind ~= "MANA" then
return
end
local mana = readMana()
if not mana then
wake()
return
end
local now = GetTime()
if mana < lastMana then
if now - lastCast <= CAST_WINDOW and not (ruleEnd and now < ruleEnd) then
ruleEnd = lastCast + RULE
end
elseif mana > lastMana and not (ruleEnd and now < ruleEnd) then
lastTick = now
end
lastMana = mana
wake()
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
sampling = active
if active then
frame:Show()
end
wake()
end
local NO_MANA = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true }
function module:IsAvailable()
local _, class = UnitClass("player")
return not NO_MANA[class]
end
function module:OnEnable()
frame = frame or newFrame()
place()
lastMana = readMana() or 0
maxMana()
self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onCast)
self:OnUnit("UNIT_POWER_FREQUENT", { "player" }, onPower)
self:OnUnit("UNIT_MAXPOWER", { "player" }, wake)
self:OnUnit("UNIT_DISPLAYPOWER", { "player" }, wake)
self:On("PLAYER_ENTERING_WORLD", wake)
ns.EditMode.RegisterModule(self, frame, L.FIVESECONDRULE_TITLE, place, sample)
wake()
end
function module:OnDisable()
if frame then
ns.EditMode.Unregister(frame)
frame:Hide()
end
ruleEnd, lastTick, sampling = nil, nil, nil
end
function module:OnOptionChanged(key)
if key == "width" or key == "height" then
place()
end
wake()
end
module.actions = {
{
name = L.SAMPLE_NAME, button = L.SAMPLE_BUTTON, description = L.FIVESECONDRULE_SAMPLE_DESC,
fn = start,
},
}
