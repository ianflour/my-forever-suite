local _, ns = ...
local format, time, floor = string.format, time, math.floor
local GetTime, UnitGUID, UnitName, GetRealmName = GetTime, UnitGUID, UnitName, GetRealmName
local C_TradeSkillUI, C_Timer, C_Spell, InCombatLockdown = C_TradeSkillUI, C_Timer, C_Spell, InCombatLockdown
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
module.added = "1.13.0"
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
-- Casts that aren't recipes but have a long profession cooldown (the Salt Shaker's own spell).
local EXTRA = { [19566] = true }
local function getSpellName(spellID)
local name = C_Spell.GetSpellName(spellID)
return ns.IsText(name, true) and name or nil
end
module.internal = {}
local internal = module.internal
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
local info = C_Spell.GetSpellCooldown(spellID)
local start, duration = info and info.startTime, info and info.duration
if not (ns.IsNumber(start) and ns.IsNumber(duration)) or start <= 0 or duration <= 0 then
return 0
end
return math.max(0, start + duration - GetTime())
end
-- On WoW Forever hundreds of recipes can share one cooldown (they all end at the same moment):
-- such a group is kept as one entry, so it's saved and announced once.
local SAME = 5
-- A cooldown that ended and was announced is dropped after this long.
local KEEP = 3 * 86400
local function sameGroup(a, b)
return math.abs(a - b) <= SAME
end
local function tidy(entry, now)
local spells = entry.spells
local seen = {}
for id, spell in pairs(spells) do
if type(spell) ~= "table" or not ns.IsNumber(spell.ready) or (spell.said and now - spell.ready > KEEP) then
spells[id] = nil
end
end
for id, spell in pairs(spells) do
for _, kept in ipairs(seen) do
if sameGroup(kept.ready, spell.ready) then
spells[id] = nil
break
end
end
if spells[id] then
seen[#seen + 1] = spell
end
end
end
local function track(spellID, left)
local entry = mine()
if not entry or not left or left <= 0 then
return
end
local now = time()
local ready = now + floor(left)
for id, spell in pairs(entry.spells) do
if id ~= spellID then
if sameGroup(spell.ready, ready) then
-- another recipe of the same shared cooldown already stands for it
spell.ready = math.max(spell.ready, ready)
return
elseif spell.said and spell.ready <= now then
-- ended and announced: a new cooldown has started since
entry.spells[id] = nil
end
end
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
-- Only your own professions: not another player's linked or guild list, or an NPC's.
for _, name in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting" }) do
if T[name] and ns.IsTrue(T[name]()) then
return
end
end
for _, recipeID in ipairs(T.GetAllRecipeIDs() or {}) do
-- only recipes you've learned (the window lists the ones you haven't, too)
local info = T.GetRecipeInfo and T.GetRecipeInfo(recipeID)
local learned = not info or info.learned ~= false
local left = learned and T.GetRecipeCooldown(recipeID)
if ns.IsNumber(left) and left >= MIN_COOLDOWN then
track(recipeID, left)
end
end
end
local queueScan = ns.Frames.Coalesce(scanWindow, 1, module)
-- A recipe (or one of the EXTRA spells): every other cast is ignored, with no timer made for it.
local function isTradeSkill(spellID)
if EXTRA[spellID] then
return true
end
local T = C_TradeSkillUI
local line = T and T.GetTradeSkillLineForRecipe and T.GetTradeSkillLineForRecipe(spellID)
if ns.IsNumber(line) and line > 0 then
return true
end
return ns.IsText(C_Spell.GetSpellTradeSkillLink and C_Spell.GetSpellTradeSkillLink(spellID), true)
end
internal.IsTradeSkill = isTradeSkill
local pending
local function lookAtCast()
local spellID = pending
pending = nil
if not (module.enabled and spellID) then
return
end
local left = spellLeft(spellID)
local T = C_TradeSkillUI
if left < MIN_COOLDOWN and T and T.GetRecipeCooldown then
local recipe = T.GetRecipeCooldown(spellID)
if ns.IsNumber(recipe) then
left = math.max(left, recipe)
end
end
if left >= MIN_COOLDOWN then
track(spellID, left)
end
end
local function onCast(_, _, _, spellID)
if InCombatLockdown() or not ns.IsNumber(spellID) or not isTradeSkill(spellID) then
return
end
-- One look a second after the last craft, however many were queued.
if not pending then
C_Timer.After(CAST_LOOK, lookAtCast)
end
pending = spellID
end
internal.OnCast = onCast
internal.LookAtCast = lookAtCast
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
tidy(entry, now)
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
