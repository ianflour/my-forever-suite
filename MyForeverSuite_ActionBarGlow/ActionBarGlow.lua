local _, ns = ...
local _G, ipairs, pairs, type, select = _G, ipairs, pairs, type, select
local GetActionCount, GetActionCooldown = GetActionCount, GetActionCooldown
local IsConsumableAction, IsStackableAction = IsConsumableAction, IsStackableAction
local InCombatLockdown, GetTime = InCombatLockdown, GetTime
local L = ns.L
local ActionButtons, Spellbook = ns.ActionButtons, ns.Spellbook
local readable = ns.IsReadable
-- Lights up action buttons that want doing: a self buff you're missing, a weapon buff (Rockbiter,
-- poison, oil, sharpening stone) with nothing on the weapon, a reagent or consumable running low,
-- a spell on an old rank, and a long cooldown that just came back. The glow is a frame of our own
-- on top of the button: nothing of the game's buttons is touched.
local module = ns.NewModule("ActionBarGlow", L.ACTIONBARGLOW_DESC, {
enabled = false,
buffs = true,
weapon = true,
reagents = true,
low = 5,
ranks = false,
ready = true,
readyLong = 20,
combat = false,
paused = false,
})
module.title = L.ACTIONBARGLOW_TITLE
module.category = "interface"
module.added = "1.12.0"
module.options = {
{ key = "buffs", name = L.ACTIONBARGLOW_BUFFS, description = L.ACTIONBARGLOW_BUFFS_DESC },
{ key = "weapon", name = L.ACTIONBARGLOW_WEAPON, description = L.ACTIONBARGLOW_WEAPON_DESC },
{ key = "reagents", name = L.ACTIONBARGLOW_REAGENTS, description = L.ACTIONBARGLOW_REAGENTS_DESC },
{ key = "low", name = L.ACTIONBARGLOW_LOW, description = L.ACTIONBARGLOW_LOW_DESC, min = 1, max = 20, step = 1,
format = "%d" },
{ key = "ranks", name = L.ACTIONBARGLOW_RANKS, description = L.ACTIONBARGLOW_RANKS_DESC },
{ key = "ready", name = L.ACTIONBARGLOW_READY, description = L.ACTIONBARGLOW_READY_DESC },
{ key = "readyLong", name = L.ACTIONBARGLOW_READY_LONG, description = L.ACTIONBARGLOW_READY_LONG_DESC, min = 5,
max = 300, step = 5, format = L.ACTIONBARGLOW_SECONDS },
{ key = "combat", name = L.ACTIONBARGLOW_COMBAT, description = L.ACTIONBARGLOW_COMBAT_DESC },
}
module.internal = {}
local internal = module.internal
-- Reasons, most pressing first, with their color.
local COLORS = {
reagent = { 1, 0.2, 0.2 },
weapon = { 1, 0.55, 0.1 },
buff = { 1, 0.9, 0.2 },
rank = { 0.6, 0.4, 1 },
ready = { 0.3, 1, 0.3 },
}
internal.COLORS = COLORS
-- Self buffs worth keeping up (any rank: matched by name). Rank 1 spell ids.
local BUFFS = {
1243, 1459, 1126, 467, 588, 687, 706, 168, 7302, 6117, 324, 6673, 19740, 19742, 20217, 1038, 14752, 976,
19506, 13165, 13163, 25780, 465, 7294, 19746, 15473, 20154, 21084,
}
-- Weapon buff spells (Shaman), and words in item names for poisons, oils and stones.
local WEAPON_SPELLS = { 8017, 8024, 8033, 8232 }
local WEAPON_ITEM_WORDS = { "Poison", "Sharpening Stone", "Weightstone", "Wizard Oil", "Mana Oil" }
local READY_FOR = 3

