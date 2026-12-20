local _, ns = ...
local _G, ipairs, type, format, tonumber = _G, ipairs, type, string.format, tonumber
local CreateFrame, UIParent, UnitExists, UnitIsDeadOrGhost, UnitCanAttack, InCombatLockdown =
CreateFrame, UIParent, UnitExists, UnitIsDeadOrGhost, UnitCanAttack, InCombatLockdown
local L = ns.L
-- Text on screen: whether you reach it in melee or with your ranged weapon, and how many
-- yards away it is. The game gives addons no exact distance, so the yards are a band (13-23 yd)
-- from item range checks: DBM's when DBM is loaded, otherwise the same checks DBM measured on
-- Forever. Like DBM's /range, a distance can be picked with /yards to see if the target is inside.
local module = ns.NewModule("RangeText", L.RANGETEXT_DESC, {
enabled = false,
yards = true,
check = 0,
friendly = true,
combatOnly = false,
x = 0,
y = -120,
scale = 100,
})
module.title = L.RANGETEXT_TITLE
module.category = "units"
module.added = "1.21.0"
-- DBM's calibrated item checks for Classic Era and Forever (DBM-RangeCheck.lua): yards -> item.
-- 18 yards only answers for friendly units.
local ITEMS = {
{ 8, 8149 }, { 13, 17626 }, { 18, 6450 }, { 23, 17757 }, { 28, 13289 },
{ 33, 17202 }, { 38, 18904 }, { 48, 221316 }, { 103, 5418 },
}
module.ITEMS = ITEMS
local CHECKS = { 8, 13, 18, 23, 28, 33, 38, 48 }
local checkChoices = { { 0, L.RANGETEXT_CHECK_OFF } }
for _, yards in ipairs(CHECKS) do
checkChoices[#checkChoices + 1] = { yards, format(L.RANGETEXT_YARDS_N, yards) }
end
module.options = {
{ key = "yards", name = L.RANGETEXT_SHOW_YARDS, description = L.RANGETEXT_SHOW_YARDS_DESC },
{ key = "check", name = L.RANGETEXT_CHECK, description = L.RANGETEXT_CHECK_DESC, choices = checkChoices },
{ key = "friendly", name = L.RANGETEXT_FRIENDLY, description = L.RANGETEXT_FRIENDLY_DESC },
{ key = "combatOnly", name = L.RANGETEXT_COMBAT_ONLY, description = L.RANGETEXT_COMBAT_ONLY_DESC },
}
module.internal = {}
local internal = module.internal

local function answer(value)
if not ns.IsReadable(value) then
return nil
end
if value == true or value == 1 then
return true
elseif value == false or value == 0 then
return false
end
end
local function itemInRange(item, unit)
local C = _G.C_Item
local check = (C and C.IsItemInRange) or _G.IsItemInRange
if not check then
return nil
end
local ok, value = pcall(check, item, unit)
if not ok then
return nil
end
return answer(value)
end
-- The yards band a unit is in: min, max (max nil when it's farther than every check).
-- Returns nil when nothing could be measured.
function internal.Band(unit)
local dbm = _G.DBM
if type(dbm) == "table" and type(dbm.GetUnitMinMaxRange) == "function" then
local ok, low, high = pcall(dbm.GetUnitMinMaxRange, dbm, unit)
if ok and ns.IsNumber(low) and ns.IsNumber(high) and high > 0 then
if high == low then
return low, nil
end
return low, high
end
end
local low, measured = 0, false
for _, row in ipairs(ITEMS) do
local inRange = itemInRange(row[2], unit)
if inRange == true then
return low, row[1]
elseif inRange == false then
low, measured = row[1], true
end
end
if measured then
return low, nil
end
end
-- Melee: the Attack spell; your ranged weapon: the spell that shoots it.
local RANGED_SPELL = { [2] = 2480, [3] = 7918, [18] = 7919, [19] = 5019, [16] = 2764 }
local AUTO_SHOT = 75
local function spellInRange(spell, unit)
local C = _G.C_Spell
local check = (C and C.IsSpellInRange) or _G.IsSpellInRange
if not check then
return nil
end
local ok, value = pcall(check, spell, unit)
if not ok then
return nil
end
return answer(value)
end
function internal.RangedSpell()
local item = _G.GetInventoryItemID("player", 18)
if not item then
return nil
end
local C = _G.C_Item
local info = (C and C.GetItemInfoInstant) or _G.GetItemInfoInstant
if not info then
return nil
end
local _, _, _, _, _, class, subclass = info(item)
if class ~= 2 then
return nil
end
local _, token = _G.UnitClass("player")
if token == "HUNTER" and (subclass == 2 or subclass == 3 or subclass == 18) then
return AUTO_SHOT
end
return RANGED_SPELL[subclass]
end
-- "melee", "ranged", "close" (inside the ranged weapon's minimum range but not in melee),
-- "out", or nil when the game won't say.
function internal.State(unit, low, high)
local melee = spellInRange(6603, unit)
if melee == nil and high then
melee = high <= 8
end
if melee then
return "melee"
end
local spell = internal.RangedSpell()
if spell then
local ranged = spellInRange(spell, unit)
if ranged then
return "ranged"
elseif ranged == false and high and high <= 8 then
return "close"
end
end
if melee == false then
return "out"
end
end
function internal.BandText(low, high)
if not low then
return nil
elseif not high then
return format(L.RANGETEXT_OVER, low)
elseif low == 0 then
return format(L.RANGETEXT_WITHIN, high)
end
return format(L.RANGETEXT_BETWEEN, low, high)
end
-- The /yards check: true inside, false outside, nil unknown.
function internal.Inside(low, high, yards)
if not low or yards <= 0 then
return nil
end
if high and high <= yards then
return true
elseif low >= yards then
return false
end
end

local frame, stateText, yardsText
local COLORS = {
melee = { 0.25, 1, 0.25 }, ranged = { 0.4, 0.8, 1 }, close = { 1, 0.6, 0.1 }, out = { 1, 0.25, 0.25 },
}
local function wanted()
if not ns.IsTrue(UnitExists("target")) or ns.IsTrue(UnitIsDeadOrGhost("target")) then
return false
end
if module.db.combatOnly and not InCombatLockdown() then
return false
end
if not module.db.friendly and not ns.IsTrue(UnitCanAttack("player", "target")) then
return false
end
return true
end
function internal.Update()
if not frame then
return
end
if not wanted() then
stateText:SetText("")
yardsText:SetText("")
return
end
local low, high = internal.Band("target")
local state = internal.State("target", low, high)
if state then
local c = COLORS[state]
stateText:SetText(L["RANGETEXT_STATE_" .. state:upper()])
stateText:SetTextColor(c[1], c[2], c[3])
else
stateText:SetText("")
end
local line = module.db.yards and internal.BandText(low, high) or nil
local check = module.db.check or 0
if check > 0 then
local inside = internal.Inside(low, high, check)
if inside ~= nil then
local mark = inside and format(L.RANGETEXT_INSIDE, check) or format(L.RANGETEXT_OUTSIDE, check)
mark = (inside and "|cff40ff40" or "|cffff4040") .. mark .. "|r"
line = line and (line .. "  ·  " .. mark) or mark
end
end
yardsText:SetText(line or "")
end
local function layout()
if not frame or InCombatLockdown() then
return
end
frame:SetScale(module.db.scale / 100)
ns.EditMode.Place(frame, module.db.x, module.db.y)
end
local function build()
frame = CreateFrame("Frame", "MyForeverSuiteRangeText", UIParent)
frame:SetSize(200, 40)
frame:SetFrameStrata("MEDIUM")
stateText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
stateText:SetPoint("TOP", 0, 0)
yardsText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
yardsText:SetPoint("TOP", stateText, "BOTTOM", 0, -2)
frame:SetScript("OnUpdate", ns.Frames.Throttled(0.1, function()
internal.Update()
end))
end
-- Loads the checks' items so the game can answer for them.
local function preload()
local C = _G.C_Item
if C and C.RequestLoadItemDataByID then
for _, row in ipairs(ITEMS) do
pcall(C.RequestLoadItemDataByID, row[2])
end
end
end
local function slash(text)
local yards = tonumber((text or ""):match("(%d+)"))
if not yards then
module.db.check = 0
module:Print(L.RANGETEXT_CHECK_CLEARED)
return
end
-- Like DBM: a distance without its own check goes up to the next one there is.
local picked = CHECKS[#CHECKS]
for _, value in ipairs(CHECKS) do
if yards <= value then
picked = value
break
end
end
module.db.check = picked
module:Print(format(L.RANGETEXT_CHECK_SET, picked))
internal.Update()
end
internal.slash = slash
function module:OnEnable()
preload()
ns.Slash.Add("MFSYARDS", "/yards", slash, L.RANGETEXT_SLASH_HELP)
ns.AfterCombat(function()
if not module.enabled then
return
end
if not frame then
build()
end
layout()
frame:Show()
ns.EditMode.RegisterModule(module, frame, L.RANGETEXT_TITLE, layout)
internal.Update()
end)
end
function module:OnDisable()
ns.Slash.Remove("MFSYARDS", "/yards")
ns.AfterCombat(function()
if frame and not module.enabled then
frame:Hide()
ns.EditMode.Unregister(frame)
end
end)
end
function module:OnOptionChanged()
internal.Update()
end
