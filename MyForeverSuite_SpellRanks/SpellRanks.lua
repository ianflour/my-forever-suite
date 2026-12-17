local _, ns = ...
local ipairs, pairs, format, pcall = ipairs, pairs, string.format, pcall
local C_Spell, InCombatLockdown = C_Spell, InCombatLockdown
local GetCursorInfo, PlaceAction, ClearCursor = GetCursorInfo, PlaceAction, ClearCursor
local Enum, GameTooltip = Enum, GameTooltip
local L = ns.L
local readable = ns.IsReadable
local Frames = ns.Frames
local ActionButtons, Spellbook, ItemButtons = ns.ActionButtons, ns.Spellbook, ns.ItemButtons
local module = ns.NewModule("SpellRanks", L.SPELLRANKS_DESC, {
enabled = false,
style = "badge",
corner = "TOPRIGHT",
size = 18,
padding = 1,
tooltip = true,
replace = false,
chat = true,
})
module.title = L.SPELLRANKS_TITLE
module.category = "character"
local function hasBadge(db)
return db.style == "badge"
end
module.options = {
{
key = "style", name = L.SPELLRANKS_STYLE, description = L.SPELLRANKS_STYLE_DESC,
choices = {
{ "badge", L.SPELLRANKS_STYLE_BADGE },
{ "tint", L.SPELLRANKS_STYLE_TINT },
},
},
ItemButtons.CornerOption(L.SPELLRANKS_CORNER_DESC, nil, { shown = hasBadge, added = "1.2.0" }),
ItemButtons.SizeOption(L.SPELLRANKS_SIZE, L.SPELLRANKS_SIZE_DESC, nil, { shown = hasBadge, added = "1.2.0" }),
ItemButtons.PaddingOption(nil, { shown = hasBadge, added = "1.2.0" }),
{ key = "tooltip", name = L.SPELLRANKS_TOOLTIP, description = L.SPELLRANKS_TOOLTIP_DESC },
{ key = "replace", name = L.SPELLRANKS_REPLACE, description = L.SPELLRANKS_REPLACE_DESC, added = "1.7.0" },
ns.ChatOption(L.SPELLRANKS_CHAT_DESC),
}
local DELAY = 0.2
local ACTION_BUTTON = 45
local ALERT_ATLAS = "services-icon-warning"
local ALERT_FILE = "Interface\\DialogFrame\\DialogAlertIcon"
local known
local bestID = {}
local lowSlots = {}
local lastCount = 0
local rankOf = {}
local function spellRank(spellID)
local hit = rankOf[spellID]
if hit then
return hit[1], hit[2]
end
local name, text = C_Spell.GetSpellName(spellID), C_Spell.GetSpellSubtext(spellID)
if not name or text == nil then
if C_Spell.RequestLoadSpellData then
C_Spell.RequestLoadSpellData(spellID)
end
return nil
end
if not readable(text) then
return name, nil
end
local rank = Spellbook.Rank(spellID)
rankOf[spellID] = { name, rank }
return name, rank
end
local isHighest = C_ActionBar and C_ActionBar.IsHighestSpellRank
local function gameSaysHighest(spellID)
if not (isHighest and readable(spellID)) then
return nil
end
local ok, top = pcall(isHighest, spellID)
if ok and readable(top) then
return top and true or false
end
return nil
end
local function lowerRank(spellID)
local name, rank = spellRank(spellID)
local best = name and rank and known and known[name]
if not (best and rank < best) or gameSaysHighest(spellID) then
return nil
end
return name, rank, best
end
local function scan()
local best = {}
bestID = {}
local ranks, complete = Spellbook.Ranks()
for name, list in pairs(ranks) do
best[name] = list[#list].rank
bestID[name] = list[#list].id
end
return best, complete
end
local function slotSpell(button)
local kind, id, subType = ActionButtons.Content(button)
if not (kind and id) then
return nil
end
if kind == "macro" then
return readable(subType) and subType == "spell" and id or nil
end
return kind == "spell" and id or nil
end
local marks = ActionButtons.Marks(function(frame)
frame.tint = frame:CreateTexture(nil, "OVERLAY")
frame.tint:SetPoint("TOPLEFT", 2, -2)
frame.tint:SetPoint("BOTTOMRIGHT", -2, 2)
frame.tint:SetColorTexture(1, 0.1, 0.1, 0.4)
frame.badge = frame:CreateTexture(nil, "OVERLAY", nil, 2)
if Frames.HasAtlas(ALERT_ATLAS) then
frame.badge:SetAtlas(ALERT_ATLAS)
else
frame.badge:SetTexture(ALERT_FILE)
end
end)
local function mark(button, on)
local frame = on and marks.Get(button) or marks.Find(button)
if not frame then
return
end
frame:SetShown(on)
local db = module.db
local tint = db.style == "tint"
frame.tint:SetShown(tint)
frame.badge:SetShown(not tint)
ItemButtons.PlaceMark(frame.badge, frame, db, ACTION_BUTTON)
end
local function replace(button, name)
local action, id = button.action, bestID[name]
local pickup = C_Spell.PickupSpell
if not (id and pickup and PlaceAction and ClearCursor and readable(action) and action)
or ActionButtons.Content(button) ~= "spell" or GetCursorInfo() then
return false
end
local ok = pcall(function()
pickup(id)
if GetCursorInfo() == "spell" then
PlaceAction(action)
end
ClearCursor()
end)
local kind, now = ActionButtons.Content(button)
return ok and kind == "spell" and now == id
end
local Profiler = ns.Profiler
local PART_SCAN = Profiler.Part(module, L.SPELLRANKS_PART_SCAN)
local scanned = {}
local function scanBoth()
scanned[1], scanned[2] = scan()
return scanned
end
local function refresh()
if not module.enabled then
return
end
if not known then
local result = Profiler.Call(PART_SCAN, scanBoth)
local complete
known, complete = result[1], result[2]
module.incomplete = not complete
end
lowSlots = {}
local replaced = 0
local replacing = module.replace and module.db.replace and not InCombatLockdown()
ActionButtons.Each(function(button, bar, slotNumber)
local low = false
local spellID = slotSpell(button)
if spellID then
local name, rank, best = lowerRank(spellID)
if best and replacing and replace(button, name) then
replaced = replaced + 1
elseif best then
low = true
lowSlots[#lowSlots + 1] = { bar = bar, slot = slotNumber,
spellID = spellID, rank = rank, best = best }
end
end
mark(button, low)
end)
if not InCombatLockdown() then
module.replace = false
end
if replaced > 0 then
module:Print(format(ns.Text.Plural(L.SPELLRANKS_REPLACED, replaced), replaced))
end
if #lowSlots > lastCount and module.announce then
module:Print(format(ns.Text.Plural(L.SPELLRANKS_FOUND, #lowSlots), #lowSlots))
end
lastCount = #lowSlots
module.announce = false
end
local schedule = Frames.Coalesce(refresh, DELAY, module)
local function queue()
if module.enabled then
schedule()
end
end
local function onSpellsChanged()
known, rankOf = nil, {}
queue()
end
local function onLearned()
module.announce = true
module.replace = true
onSpellsChanged()
end
local function onLoaded()
if module.incomplete then
known, rankOf = nil, {}
end
queue()
end
local function onTooltip(tooltip, data)
if not (module.db.tooltip and known and tooltip == GameTooltip
and data and readable(data.id) and data.id) then
return
end
local _, _, best = lowerRank(data.id)
if best then
tooltip:AddDoubleLine(L.SPELLRANKS_BEST, format(L.SPELLRANKS_BEST_RANK, best), 1, 1, 1, 1, 1, 1)
end
end
function module:OnEnable()
if not Spellbook.Available() then
return
end
self:On("SPELLS_CHANGED", onSpellsChanged)
self:On("LEARNED_SPELL_IN_SKILL_LINE", onLearned)
self:On("PLAYER_LEVEL_UP", onLearned)
self:On("ACTIONBAR_SLOT_CHANGED", queue)
self:On("ACTIONBAR_PAGE_CHANGED", queue)
self:On("UPDATE_BONUS_ACTIONBAR", queue)
self:On("UPDATE_SHAPESHIFT_FORM", queue)
self:On("PLAYER_REGEN_ENABLED", queue)
ActionButtons.Watch(self, queue)
self:On("SPELL_DATA_LOAD_RESULT", onLoaded)
self:TooltipPostCall(Enum.TooltipDataType and Enum.TooltipDataType.Spell, onTooltip)
known, rankOf = nil, {}
lastCount = 0
queue()
end
function module:OnDisable()
marks.HideAll()
known, lowSlots, rankOf = nil, {}, {}
end
function module:OnOptionChanged(key)
if key == "replace" and self.db.replace and self.enabled then
module.replace = true
queue()
end
if (key == "style" or key == "corner" or key == "size" or key == "padding") and self.enabled then
queue()
end
end
ns.AddCommand("ranks", "", L.SPELLRANKS_COMMAND, function()
if not module.enabled then
ns.Print(L.SPELLRANKS_OFF)
return
end
if #lowSlots == 0 then
ns.Print(L.SPELLRANKS_NONE)
return
end
for _, entry in ipairs(lowSlots) do
local link = C_Spell.GetSpellLink(entry.spellID) or C_Spell.GetSpellName(entry.spellID)
ns.Print(format(L.SPELLRANKS_LINE, entry.bar, entry.slot, link, entry.rank, entry.best))
end
end, "SpellRanks")