local function spellName(id)
local S = _G.C_Spell
local name = S and S.GetSpellName and S.GetSpellName(id)
return ns.IsText(name, true) and name or nil
end
local buffNames, weaponNames
local function names()
if buffNames then
return
end
buffNames, weaponNames = {}, {}
for _, id in ipairs(BUFFS) do
local name = spellName(id)
if name then
buffNames[name] = true
end
end
for _, id in ipairs(WEAPON_SPELLS) do
local name = spellName(id)
if name then
weaponNames[name] = true
end
end
end
local function hasAura(name)
local U = _G.C_UnitAuras
if U and U.GetAuraDataBySpellName then
local ok, data = pcall(U.GetAuraDataBySpellName, "player", name, "HELPFUL")
if ok then
return data ~= nil
end
end
local A = _G.AuraUtil
if A and A.FindAuraByName then
return A.FindAuraByName(name, "player", "HELPFUL") ~= nil
end
return true
end
internal.hasAura = hasAura
local function weaponBuffed()
local get = _G.GetWeaponEnchantInfo
if not get then
return true
end
local main, _, _, _, off = get()
if not ns.IsTrue(main) then
return false
end
-- A weapon in the off hand (not a shield or held item) needs its own coat too.
local id = _G.GetInventoryItemID("player", 17)
local C = _G.C_Item
if id and C and C.GetItemInfoInstant then
local classID = select(6, C.GetItemInfoInstant(id))
if classID == 2 and not ns.IsTrue(off) then
return false
end
end
return true
end
internal.weaponBuffed = weaponBuffed
function internal.IsWeaponItem(name)
if not ns.IsText(name, true) then
return false
end
for _, word in ipairs(WEAPON_ITEM_WORDS) do
if name:find(word, 1, true) then
return true
end
end
return false
end
-- The best rank of each spell you know, by name.
local best
local function bestRanks()
if not best then
best = {}
local ranks = Spellbook.Available() and Spellbook.Ranks() or {}
for name, list in pairs(ranks) do
best[name] = list[#list].rank
end
end
return best
end
-- Cooldowns: when each slot's long cooldown ends, and until when it glows as ready.
local cooling, readyUntil = {}, {}
local function trackCooldown(slot)
local start, duration = GetActionCooldown(slot)
if not (readable(start) and readable(duration)) then
return
end
local now = GetTime()
if duration and duration >= module.db.readyLong and start > 0 then
cooling[slot] = start + duration
elseif cooling[slot] and (duration or 0) <= 1.5 then
if cooling[slot] <= now + 0.5 then
readyUntil[slot] = now + READY_FOR
end
cooling[slot] = nil
end
end

-- Why a button should glow, or nil.
function internal.Reason(button)
local db = module.db
local slot = button.action
if not (slot and readable(slot)) or slot == 0 then
return nil
end
local kind, id, subType = ActionButtons.Content(button)
if not kind then
return nil
end
names()
if db.reagents and (ns.IsTrue(IsConsumableAction(slot)) or ns.IsTrue(IsStackableAction(slot))) then
local count = GetActionCount(slot)
if readable(count) and count and count <= db.low then
return "reagent"
end
end
local spell = kind == "spell" and id or (kind == "macro" and readable(subType) and subType == "spell" and id)
local name = spell and spellName(spell)
local buffed = internal.weaponNow
if buffed == nil then
buffed = weaponBuffed()
end
if db.weapon and not buffed then
local itemName = kind == "item" and _G.C_Item.GetItemNameByID(id)
if (name and weaponNames[name]) or internal.IsWeaponItem(itemName) then
return "weapon"
end
end
if db.buffs and name and buffNames[name] and not hasAura(name) then
return "buff"
end
if db.ranks and spell then
local rank = Spellbook.Rank(spell)
local top = name and bestRanks()[name]
if rank and top and rank < top then
return "rank"
end
end
if db.ready then
trackCooldown(slot)
local until_ = readyUntil[slot]
if until_ and until_ > GetTime() then
return "ready"
end
end
return nil
end

-- The glow: a soft pulsing border of our own.
local marks = ActionButtons.Marks(function(frame)
local glow = frame:CreateTexture(nil, "OVERLAY")
glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
glow:SetBlendMode("ADD")
glow:SetPoint("CENTER")
frame.glow = glow
local pulse = frame:CreateAnimationGroup()
pulse:SetLooping("BOUNCE")
local fade = pulse:CreateAnimation("Alpha")
fade:SetFromAlpha(1)
fade:SetToAlpha(0.35)
fade:SetDuration(0.6)
frame.pulse = pulse
end)
local function show(button, reason)
local frame = reason and marks.Get(button) or marks.Find(button)
if not frame then
return
end
if not reason then
frame:Hide()
frame.pulse:Stop()
return
end
local size = button:GetWidth()
if ns.IsNumber(size) then
frame.glow:SetSize(size * 1.8, size * 1.8)
end
local color = COLORS[reason]
frame.glow:SetVertexColor(color[1], color[2], color[3])
frame:Show()
if not frame.pulse:IsPlaying() then
frame.pulse:Play()
end
end
local function refresh()
if not module.enabled then
return
end
local quiet = module.db.paused or (InCombatLockdown() and not module.db.combat)
local any = false
-- the weapon's coating is the same for every button: ask once
internal.weaponNow = not module.db.weapon or weaponBuffed()
ActionButtons.Each(function(button)
local reason = not quiet and button:IsVisible() and internal.Reason(button) or nil
any = any or reason == "ready"
show(button, reason)
end)
internal.weaponNow = nil
return any
end
internal.refresh = refresh
local queue = ns.Frames.Coalesce(refresh, 0.2, module)
-- Ready glows end on their own: look again a little after.
local readyTimer = ns.Frames.Timer(module)
local function onCooldown()
queue()
readyTimer:Start(READY_FOR + 0.3, queue)
end
local function onSpells()
best = nil
buffNames = nil
queue()
end
function module.Toggle()
module.db.paused = not module.db.paused
module:Print(module.db.paused and L.ACTIONBARGLOW_PAUSED or L.ACTIONBARGLOW_RESUMED)
queue()
end
module.actions = {
{ name = L.ACTIONBARGLOW_TOGGLE, button = L.ACTIONBARGLOW_TOGGLE_BUTTON, description = L.ACTIONBARGLOW_TOGGLE_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.ACTIONBARGLOW_MACRO_WHAT, "Bar Glow - MFS", "Spell_Holy_SurgeOfLight", "/barglow"),
}
function module:OnEnable()
self:OnUnit("UNIT_AURA", { "player" }, queue)
self:OnUnit("UNIT_INVENTORY_CHANGED", { "player" }, queue)
self:On("ACTIONBAR_SLOT_CHANGED", queue)
self:On("ACTIONBAR_PAGE_CHANGED", queue)
self:On("UPDATE_BONUS_ACTIONBAR", queue)
self:On("UPDATE_SHAPESHIFT_FORM", queue)
self:On("BAG_UPDATE_DELAYED", queue)
self:On("ACTIONBAR_UPDATE_COOLDOWN", onCooldown)
self:On("SPELL_UPDATE_COOLDOWN", onCooldown)
self:On("PLAYER_REGEN_ENABLED", queue)
self:On("PLAYER_REGEN_DISABLED", queue)
self:On("SPELLS_CHANGED", onSpells)
self:On("PLAYER_ENTERING_WORLD", onSpells)
ActionButtons.Watch(self, queue)
ns.Slash.Add("MFSBARGLOW", "/barglow", function() module.Toggle() end, L.ACTIONBARGLOW_SLASH_HELP)
queue()
end
function module:OnDisable()
ns.Slash.Remove("MFSBARGLOW", "/barglow")
marks.HideAll()
cooling, readyUntil = {}, {}
end
function module:OnOptionChanged()
if self.enabled then
queue()
end
end
