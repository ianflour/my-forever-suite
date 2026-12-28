local _, ns = ...
local ipairs, pairs, type, format, floor, max, min = ipairs, pairs, type, string.format, math.floor, math.max, math.min
local CreateFrame, UIParent = CreateFrame, UIParent
local L = ns.L
-- A threat list for your target (or your focus, or what your target is attacking): you and your
-- group by threat, with each one's share of the tank's threat, and a warning before you pull.
local module = ns.NewModule("ThreatMeter", L.THREATMETER_DESC, {
enabled = false,
rows = 8,
width = 220,
scale = 100,
combatOnly = true,
groupOnly = false,
warn = 90,
sound = "raidwarning",
flash = true,
pets = true,
tankWarn = false,
x = 300,
y = -100,
})
module.title = L.THREATMETER_TITLE
module.category = "units"
module.added = "1.12.0"
module.options = {
{ key = "rows", name = L.THREATMETER_ROWS, description = L.THREATMETER_ROWS_DESC, min = 3, max = 25, step = 1, format = "%d",
editMode = true },
{ key = "width", name = L.THREATMETER_WIDTH, description = L.THREATMETER_WIDTH_DESC, min = 140, max = 400, step = 10,
format = "%d", editMode = true },
{ key = "combatOnly", name = L.THREATMETER_COMBAT, description = L.THREATMETER_COMBAT_DESC },
{ key = "groupOnly", name = L.THREATMETER_GROUP, description = L.THREATMETER_GROUP_DESC },
{ key = "pets", name = L.THREATMETER_PETS, description = L.THREATMETER_PETS_DESC },
{ key = "warn", name = L.THREATMETER_WARN, description = L.THREATMETER_WARN_DESC, min = 0, max = 130, step = 5,
format = "%d%%" },
ns.Sounds.Option("sound", L.THREATMETER_SOUND_DESC),
{ key = "flash", name = L.THREATMETER_FLASH, description = L.THREATMETER_FLASH_DESC },
{ key = "tankWarn", name = L.THREATMETER_TANKWARN, description = L.THREATMETER_TANKWARN_DESC },
}
local ROW = 16
-- The units in your group, with their pets.
function module.Units(pets)
local units = { "player" }
if pets then
units[#units + 1] = "pet"
end
local raid = IsInRaid()
local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
for i = 1, ns.IsNumber(count) and count or 0 do
local unit = (raid and "raid" or "party") .. i
if not (raid and ns.IsTrue(UnitIsUnit(unit, "player"))) then
units[#units + 1] = unit
if pets then
units[#units + 1] = (raid and "raidpet" or "partypet") .. i
end
end
end
return units
end
-- Who to read threat on: your target if it's an enemy, else your target's target.
local MOB_UNITS = { "target", "targettarget", "focus" }
function module.Mob()
for _, unit in ipairs(MOB_UNITS) do
if ns.IsTrue(UnitExists(unit)) and ns.IsTrue(UnitCanAttack("player", unit)) and not ns.IsTrue(UnitIsDead(unit)) then
return unit
end
end
end
-- The threat list: { unit, name, value, percent, tanking, class }, highest first. `percent` is
-- the share of the tank's threat (100 = the tank). Second result: true when the game hides threat
-- here (secret values), so the list can say so instead of looking empty.
local function byThreat(a, b)
if a.value ~= b.value then
return a.value > b.value
end
return a.unit < b.unit
end
function module.List(mob, units)
local list, seen, tank, hidden = {}, {}, 0, false
local detailed = _G.UnitDetailedThreatSituation
if not (mob and detailed) then
return list, hidden
end
for _, unit in ipairs(units) do
if ns.IsTrue(UnitExists(unit)) then
local guid = UnitGUID(unit)
-- A secret GUID can't be a table key: such a unit is left out.
if ns.IsText(guid, true) and not seen[guid] then
seen[guid] = true
local tanking, _, _, raw, value = detailed(unit, mob)
if not ns.IsReadable(value) then
hidden = true
elseif ns.IsNumber(value) and value > 0 then
local _, class = UnitClass(unit)
local name = UnitName(unit)
local entry = { unit = unit, name = ns.IsText(name) and name or nil, value = value, tanking = ns.IsTrue(tanking),
class = class, raw = ns.IsNumber(raw) and raw or nil }
list[#list + 1] = entry
if entry.tanking then
tank = max(tank, value)
end
end
end
end
end
table.sort(list, byThreat)
if tank == 0 and list[1] then
tank = list[1].value
end
for _, entry in ipairs(list) do
entry.percent = tank > 0 and entry.value / tank * 100 or 0
end
return list, hidden and #list == 0
end
-- Pulling threat: 110% of the tank's in melee range, 130% at range.
function module.PullAt(mob)
local melee = _G.CheckInteractDistance and CheckInteractDistance(mob, 3)
return ns.IsTrue(melee) and 110 or 130
end
-- Whether you play a tank right now: your spec's role, the role you're given in the group, or a
-- tanking stance or form (Defensive Stance, Bear Form, Righteous Fury).
local TANK_FORMS = { [18] = true, [5] = true, [8] = true }
local RIGHTEOUS_FURY = 25780
function module.IsTank()
local S = _G.C_SpecializationInfo
local GetSpecialization = S and S.GetSpecialization or _G.GetSpecialization
local GetSpecializationRole = S and S.GetSpecializationRole or _G.GetSpecializationRole
if GetSpecialization and GetSpecializationRole then
local ok, spec = pcall(GetSpecialization)
if ok and ns.IsNumber(spec) and spec > 0 then
local okRole, role = pcall(GetSpecializationRole, spec)
if okRole and role == "TANK" then
return true
end
end
end
local assigned = _G.UnitGroupRolesAssigned
if assigned and IsInGroup() then
local ok, role = pcall(assigned, "player")
if ok and role == "TANK" then
return true
end
end
local formID = _G.GetShapeshiftFormID
if formID then
local ok, form = pcall(formID)
if ok and ns.IsNumber(form) and TANK_FORMS[form] then
return true
end
end
local _, class = UnitClass("player")
local C = _G.C_UnitAuras
if class == "PALADIN" and C and C.GetPlayerAuraBySpellID then
local ok, aura = pcall(C.GetPlayerAuraBySpellID, RIGHTEOUS_FURY)
if ok and aura then
return true
end
end
return false
end
-- Threat shown as 12.3k.
function module.Short(value)
value = value / 100 -- the game counts threat in hundredths
if value >= 1000000 then
return format("%.1fm", value / 1000000)
elseif value >= 1000 then
return format("%.1fk", value / 1000)
end
return format("%d", floor(value + 0.5))
end

local frame, rows, warned
local function row(i)
local r = rows[i]
if r then
return r
end
r = CreateFrame("StatusBar", nil, frame)
r:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
r:SetHeight(ROW - 1)
-- Row i always sits in the same place: anchored once, not on every draw.
r:SetPoint("TOPLEFT", 4, -20 - (i - 1) * ROW)
r:SetPoint("TOPRIGHT", -4, -20 - (i - 1) * ROW)
r:SetMinMaxValues(0, 100)
r.back = r:CreateTexture(nil, "BACKGROUND")
r.back:SetAllPoints()
r.back:SetColorTexture(0, 0, 0, 0.4)
r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.name:SetPoint("LEFT", 4, 0)
r.name:SetJustifyH("LEFT")
r.name:SetWordWrap(false)
r.value = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.value:SetPoint("RIGHT", -4, 0)
r.name:SetPoint("RIGHT", r.value, "LEFT", -4, 0)
rows[i] = r
return r
end
local function classColor(class)
local c = class and (_G.CUSTOM_CLASS_COLORS or _G.RAID_CLASS_COLORS)
c = c and c[class]
if c then
return c.r, c.g, c.b
end
return 0.6, 0.6, 0.6
end
local function wanted()
if ns.EditMode.IsActive() then
return true
end
if module.db.combatOnly and not UnitAffectingCombat("player") then
return false
end
if module.db.groupOnly and not IsInGroup() then
return false
end
return true
end
local SAMPLE = {
{ name = "Tank", value = 520000, percent = 100, tanking = true, class = "WARRIOR" },
{ name = UnitName("player") or "You", value = 455000, percent = 87.5, class = "MAGE", unit = "player" },
{ name = "Rogue", value = 300000, percent = 57.7, class = "ROGUE" },
{ name = "Priest", value = 120000, percent = 23.1, class = "PRIEST" },
}
local function draw()
if not frame then
return
end
if not wanted() then
frame:Hide()
return
end
local db = module.db
local mob = module.Mob()
local list, hidden = {}, false
if mob then
list, hidden = module.List(mob, module.Units(db.pets))
end
local pull = mob and module.PullAt(mob) or 110
local editing = ns.EditMode.IsActive()
if #list == 0 and editing then
list = SAMPLE
end
local mobName = mob and UnitName(mob)
frame.title:SetText(ns.IsText(mobName, true) and mobName or L.THREATMETER_TITLE)
local shown = min(#list, db.rows)
local mine
for i = 1, shown do
local e = list[i]
local r = row(i)
r:SetValue(min(100, e.percent))
r:SetStatusBarColor(classColor(e.class))
r.name:SetText((e.tanking and "|TInterface\\GroupFrame\\UI-Group-MainTankIcon:12|t " or "") .. (e.name or "?"))
r.value:SetText(format("%s  %d%%", module.Short(e.value), floor(e.percent + 0.5)))
r:Show()
if e.unit == "player" then
mine = e
end
end
for i = shown + 1, #rows do
rows[i]:Hide()
end
-- The line where you'd pull: where your share reaches 110% or 130% of the tank's.
-- As a tank, pulling threat is the job: no warning (unless asked for).
local quiet = not db.tankWarn and module.IsTank()
local danger = not quiet and mine and not mine.tanking and mine.percent >= db.warn and db.warn > 0
if hidden and #list == 0 then
frame.pull:SetText(L.THREATMETER_HIDDEN)
else
frame.pull:SetText(not quiet and mine and not mine.tanking and format(L.THREATMETER_PULL, pull, floor(mine.percent + 0.5)) or "")
end
if danger and not warned then
warned = true
ns.Sounds.PlayOption(module, "sound")
if db.flash then
frame.flash:Show()
C_Timer.After(0.6, function()
frame.flash:Hide()
end)
end
elseif not danger and (not mine or mine.percent < db.warn - 10) then
warned = false
end
frame:SetHeight(24 + max(1, shown) * ROW + 14)
frame:Show()
end
module.draw = draw
local function place()
if not frame then
return
end
frame:SetScale(module.db.scale / 100)
frame:SetWidth(module.db.width)
ns.EditMode.Place(frame, module.db.x, module.db.y)
end
local function build()
frame = CreateFrame("Frame", "MyForeverSuiteThreatMeter", UIParent)
frame:SetFrameStrata("MEDIUM")
frame:SetSize(220, 80)
frame:SetPoint("CENTER", 300, -100)
frame.box = ns.Frames.StyledBox(frame)
frame.box:SetAllPoints()
frame.box:SetFrameLevel(frame:GetFrameLevel())
ns.Frames.StyleBox(frame.box, true, 80)
frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
frame.title:SetPoint("TOPLEFT", 6, -5)
frame.title:SetPoint("TOPRIGHT", -6, -5)
frame.title:SetJustifyH("LEFT")
frame.title:SetWordWrap(false)
-- Bounded on both sides: the meter can be 140 wide, too narrow for the whole pull line.
frame.pull = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
frame.pull:SetPoint("BOTTOMLEFT", 6, 4)
frame.pull:SetPoint("BOTTOMRIGHT", -6, 4)
frame.pull:SetJustifyH("LEFT")
frame.pull:SetWordWrap(false)
frame.flash = frame:CreateTexture(nil, "OVERLAY")
frame.flash:SetAllPoints()
frame.flash:SetColorTexture(1, 0, 0, 0.35)
frame.flash:Hide()
rows = {}
frame:Hide()
end
local ticker
-- UNIT_THREAT_LIST_UPDATE fires for every mob in the fight, many times a second in a group:
-- one redraw per burst is enough (the ticker redraws every 0.5 s anyway).
local drawSoon = ns.Frames.Coalesce(function() draw() end, 0.1, module)
function module:OnEnable()
if not frame then
build()
end
place()
ticker = ticker or C_Timer.NewTicker(0.5, function()
if module.enabled then
draw()
end
end)
self:On("PLAYER_TARGET_CHANGED", draw)
self:On("UNIT_THREAT_LIST_UPDATE", drawSoon)
self:On("PLAYER_REGEN_DISABLED", draw)
self:On("PLAYER_REGEN_ENABLED", function()
warned = false
draw()
end)
self:On("GROUP_ROSTER_UPDATE", draw)
ns.EditMode.RegisterModule(self, frame, L.THREATMETER_TITLE, place, draw)
draw()
end
function module:OnDisable()
if ticker then
ticker:Cancel()
ticker = nil
end
if frame then
frame:Hide()
ns.EditMode.Unregister(frame)
end
end
function module:OnOptionChanged()
place()
draw()
end
