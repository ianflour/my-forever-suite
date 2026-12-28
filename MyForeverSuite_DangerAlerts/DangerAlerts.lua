local _, ns = ...
local type, format, pairs, tostring = type, string.format, pairs, tostring
local GetTime = GetTime
local L = ns.L
-- A sound when you stand in something bad. Without a list of spells, it goes by what the damage
-- is: fire, lava or slime underfoot; damage ticking from a spell that isn't a debuff on you (a
-- ground effect, like a fire patch or a blizzard); and damage from your own group. Any alert you
-- don't want can be ignored, and stays ignored.
local module = ns.NewModule("DangerAlerts", L.DANGERALERTS_DESC, {
enabled = false,
ground = "alarm",
environment = "alarm",
friendly = "buzz",
minimum = 0,
flash = true,
ignored = {},
})
module.title = L.DANGERALERTS_TITLE
module.category = "units"
module.added = "1.12.0"
module.options = {
ns.Sounds.Option("ground", L.DANGERALERTS_GROUND_DESC, { name = L.DANGERALERTS_GROUND }),
ns.Sounds.Option("environment", L.DANGERALERTS_ENVIRONMENT_DESC, { name = L.DANGERALERTS_ENVIRONMENT }),
ns.Sounds.Option("friendly", L.DANGERALERTS_FRIENDLY_DESC, { name = L.DANGERALERTS_FRIENDLY }),
{ key = "minimum", name = L.DANGERALERTS_MINIMUM, description = L.DANGERALERTS_MINIMUM_DESC, min = 0, max = 20, step = 1,
format = "%d%%" },
{ key = "flash", name = L.DANGERALERTS_FLASH, description = L.DANGERALERTS_FLASH_DESC },
}
local GAP = 1.5 -- seconds between two alerts
local TICKS, TICK_WINDOW = 2, 4
local HARMFUL_ENV = { FIRE = true, LAVA = true, SLIME = true }
local GROUP_FLAGS = 0x00000007 -- mine, party or raid
local lastAlert, lastSpell = 0, nil
local ticks = {}

local function hasAura(spellID)
local C = _G.C_UnitAuras
if C and C.GetPlayerAuraBySpellID then
local ok, aura = pcall(C.GetPlayerAuraBySpellID, spellID)
return ok and aura ~= nil
end
return false
end
local function bigEnough(amount)
local share = module.db.minimum
if not share or share <= 0 then
return true
end
local most = UnitHealthMax("player")
return ns.IsNumber(amount) and ns.IsNumber(most) and most > 0 and amount / most * 100 >= share
end
-- What kind of alert a combat log line is for you, if any: "ground", "environment" or
-- "friendly", and the spell. Arguments as CombatLogGetCurrentEventInfo returns them.
function module.Classify(me, now, ...)
local _, event, _, sourceGUID, _, sourceFlags, _, destGUID = ...
if destGUID ~= me or sourceGUID == me then
return nil
end
if event == "ENVIRONMENTAL_DAMAGE" then
local kind, amount = select(12, ...)
if HARMFUL_ENV[kind and tostring(kind):upper()] and bigEnough(amount) then
return "environment", "env:" .. tostring(kind):upper()
end
return nil
end
if event ~= "SPELL_PERIODIC_DAMAGE" and event ~= "SPELL_DAMAGE" then
return nil
end
local spellID, _, _, amount = select(12, ...)
if not ns.IsNumber(spellID) or module.db.ignored[spellID] or not bigEnough(amount) then
return nil
end
if type(sourceFlags) == "number" and bit.band(sourceFlags, GROUP_FLAGS) ~= 0 then
return "friendly", spellID
end
if event == "SPELL_PERIODIC_DAMAGE" and not hasAura(spellID) then
-- A ground effect ticks again and again: count the ticks.
local list = ticks[spellID] or {}
ticks[spellID] = list
list[#list + 1] = now
while list[1] and now - list[1] > TICK_WINDOW do
table.remove(list, 1)
end
if #list >= TICKS then
return "ground", spellID
end
end
end
local flash
local function showFlash()
if not module.db.flash then
return
end
if not flash then
flash = CreateFrame("Frame", nil, UIParent)
flash:SetAllPoints()
flash:SetFrameStrata("BACKGROUND")
local t = flash:CreateTexture(nil, "BACKGROUND")
t:SetAllPoints()
t:SetTexture("Interface\\FullScreenTextures\\LowHealth")
t:SetVertexColor(1, 0.3, 0)
flash.texture = t
flash:Hide()
end
flash:SetAlpha(0.8)
flash:Show()
C_Timer.After(0.5, function()
flash:Hide()
end)
end
function module.Alert(kind, spell, now)
if now - lastAlert < GAP then
return false
end
lastAlert, lastSpell = now, spell
ns.Sounds.PlayOption(module, kind)
if kind ~= "friendly" then
showFlash()
end
return true
end
local me
local function onCombatLog()
local get = _G.CombatLogGetCurrentEventInfo
if not get or ns.CombatLogRestricted() then
return
end
me = me or UnitGUID("player")
local now = GetTime()
local kind, spell = module.Classify(me, now, get())
if kind then
module.Alert(kind, spell, now)
end
end
local function spellName(spell)
if type(spell) ~= "number" then
return tostring(spell)
end
local C = _G.C_Spell
local name = C and C.GetSpellName and C.GetSpellName(spell) or (_G.GetSpellInfo and (GetSpellInfo(spell)))
return format("%s (%d)", name or "?", spell)
end
module.actions = {
{ name = L.DANGERALERTS_IGNORE, button = L.DANGERALERTS_IGNORE_BUTTON, description = L.DANGERALERTS_IGNORE_DESC,
fn = function()
if type(lastSpell) ~= "number" then
module:Print(L.DANGERALERTS_NOTHING)
return
end
module.db.ignored[lastSpell] = true
module:Print(format(L.DANGERALERTS_IGNORED, spellName(lastSpell)))
lastSpell = nil
end },
{ name = L.DANGERALERTS_UNIGNORE, button = L.DANGERALERTS_UNIGNORE_BUTTON, description = L.DANGERALERTS_UNIGNORE_DESC,
fn = function()
wipe(module.db.ignored)
module:Print(L.DANGERALERTS_CLEARED)
end },
{ name = L.SAMPLE_NAME, button = L.SAMPLE_BUTTON, description = L.DANGERALERTS_SAMPLE_DESC,
fn = function()
lastAlert = 0
module.Alert("ground", nil, GetTime())
end },
}
local listening
local function syncCombatLog()
-- Without CombatLogGetCurrentEventInfo (missing on this client) the handler can't read a line:
-- don't take the combat log's hundreds of events a second just to drop them.
local want = _G.CombatLogGetCurrentEventInfo ~= nil and not ns.CombatLogRestricted()
if want == (listening == true) then
return
end
listening = want
if want then
module:On("COMBAT_LOG_EVENT_UNFILTERED", onCombatLog)
else
module:Off("COMBAT_LOG_EVENT_UNFILTERED", onCombatLog)
wipe(ticks)
end
end
module.SyncCombatLog = syncCombatLog
function module:OnEnable()
me = UnitGUID("player")
listening = nil
syncCombatLog()
if ns.HasEvent("ADDON_RESTRICTION_STATE_CHANGED") then
self:On("ADDON_RESTRICTION_STATE_CHANGED", syncCombatLog)
end
self:On("PLAYER_ENTERING_WORLD", syncCombatLog)
self:On("PLAYER_REGEN_ENABLED", function()
wipe(ticks)
end)
end
function module:OnDisable()
wipe(ticks)
listening = nil
end
