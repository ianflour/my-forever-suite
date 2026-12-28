local _, ns = ...
local ipairs, GetTime, CreateFrame, UIParent = ipairs, GetTime, CreateFrame, UIParent
local UnitHealth, UnitHealthMax, UnitExists, UnitIsDead = UnitHealth, UnitHealthMax, UnitExists, UnitIsDead
local L = ns.L
local module = ns.NewModule("ProcWindows", L.PROCWINDOWS_DESC, {
enabled = false,
sound = "off",
size = 40,
scale = 100,
x = 0,
y = 60,
})
module.title = L.PROCWINDOWS_TITLE
module.category = "character"
module.options = {
ns.Sounds.Option("sound", L.PROCWINDOWS_SOUND_DESC),
{
key = "size", name = L.BUFFREMINDERS_SIZE, description = L.PROCWINDOWS_SIZE_DESC,
min = 24, max = 72, step = 2, format = "%d", editMode = true,
},
}
local SPELLS = {
7384,
6572,
14251,
19306,
1495,
}
-- Execute (any rank, by name): a window only while the target is under 20% health. When the game
-- keeps the target's health secret (often in combat) there's no icon: no guessing.
local EXECUTE = 5308
local LOW_HEALTH = 0.2
SPELLS[#SPELLS + 1] = EXECUTE
local function targetLow()
if not ns.IsTrue(UnitExists("target")) or ns.IsTrue(UnitIsDead("target")) then
return false
end
local now, top = UnitHealth("target"), UnitHealthMax("target")
if not (ns.IsNumber(now) and ns.IsNumber(top)) or top <= 0 then
return false
end
return now / top < LOW_HEALTH
end
local GCD = 1.6
local frame, sampling
local tracked = {}
local icons = {}
local open = {}
local function spellName(id)
local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
return ns.IsText(name, true) and name or nil
end
local function rebuild()
wipe(tracked)
local ranks = ns.Spellbook.Available() and ns.Spellbook.Ranks() or {}
for _, id in ipairs(SPELLS) do
local name = spellName(id)
if name and (ranks[name] or ns.Spellbook.IsKnown(id)) then
tracked[#tracked + 1] = { id = id, name = name, lowHealth = id == EXECUTE or nil,
icon = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id) or 134400 }
end
end
end
local function usable(name)
local ok, can = pcall(C_Spell.IsSpellUsable, name)
if not ok or not ns.IsReadable(can) or not can then
return false
end
local cooldown = C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(name)
if cooldown and ns.IsNumber(cooldown.duration) and ns.IsNumber(cooldown.startTime) then
if cooldown.duration > GCD and cooldown.startTime + cooldown.duration > GetTime() then
return false
end
end
return true
end
local function iconAt(i)
local icon = icons[i]
if not icon then
icon = CreateFrame("Frame", nil, frame)
icon.texture = icon:CreateTexture(nil, "ARTWORK")
icon.texture:SetAllPoints()
icon.texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
icon.glow = icon:CreateTexture(nil, "OVERLAY")
icon.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
icon.glow:SetBlendMode("ADD")
icon.glow:SetVertexColor(1, 0.9, 0.3)
icon.glow:SetPoint("CENTER")
icons[i] = icon
end
return icon
end
local function draw(list)
local size = module.db.size
for i, entry in ipairs(list) do
local icon = iconAt(i)
icon:SetSize(size, size)
icon.glow:SetSize(size * 1.8, size * 1.8)
icon:ClearAllPoints()
icon:SetPoint("LEFT", frame, "LEFT", (i - 1) * (size + 4), 0)
icon.texture:SetTexture(entry.icon)
icon:Show()
end
for i = #list + 1, #icons do
icons[i]:Hide()
end
end
local elapsed = 0
-- What's usable now, refilled ten times a second instead of made anew.
local usableNow = {}
local function look(_, step)
elapsed = elapsed + step
if elapsed < 0.1 then
return
end
elapsed = 0
if sampling then
return
end
local list, opened = usableNow, false
for i = #list, 1, -1 do
list[i] = nil
end
for _, spell in ipairs(tracked) do
local now = (not spell.lowHealth or targetLow()) and usable(spell.name)
if now then
list[#list + 1] = spell
if not open[spell.name] then
opened = true
end
end
open[spell.name] = now or nil
end
if opened then
ns.Sounds.PlayOption(module, "sound")
end
draw(list)
end
module.internal = { tracked = tracked, TargetLow = targetLow, Usable = usable, Rebuild = rebuild, Look = look }
local watcher
local function watch()
local on = module.enabled and #tracked > 0 and (UnitAffectingCombat("player") or UnitExists("target"))
if on then
watcher:Show()
else
watcher:Hide()
if not sampling then
draw({})
end
end
end
local function place()
local db = module.db
frame:SetSize(db.size * 3, db.size)
frame:SetScale(db.scale / 100)
ns.EditMode.Place(frame, db.x, db.y)
end
local function onEditMode(active)
sampling = active
if active then
draw({ { icon = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(7384) or 134400 } })
else
draw({})
watch()
end
end
local function onSpells()
rebuild()
watch()
end
function module:IsAvailable()
return C_Spell ~= nil and C_Spell.IsSpellUsable ~= nil
end
function module:OnEnable()
if not frame then
frame = CreateFrame("Frame", nil, UIParent)
frame:SetFrameStrata("MEDIUM")
watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", look)
watcher:Hide()
end
frame:Show()
place()
rebuild()
self:On("SPELLS_CHANGED", onSpells)
self:On("PLAYER_ENTERING_WORLD", onSpells)
self:On("PLAYER_REGEN_DISABLED", watch)
self:On("PLAYER_REGEN_ENABLED", watch)
self:On("PLAYER_TARGET_CHANGED", watch)
ns.EditMode.RegisterModule(self, frame, L.PROCWINDOWS_TITLE, place, onEditMode)
watch()
end
function module:OnDisable()
if frame then
ns.EditMode.Unregister(frame)
watcher:Hide()
draw({})
frame:Hide()
end
wipe(open)
end
function module:OnOptionChanged(key)
if key == "size" then
place()
elseif key == "sound" or key == "soundVolume" then
ns.Sounds.PlayOption(self, "sound")
end
end
module.actions = {
{
name = L.SAMPLE_NAME, button = L.SAMPLE_BUTTON, description = L.PROCWINDOWS_SAMPLE_DESC,
fn = function()
if not frame then
return
end
ns.Sounds.PlayOption(module, "sound")
draw({ { icon = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(7384) or 134400 } })
C_Timer.After(3, function()
if not sampling then
draw({})
end
end)
end,
},
}
