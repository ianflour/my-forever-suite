local _, ns = ...
local format, time, floor = string.format, time, math.floor
local GetTime, UnitGUID, UnitName, GetRealmName = GetTime, UnitGUID, UnitName, GetRealmName
local C_TradeSkillUI, C_Timer = C_TradeSkillUI, C_Timer
local L = ns.L
local module = ns.NewModule("ProfessionCooldowns", L.PROFESSIONCOOLDOWNS_DESC, {
enabled = false,
alts = true,
alert = true,
sound = "off",
chat = true,
characters = {},
})
module.title = L.PROFESSIONCOOLDOWNS_TITLE
module.category = "character"
module.options = {
{ key = "alts", name = L.PROFESSIONCOOLDOWNS_ALTS, description = L.PROFESSIONCOOLDOWNS_ALTS_DESC },
{ key = "alert", name = L.PROFESSIONCOOLDOWNS_ALERT, description = L.PROFESSIONCOOLDOWNS_ALERT_DESC },
ns.Sounds.Option("sound", L.PROFESSIONCOOLDOWNS_SOUND_DESC),
ns.ChatOption(L.PROFESSIONCOOLDOWNS_CHAT_DESC),
}
local MIN_COOLDOWN = 3 * 3600
local CHECK = 60
local FIRST_CHECK = 8
local CAST_LOOK = 1
local getSpellCooldown = C_Spell and C_Spell.GetSpellCooldown or GetSpellCooldown
local getSpellName = C_Spell and C_Spell.GetSpellName or function(id)
return (GetSpellInfo(id))
end
local ticker
local firstTimer = ns.Frames.Timer(module)
local function mine()
local guid = UnitGUID("player")
if not guid then
return nil
end
local all = module.db.characters
local entry = all[guid]
if not entry then
entry = { spells = {} }
all[guid] = entry
end
entry.name = format("%s-%s", UnitName("player") or "?", GetRealmName() or "?")
return entry
end
local function spellLeft(spellID)
if not getSpellCooldown then
return 0
end
local start, duration = getSpellCooldown(spellID)
if type(start) == "table" then
start, duration = start.startTime, start.duration
end
if not (ns.IsNumber(start) and ns.IsNumber(duration)) or start <= 0 or duration <= 0 then
return 0
end
return math.max(0, start + duration - GetTime())
end
local function track(spellID, left)
local entry = mine()
if not entry or not left or left <= 0 then
return
end
entry.spells[spellID] = {
name = getSpellName(spellID) or entry.spells[spellID] and entry.spells[spellID].name or tostring(spellID),
ready = time() + floor(left),
said = false,
}
end
local function scanWindow()
local T = C_TradeSkillUI
if not (T and T.GetAllRecipeIDs and T.GetRecipeCooldown) then
return
end
for _, recipeID in ipairs(T.GetAllRecipeIDs() or {}) do
local left = T.GetRecipeCooldown(recipeID)
if left and left > 0 then
track(recipeID, left)
end
end
end
local queueScan = ns.Frames.Coalesce(scanWindow, 1, module)
local function onCast(_, _, _, spellID)
if not spellID then
return
end
C_Timer.After(CAST_LOOK, function()
if not module.enabled then
return
end
local left = spellLeft(spellID)
if left < MIN_COOLDOWN and C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown then
left = math.max(left, C_TradeSkillUI.GetRecipeCooldown(spellID) or 0)
end
if left >= MIN_COOLDOWN then
track(spellID, left)
end
end)
end
local function say(spell, who)
local text = who and format(L.PROFESSIONCOOLDOWNS_READY_ALT, spell, who)
or format(L.PROFESSIONCOOLDOWNS_READY, spell)
module:Print(text)
if module.db.alert then
ns.Frames.ErrorMessage(text)
end
ns.Sounds.PlayOption(module, "sound")
end
local function check()
local now = time()
local me = UnitGUID("player")
for guid, entry in pairs(module.db.characters) do
local own = guid == me
if own or module.db.alts then
for _, spell in pairs(entry.spells or {}) do
if not spell.said and spell.ready <= now then
spell.said = true
say(spell.name, not own and entry.name or nil)
end
end
end
end
end
function module:OnEnable()
mine()
self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onCast)
self:On("TRADE_SKILL_SHOW", queueScan)
self:On("TRADE_SKILL_LIST_UPDATE", queueScan)
firstTimer:Start(FIRST_CHECK, check)
ticker = ticker or C_Timer.NewTicker(CHECK, function()
if module.enabled then
check()
end
end)
end
function module:OnDisable()
if ticker then
ticker:Cancel()
ticker = nil
end
end
function module:OnOptionChanged(key)
if key == "sound" or key == "soundVolume" then
ns.Sounds.PlayOption(self, "sound")
end
end
local function until_(ready)
local left = ready - time()
if left <= 0 then
return L.PROFESSIONCOOLDOWNS_NOW
end
return SecondsToTime and SecondsToTime(left, true) or format("%dh", floor(left / 3600))
end
module.actions = {
{
name = L.PROFESSIONCOOLDOWNS_LIST, button = L.PROFESSIONCOOLDOWNS_LIST_BUTTON,
description = L.PROFESSIONCOOLDOWNS_LIST_DESC,
fn = function()
local any = false
for _, entry in pairs(module.db.characters) do
for _, spell in pairs(entry.spells or {}) do
any = true
ns.Print(format("%s: %s - %s", entry.name or "?", spell.name, until_(spell.ready)))
end
end
if not any then
ns.Print(L.PROFESSIONCOOLDOWNS_NONE)
end
end,
},
{
name = L.SAMPLE_NAME, button = L.SAMPLE_BUTTON, description = L.PROFESSIONCOOLDOWNS_SAMPLE_DESC,
fn = function()
say(getSpellName(11479) or L.PROFESSIONCOOLDOWNS_TITLE)
end,
},
}
