local _, ns = ...
local ipairs, pairs, type, select, format, sort = ipairs, pairs, type, select, string.format, table.sort
local min, max, floor = math.min, math.max, math.floor
local CreateFrame, UIParent, GameTooltip = CreateFrame, UIParent, GameTooltip
local L = ns.L
-- Which class spells you can train now, which come in the next levels and what they cost, and
-- which need a talent first; spells quests teach, warlock grimoires and hunter pet skills; the
-- discount your reputation gets you; and the recipes your professions' trainers teach. Data from
-- What's Training (MIT License): TrainerData.lua, TrainerExtras.lua, TrainerRecipes.lua.
local module = ns.NewModule("WhatsTraining", L.WHATSTRAINING_DESC, {
enabled = false,
ahead = 10,
showKnown = false,
showTalent = true,
withTrainer = true,
button = true,
announce = true,
quests = true,
pets = true,
discount = true,
weapons = true,
byZone = false,
minimap = true,
-- "auto" (the cheapest), "none" (full price) or a faction id picked with the price button.
priceFaction = "auto",
dbicon = {},
tab = "class",
petLearned = {},
recipes = {},
x = 0,
y = 0,
moved = false,
})
module.title = L.WHATSTRAINING_TITLE
module.category = "character"
module.added = "1.12.0"
module.perCharacter = { petLearned = true, recipes = true, priceFaction = true }
module.options = {
{
key = "ahead", name = L.WHATSTRAINING_AHEAD, description = L.WHATSTRAINING_AHEAD_DESC,
min = 2, max = 60, step = 2, format = "%d",
},
{ key = "showTalent", name = L.WHATSTRAINING_SHOW_TALENT, description = L.WHATSTRAINING_SHOW_TALENT_DESC },
{ key = "showKnown", name = L.WHATSTRAINING_SHOW_KNOWN, description = L.WHATSTRAINING_SHOW_KNOWN_DESC },
{ key = "withTrainer", name = L.WHATSTRAINING_WITH_TRAINER, description = L.WHATSTRAINING_WITH_TRAINER_DESC },
{ key = "button", name = L.WHATSTRAINING_BUTTON, description = L.WHATSTRAINING_BUTTON_DESC },
{ key = "announce", name = L.WHATSTRAINING_ANNOUNCE, description = L.WHATSTRAINING_ANNOUNCE_DESC },
{ key = "quests", name = L.WHATSTRAINING_QUESTS, description = L.WHATSTRAINING_QUESTS_DESC },
{ key = "pets", name = L.WHATSTRAINING_PETS, description = L.WHATSTRAINING_PETS_DESC },
{ key = "discount", name = L.WHATSTRAINING_DISCOUNT, description = L.WHATSTRAINING_DISCOUNT_DESC },
{ key = "weapons", name = L.WHATSTRAINING_WEAPONS, description = L.WHATSTRAINING_WEAPONS_DESC },
{ key = "byZone", name = L.WHATSTRAINING_BYZONE, description = L.WHATSTRAINING_BYZONE_DESC },
{ key = "minimap", name = L.WHATSTRAINING_MINIMAP, description = L.WHATSTRAINING_MINIMAP_DESC },
}

-- The game's answers, looked up when called so tests can stand in for them.
local function api(name)
return _G[name]
end
local function isKnown(id)
local IsPlayerSpell, IsSpellKnown = api("IsPlayerSpell"), api("IsSpellKnown")
if IsPlayerSpell and ns.IsTrue(IsPlayerSpell(id)) then
return true
end
if IsSpellKnown and ns.IsTrue(IsSpellKnown(id)) then
return true
end
return ns.Spellbook and ns.Spellbook.IsKnown(id) and true or false
end
module.isKnown = isKnown
-- A pet skill or grimoire spell: known by your pet now, or seen learned before.
local function petKnows(id)
if module.db.petLearned[id] then
return true
end
local IsSpellKnown = api("IsSpellKnown")
if IsSpellKnown and ns.IsTrue(IsSpellKnown(id, true)) then
module.db.petLearned[id] = true
return true
end
return false
end
module.petKnows = petKnows
local function playerLevel()
local level = UnitLevel("player")
return ns.IsNumber(level) and level or 1
end

-- This character's spells: its class's, for its race and faction.
local entries, groupOf
local function load()
if entries then
return entries
end
entries, groupOf = {}, {}
local _, class = UnitClass("player")
local data = ns.TrainerData and ns.IsText(class) and ns.TrainerData[class]
if not data then
return entries
end
local race = select(3, UnitRace("player"))
local faction = UnitFactionGroup("player")
for _, spell in ipairs(data.spells) do
local fits = true
if spell.races then
fits = false
for _, id in ipairs(spell.races) do
if id == race then
fits = true
end
end
end
if spell.faction and spell.faction ~= faction then
fits = false
end
if fits then
entries[#entries + 1] = { id = spell[1], level = spell[2], cost = spell[3], req = spell.req,
talent = spell.talent, pet = spell.pet }
end
end
for _, group in ipairs(data.groups or {}) do
for index, id in ipairs(group) do
groupOf[id] = { group = group, index = index }
end
end
return entries
end
function module.Reload()
entries, groupOf = nil, nil
end
-- Known, or replaced by a later rank you know (some ranks take the old one's place).
local function knownOrReplaced(id)
if isKnown(id) then
return true
end
local place = groupOf and groupOf[id]
if place then
for i = place.index + 1, #place.group do
if isKnown(place.group[i]) then
return true
end
end
end
return false
end

-- What a quest-taught spell's quest is for this character's race: { level, area(s), quests }.
local function questFor(options, race)
for _, option in ipairs(options) do
if not option.races then
return option
end
for _, id in ipairs(option.races) do
if id == race then
return option
end
end
end
end
-- Adds the spells quests teach and the warlock's grimoires to a plan.
function module.Extras(plan, level, ahead)
local extras = ns.TrainerExtras
local _, class = UnitClass("player")
if not (extras and ns.IsText(class)) then
return
end
local race = select(3, UnitRace("player"))
for id, options in pairs(extras.quests[class] or {}) do
local quest = questFor(options, race)
if quest and quest.level <= level + ahead and not knownOrReplaced(id) then
plan.quests[#plan.quests + 1] = { id = id, level = quest.level, area = quest.area or (quest.areas and quest.areas[1]),
quest = quest.quests and quest.quests[1], quest_now = quest.level <= level }
end
end
sort(plan.quests, function(a, b)
if a.level ~= b.level then
return a.level < b.level
end
return a.id < b.id
end)
if class == "WARLOCK" then
local seen = {}
for _, t in ipairs(extras.tomes) do
local item, tomeLevel, cost, family, spell = t[1], t[2], t[3], t[4], t[5]
if tomeLevel <= level + ahead and not (spell and petKnows(spell)) and not seen[item] then
seen[item] = true
local entry = { item = item, level = tomeLevel, cost = cost, family = family, spell = spell,
now = tomeLevel <= level }
plan.tomes[#plan.tomes + 1] = entry
if entry.now then
plan.tomeCost = plan.tomeCost + cost
end
end
end
end
end
-- Trainer prices. On Forever, Honored or better with a faction whose trainers teach a spell takes
-- 10% off; PvP rank 3 (Sergeant) or higher takes another 10% at your own side's city factions.
-- Grimoire vendors give no discount on Forever.
local SIDE = { Alliance = 1, Horde = 2 }
local function pvpDiscount()
local rank = api("UnitPVPRank") and api("UnitPVPRank")("player")
return ns.IsNumber(rank) and rank >= 7
end
module.pvpDiscount = pvpDiscount
-- A faction's percent off and its name.
local function factionPct(key)
local extras = ns.TrainerExtras
local info = extras and extras.factions[key]
local R = _G.C_Reputation
local data = R and R.GetFactionDataByID and R.GetFactionDataByID(key)
local standing = type(data) == "table" and data.reaction
local pct = ns.IsNumber(standing) and standing >= 6 and 10 or 0
if info and info.side == SIDE[UnitFactionGroup("player")] and pvpDiscount() then
pct = pct + 10
end
local name = type(data) == "table" and ns.IsText(data.name) and data.name or ("#" .. key)
return pct, name
end
module.factionPct = factionPct
-- The factions whose trainers teach a role (your class, "PET") on your side.
local function roleKeys(role)
local extras = ns.TrainerExtras
local side = UnitFactionGroup("player")
return extras and extras.roles[role] and extras.roles[role][side] or {}
end
-- The factions of the weapon masters that teach a weapon skill.
local function masterKeys(weapon)
local extras = ns.TrainerExtras
local keys = {}
for _, npc in ipairs(weapon[UnitFactionGroup("player")] or {}) do
keys[#keys + 1] = extras.npcs[npc]
end
return keys
end
-- The discount for a role or a list of factions: with the price choice "none" nothing, with a
-- picked faction that one's (when it trains this), else the best. Returns percent and name.
function module.Discount(role)
if not module.db.discount or module.db.priceFaction == "none" then
return 0, nil
end
local keys = type(role) == "table" and role or roleKeys(role)
local picked = module.db.priceFaction
local best, bestName = 0, nil
for _, key in ipairs(keys) do
if type(picked) ~= "number" or key == picked then
local pct, name = factionPct(key)
if pct > best then
best, bestName = pct, name
end
end
end
return best, bestName
end
-- The price choices for your class: "auto", "none", then each faction that trains it.
function module.PriceChoices()
local _, class = UnitClass("player")
local list = { "auto", "none" }
for _, key in ipairs(ns.IsText(class) and roleKeys(class) or {}) do
list[#list + 1] = key
end
return list
end
local function priceLabel(choice)
if choice == "none" then
return L.WHATSTRAINING_PRICE_NONE
elseif type(choice) == "number" then
local pct, name = factionPct(choice)
return format(L.WHATSTRAINING_PRICE_FACTION, name, pct)
end
return L.WHATSTRAINING_PRICE_AUTO
end
module.priceLabel = priceLabel
-- Steps the price choice forward (or back).
function module.NextPrice(step)
local list = module.PriceChoices()
local at = 1
for i, choice in ipairs(list) do
if choice == module.db.priceFaction then
at = i
end
end
module.db.priceFaction = list[(at - 1 + (step or 1)) % #list + 1]
end
-- A cost after a discount, rounded as the trainers do.
function module.Discounted(cost, pct)
return floor((cost * (100 - (pct or 0)) + 50) / 100)
end
-- Sorts every spell into: "now" (trainable at your level), "later" (in the levels ahead), "talent"
-- (needs a talent you don't have), "known"; spells further ahead are left out. A rank whose
-- earlier rank isn't trained yet is "now" when that earlier rank is too: you train both at once.
function module.Plan(level, ahead)
level = level or playerLevel()
ahead = ahead or module.db.ahead
local plan = { now = {}, later = {}, talent = {}, known = {}, nowCost = 0, laterCost = 0, pet = {}, petCost = 0,
quests = {}, tomes = {}, tomeCost = 0, knownCost = 0, weapons = {} }
local ready = {}
local list = {}
for _, entry in ipairs(load()) do
list[#list + 1] = entry
end
sort(list, function(a, b)
if a.level ~= b.level then
return a.level < b.level
end
return a.id < b.id
end)
for _, entry in ipairs(list) do
local status
if entry.pet then
-- Hunter pet skills: trained for the pet at a pet trainer.
if not petKnows(entry.id) and entry.level <= level + ahead then
entry.now = entry.level <= level
plan.pet[#plan.pet + 1] = entry
if entry.now then
plan.petCost = plan.petCost + entry.cost
end
end
elseif knownOrReplaced(entry.id) then
status = "known"
elseif entry.talent and not isKnown(entry.talent) then
status = "talent"
elseif entry.level <= level then
status = "now"
for _, id in ipairs(entry.req or {}) do
if not (knownOrReplaced(id) or ready[id]) then
status = "later"
end
end
elseif entry.level <= level + ahead then
status = "later"
end
if status == "now" then
ready[entry.id] = true
plan.nowCost = plan.nowCost + entry.cost
elseif status == "later" then
plan.laterCost = plan.laterCost + entry.cost
end
if not entry.pet and status and (status ~= "talent" or entry.level <= level + ahead) then
local into = plan[status]
into[#into + 1] = entry
end
end
for _, entry in ipairs(plan.known) do
plan.knownCost = plan.knownCost + (entry.cost or 0)
end
module.Extras(plan, level, ahead)
plan.weapons = module.Weapons(level, ahead)
return plan
end
-- Weapon skills your class can still learn from a weapon master: { id, level, cost, weapon,
-- masters = { npc... }, now }. Ones further ahead than the levels shown are left out.
function module.Weapons(level, ahead)
local extras = ns.TrainerExtras
local _, class = UnitClass("player")
local list = {}
if not (extras and extras.weapons and ns.IsText(class)) then
return list
end
local side = UnitFactionGroup("player")
for _, weapon in ipairs(extras.weapons) do
local fits = false
for _, c in ipairs(weapon.classes) do
if c == class then
fits = true
end
end
local id, need, cost = weapon[1], weapon[2], weapon[3]
if fits and need <= level + ahead and not isKnown(id) and #(weapon[side] or {}) > 0 then
list[#list + 1] = { id = id, level = need, cost = cost, weapon = weapon, masters = weapon[side],
now = need <= level }
end
end
return list
end
-- A weapon master: { npc, name, area, map, x, y } (x and y 0..100).
function module.Master(npc)
local data = ns.TrainerExtras and ns.TrainerExtras.masters[npc]
if not data then
return nil
end
return { npc = npc, name = data[1], area = data[2], map = data[3], x = data[4], y = data[5] }
end
-- The name of a game area (a city), or "?".
local function areaName(area)
local name = area and _G.C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
return ns.IsText(name) and name or "?"
end
module.areaName = areaName
-- A map marker to a weapon master (or any { map, x, y, name }).
function module.MarkMaster(master)
if not (master and master.map and ns.WorldMap and ns.WorldMap.SetWaypoint) then
return false
end
local ok = ns.WorldMap.SetWaypoint(master.map, master.x / 100, master.y / 100, master.name)
if ok then
module:Print(format(L.WHATSTRAINING_MARKED, master.name, areaName(master.area)))
end
return ok
end

-- Recipes: the ones your professions' trainers teach that you don't know yet, by profession.
local RECIPES_AHEAD = 25
local function knowsRecipe(spell)
if module.db.recipes[spell] or isKnown(spell) then
return true
end
local rs = ns.modules.RecipeSources
if rs and not ns.Packs.IsStub(rs) and rs.enabled and rs.internal and rs.internal.remember then
local entry = rs.internal.remember()
if entry and entry.known and entry.known[spell] then
return true
end
end
return false
end
module.knowsRecipe = knowsRecipe
-- Profession specializations: only one of each group can be learned. The weapon masteries need
-- Weaponsmith first.
local SPEC_GROUP = {
[9788] = "smith", [9787] = "smith", -- Armorsmith, Weaponsmith
[17039] = "weapon", [17040] = "weapon", [17041] = "weapon", -- Swordsmith, Hammersmith, Axesmith
[10656] = "leather", [10658] = "leather", [10660] = "leather", -- Dragonscale, Elemental, Tribal
[20219] = "engineer", [20222] = "engineer", -- Gnomish, Goblin
[26797] = "tailor", [26798] = "tailor", [26801] = "tailor", -- Spellfire, Mooncloth, Shadoweave
}
local SPEC_PARENT = { [17039] = 9787, [17040] = 9787, [17041] = 9787 }
-- "ok" (no specialization needed, or you have it), "needs" (you can still pick it) or "locked"
-- (you chose a rival specialization).
local function specState(spec)
if not spec or isKnown(spec) then
return "ok"
end
-- Not learned yet: locked when a rival of it, or of a specialization it builds on, is known.
while spec and not isKnown(spec) do
local group = SPEC_GROUP[spec]
for rival, rivalGroup in pairs(SPEC_GROUP) do
if rival ~= spec and rivalGroup == group and isKnown(rival) then
return "locked"
end
end
spec = SPEC_PARENT[spec]
end
return "needs"
end
module.specState = specState
-- { { line, name, rank, now = {...}, later = {...}, locked = {...}, nowCost } } for the
-- professions you have. A recipe needing a specialization you haven't chosen yet is marked
-- (needsSpec); one for a rival specialization goes under locked.
function module.RecipePlan()
local list = {}
local P = ns.Professions
for line, recipes in pairs(ns.TrainerRecipes or {}) do
local rank, name
if P and P.Rank then
rank, name = P.Rank(line)
end
if ns.IsNumber(rank) then
if not ns.IsText(name) and P.LineName then
name = P.LineName(line)
end
local prof = { line = line, name = name or tostring(line), rank = rank, now = {}, later = {}, locked = {},
nowCost = 0 }
for _, r in ipairs(recipes) do
local spell, skill, cost, item, spec = r[1], r[2], r[3], r[4], r[5]
if skill <= rank + RECIPES_AHEAD and not knowsRecipe(spell) then
local entry = { id = spell, level = skill, cost = cost, item = item ~= 0 and item or nil, recipe = true,
spec = spec }
local state = specState(spec)
entry.needsSpec = state == "needs" and spec or nil
if state == "locked" then
prof.locked[#prof.locked + 1] = entry
elseif skill <= rank and not entry.needsSpec then
prof.now[#prof.now + 1] = entry
prof.nowCost = prof.nowCost + cost
else
prof.later[#prof.later + 1] = entry
end
end
end
list[#list + 1] = prof
end
end
sort(list, function(a, b)
return a.name < b.name
end)
return list
end
-- Recipes the open profession window shows as learned are noted for this character.
local function noteRecipes()
local T = _G.C_TradeSkillUI
if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo) then
return
end
local ok, ids = pcall(T.GetAllRecipeIDs)
for _, id in ipairs(ok and type(ids) == "table" and ids or {}) do
local info = T.GetRecipeInfo(id)
if type(info) == "table" and ns.IsTrue(info.learned) then
module.db.recipes[id] = true
end
end
end
module.noteRecipes = noteRecipes
-- "You have learned a new spell": a pet skill (with a spell link on Forever) is noted.
local function onSystem(_, message)
if not ns.IsText(message) then
return
end
local id = tonumber(message:match("|Hspell:(%d+)"))
if id then
local _, class = UnitClass("player")
local data = ns.TrainerData and ns.TrainerData[class]
for _, spell in ipairs(data and data.spells or {}) do
if spell[1] == id and spell.pet then
module.db.petLearned[id] = true
end
end
end
end
module.onSystem = onSystem
-- At a pet trainer, every skill it lists is one the hunter has learned.
local function notePetTrainer()
local C, T = _G.C_Trainer, _G.C_TooltipInfo
local kind = C and C.GetTrainerType and C.GetTrainerType()
local pet = _G.Enum and _G.Enum.TrainerType and _G.Enum.TrainerType.Pet
if not (kind and pet and kind == pet and T and T.GetTrainerService and api("GetNumTrainerServices")) then
return
end
for i = 1, api("GetNumTrainerServices")() or 0 do
local data = T.GetTrainerService(i)
if type(data) == "table" and ns.IsNumber(data.id) then
module.db.petLearned[data.id] = true
end
end
end
local function spellName(id)
local C = C_Spell
local name = C and C.GetSpellName and C.GetSpellName(id)
if not ns.IsText(name) and api("GetSpellInfo") then
name = api("GetSpellInfo")(id)
end
if not ns.IsText(name) then
if C and C.RequestLoadSpellData then
C.RequestLoadSpellData(id)
end
return nil
end
local rank = C and C.GetSpellSubtext and C.GetSpellSubtext(id)
if not ns.IsText(rank) and api("GetSpellSubtext") then
rank = api("GetSpellSubtext")(id)
end
return name, ns.IsText(rank) and rank ~= "" and rank or nil
end
local function spellIcon(id)
local C = C_Spell
local icon = C and C.GetSpellTexture and C.GetSpellTexture(id)
if not icon and api("GetSpellTexture") then
icon = api("GetSpellTexture")(id)
end
return icon or 134400
end

-- The rank of a spell you know that a new one would replace: the known entry with the same
-- name and the highest level (nil when you know none).
local function knownRankOf(entry)
if entry.weapon or entry.recipe or entry.item or entry.questID then
return nil
end
local name = spellName(entry.id)
if not name or isKnown(entry.id) then
return nil
end
local best
for _, other in ipairs(load()) do
if other.id ~= entry.id and not other.pet and isKnown(other.id) and spellName(other.id) == name
and (not best or other.level > best.level) then
best = other
end
end
return best and best.id
end
module.knownRankOf = knownRankOf
-- Holding Shift over a spell shows the rank you know beside it.
local compare
local function showCompare(owner, entry)
local knownId = IsModifiedClick and IsModifiedClick("COMPAREITEMS") and knownRankOf(entry)
if not knownId then
if compare then
compare:Hide()
end
return
end
compare = compare or CreateFrame("GameTooltip", "MyForeverSuiteTrainingCompare", UIParent, "GameTooltipTemplate")
compare:SetOwner(GameTooltip, "ANCHOR_NONE")
compare:SetSpellByID(knownId)
local _, rank = spellName(knownId)
compare:AddDoubleLine(L.WHATSTRAINING_COMPARE_KNOWN, rank or "", 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
compare:Show()
compare:ClearAllPoints()
local right = GameTooltip:GetRight()
local width = UIParent:GetWidth()
if ns.IsNumber(right) and ns.IsNumber(width) and right + compare:GetWidth() > width then
compare:SetPoint("TOPRIGHT", GameTooltip, "TOPLEFT", 0, 0)
else
compare:SetPoint("TOPLEFT", GameTooltip, "TOPRIGHT", 0, 0)
end
end
local hovered
local modifierWatch = CreateFrame("Frame")
modifierWatch:SetScript("OnEvent", function()
if hovered and hovered:IsVisible() and hovered:IsMouseOver() then
local onEnter = hovered:GetScript("OnEnter")
if onEnter then
onEnter(hovered)
end
else
hovered = nil
modifierWatch:UnregisterEvent("MODIFIER_STATE_CHANGED")
end
end)

-- The window.
local WIDTH, HEIGHT, ROW = 360, 520, 20
local window, rows, draw
local function savePosition()
local x, y = window:GetCenter()
local ux, uy = UIParent:GetCenter()
if ns.IsNumber(x) and ns.IsNumber(y) and ns.IsNumber(ux) and ns.IsNumber(uy) then
module.db.x, module.db.y, module.db.moved = floor(x - ux + 0.5), floor(y - uy + 0.5), true
end
end
local function place()
window:ClearAllPoints()
local trainer = _G.ClassTrainerFrame
if not module.db.moved and trainer and trainer:IsShown() then
window:SetPoint("TOPLEFT", trainer, "TOPRIGHT", -30, -12)
else
window:SetPoint("CENTER", UIParent, "CENTER", module.db.x or 0, module.db.y or 0)
end
end
local function newRow(parent)
local row = CreateFrame("Button", nil, parent)
row:SetHeight(ROW)
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(ROW - 2, ROW - 2)
row.icon:SetPoint("LEFT", 2, 0)
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.cost = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.cost:SetPoint("RIGHT", -2, 0)
row.cost:SetJustifyH("RIGHT")
row.name:SetPoint("RIGHT", row.cost, "LEFT", -6, 0)
row.header = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
row.header:SetPoint("LEFT", 2, 0)
row.header:SetPoint("RIGHT", -2, 0)
row.header:SetJustifyH("LEFT")
row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
row:RegisterForClicks("LeftButtonUp")
row:SetScript("OnClick", function(self)
local spell = self.spell
if spell and spell.masters then
-- A weapon skill: a map marker to the first of its masters (in your city, if one is).
local pick
local here = _G.C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
for _, npc in ipairs(spell.masters) do
local master = module.Master(npc)
if master and (not pick or master.map == here) then
pick = master
end
end
module.MarkMaster(pick)
elseif spell and spell.master then
module.MarkMaster(spell.master)
end
end)
row:SetScript("OnEnter", function(self)
local spell = self.spell
if spell then
hovered = self
modifierWatch:RegisterEvent("MODIFIER_STATE_CHANGED")
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
if spell.masters then
GameTooltip:SetSpellByID(spell.id)
GameTooltip:AddLine(" ")
GameTooltip:AddDoubleLine(L.WHATSTRAINING_TIP_LEVEL, spell.level, 1, 0.82, 0, 1, 1, 1)
GameTooltip:AddDoubleLine(L.WHATSTRAINING_TIP_COST, self.cost:GetText() or ns.Money(spell.cost), 1, 0.82, 0,
1, 1, 1)
for _, npc in ipairs(spell.masters) do
local master = module.Master(npc)
if master then
GameTooltip:AddLine(format(L.WHATSTRAINING_TIP_MASTER, master.name, areaName(master.area), master.x,
master.y), 1, 1, 1, true)
end
end
GameTooltip:AddLine(L.WHATSTRAINING_TIP_MARK, 0.2, 1, 0.2, true)
GameTooltip:Show()
return
end
if spell.item and not spell.recipe then
GameTooltip:SetItemByID(spell.item)
else
GameTooltip:SetSpellByID(spell.id)
end
GameTooltip:AddLine(" ")
GameTooltip:AddDoubleLine(spell.recipe and L.WHATSTRAINING_TIP_SKILL or L.WHATSTRAINING_TIP_LEVEL, spell.level,
1, 0.82, 0, 1, 1, 1)
if spell.questID or spell.area then
local title = spell.questID and _G.C_QuestLog and C_QuestLog.GetTitleForQuestID
and C_QuestLog.GetTitleForQuestID(spell.questID)
local zone = spell.area and _G.C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(spell.area)
GameTooltip:AddLine(format(L.WHATSTRAINING_TIP_QUEST, ns.IsText(title) and title or ("#" .. tostring(spell.questID)),
ns.IsText(zone) and zone or "?"), 1, 1, 1, true)
elseif spell.cost then
GameTooltip:AddDoubleLine(L.WHATSTRAINING_TIP_COST, ns.Money(spell.cost), 1, 0.82, 0, 1, 1, 1)
end
if spell.talent and not isKnown(spell.talent) then
local talent = spellName(spell.talent)
GameTooltip:AddLine(format(L.WHATSTRAINING_TIP_TALENT, talent or "?"), 1, 0.4, 0.4, true)
end
if spell.spec then
local state = specState(spell.spec)
if state ~= "ok" then
local specName = spellName(spell.spec) or ("#" .. spell.spec)
GameTooltip:AddLine(format(state == "locked" and L.WHATSTRAINING_TIP_SPEC_LOCKED or L.WHATSTRAINING_TIP_SPEC,
specName), 0.8, 0.6, 1, true)
end
end
if knownRankOf(spell) and not (IsModifiedClick and IsModifiedClick("COMPAREITEMS")) then
GameTooltip:AddLine(L.WHATSTRAINING_TIP_COMPARE, 0.5, 0.5, 0.5, true)
end
GameTooltip:Show()
showCompare(self, spell)
end
end)
row:SetScript("OnLeave", function()
hovered = nil
GameTooltip:Hide()
if compare then
compare:Hide()
end
end)
return row
end
local function moneyAfter(cost, pct)
if pct and pct > 0 and module.db.discount then
return ns.Money(module.Discounted(cost, pct))
end
return ns.Money(cost)
end
local function itemName(item)
local C = _G.C_Item
local name = C and C.GetItemNameByID and C.GetItemNameByID(item)
if not ns.IsText(name) and C and C.RequestLoadItemDataByID then
C.RequestLoadItemDataByID(item)
end
return ns.IsText(name) and name or nil
end
local function itemIcon(item)
local C = _G.C_Item
return C and C.GetItemIconByID and C.GetItemIconByID(item) or 134400
end
local function makeWindow()
local f = CreateFrame("Frame", "MyForeverSuiteWhatsTraining", UIParent)
f:SetSize(WIDTH, HEIGHT)
f:SetFrameStrata("HIGH")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(self)
self:StopMovingOrSizing()
savePosition()
end)
f.box = ns.Frames.StyledBox(f)
f.box:SetAllPoints()
ns.Frames.StyleBox(f.box, true, 92)
f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
f.title:SetPoint("TOPLEFT", 12, -10)
f.title:SetText(L.WHATSTRAINING_TITLE)
f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
f.close:SetPoint("TOPRIGHT", 2, 2)
f.summary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.summary:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -4)
f.summary:SetPoint("RIGHT", -12, 0)
f.summary:SetJustifyH("LEFT")
f.summary:SetSpacing(2)
f.tabs = {}
-- Which faction's discount the prices use: click for the next choice, right-click for the last.
f.price = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
f.price:SetSize(140, 20)
f.price:SetPoint("TOPRIGHT", -10, -62)
f.price:RegisterForClicks("LeftButtonUp", "RightButtonUp")
f.price:SetScript("OnClick", function(_, mouse)
module.NextPrice(mouse == "RightButton" and -1 or 1)
draw()
end)
f.price:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.WHATSTRAINING_PRICE_TITLE)
GameTooltip:AddLine(L.WHATSTRAINING_PRICE_HINT, 1, 1, 1, true)
if pvpDiscount() then
GameTooltip:AddLine(L.WHATSTRAINING_PVP_NOTE, 0.2, 1, 0.2, true)
end
GameTooltip:Show()
end)
f.price:SetScript("OnLeave", function() GameTooltip:Hide() end)
local made, box = pcall(CreateFrame, "EditBox", nil, f, "SearchBoxTemplate")
f.search = made and box or CreateFrame("EditBox", nil, f, "InputBoxTemplate")
f.search:SetSize(WIDTH - 30, 20)
f.search:SetPoint("TOPLEFT", 16, -88)
f.search:SetAutoFocus(false)
f.search:HookScript("OnTextChanged", function()
draw()
end)
for i, tab in ipairs({ { "class", L.WHATSTRAINING_TAB_CLASS }, { "professions", L.WHATSTRAINING_TAB_PROFESSIONS } }) do
local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
b:SetSize(96, 20)
b:SetPoint("TOPLEFT", 10 + (i - 1) * 100, -62)
b:SetText(tab[2])
b:SetScript("OnClick", function()
module.db.tab = tab[1]
draw()
end)
b.key = tab[1]
f.tabs[i] = b
end
f.scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
f.scroll:SetPoint("TOPLEFT", 8, -114)
f.scroll:SetPoint("BOTTOMRIGHT", -28, 10)
f.content = CreateFrame("Frame", nil, f.scroll)
f.content:SetSize(WIDTH - 36, 1)
f.scroll:SetScrollChild(f.content)
f:SetScript("OnShow", function() draw() end)
f:Hide()
table.insert(_G.UISpecialFrames, "MyForeverSuiteWhatsTraining")
rows = {}
return f
end
-- The lines of the class tab: { header } or { spell = entry, cost = text }.
local function classLines(level)
local plan = module.Plan(level)
local lines = {}
local pct, where = 0, nil
if module.db.discount then
local _, class = UnitClass("player")
pct, where = module.Discount(class)
end
local function section(title, list, costOf)
if #list == 0 then
return
end
lines[#lines + 1] = { header = title }
for _, entry in ipairs(list) do
lines[#lines + 1] = { spell = entry, cost = costOf and costOf(entry) or moneyAfter(entry.cost, pct) }
end
end
local nowCost = moneyAfter(plan.nowCost, pct)
section(format(L.WHATSTRAINING_NOW, nowCost), plan.now)
section(format(L.WHATSTRAINING_LATER, level + module.db.ahead, moneyAfter(plan.laterCost, pct)), plan.later)
if module.db.pets and #plan.pet > 0 then
local petPct = module.db.discount and module.Discount("PET") or 0
section(format(L.WHATSTRAINING_PET, moneyAfter(plan.petCost, petPct)), plan.pet, function(e)
return (e.now and "" or "|cff999999") .. moneyAfter(e.cost, petPct)
end)
end
if #plan.tomes > 0 then
section(format(L.WHATSTRAINING_TOMES, ns.Money(plan.tomeCost)), plan.tomes, function(e)
return (e.now and "" or "|cff999999") .. ns.Money(e.cost)
end)
end
-- Weapon skills: by skill, or (Group by Zone) under each city's weapon master.
local weaponCost, weaponNow = 0, 0
if module.db.weapons and #plan.weapons > 0 then
local function weaponPrice(e)
local wpct = module.db.discount and module.Discount(masterKeys(e.weapon)) or 0
return wpct, (e.now and "" or "|cff999999") .. moneyAfter(e.cost, wpct)
end
for _, e in ipairs(plan.weapons) do
if e.now then
local wpct = weaponPrice(e)
weaponCost = weaponCost + module.Discounted(e.cost, wpct)
weaponNow = weaponNow + 1
end
end
if module.db.byZone then
local byMaster, order = {}, {}
for _, e in ipairs(plan.weapons) do
for _, npc in ipairs(e.masters) do
if not byMaster[npc] then
byMaster[npc] = {}
order[#order + 1] = npc
end
local list = byMaster[npc]
list[#list + 1] = e
end
end
sort(order, function(a, b)
local ma, mb = module.Master(a), module.Master(b)
return areaName(ma and ma.area) .. (ma and ma.name or "") < areaName(mb and mb.area) .. (mb and mb.name or "")
end)
for _, npc in ipairs(order) do
local master = module.Master(npc)
local title = master and format(L.WHATSTRAINING_WEAPON_CITY, areaName(master.area), master.name) or "?"
section(title, byMaster[npc], function(e)
local _, text = weaponPrice(e)
return text
end)
end
else
section(format(L.WHATSTRAINING_WEAPONS_HEADER, ns.Money(weaponCost)), plan.weapons, function(e)
local _, text = weaponPrice(e)
return text
end)
end
end
if module.db.quests and #plan.quests > 0 then
local list = {}
for _, q in ipairs(plan.quests) do
list[#list + 1] = { id = q.id, level = q.level, questID = q.quest, area = q.area }
end
local questCost = function()
return L.WHATSTRAINING_QUEST_COST
end
if module.db.byZone then
local byArea, order = {}, {}
for _, q in ipairs(list) do
local key = q.area or 0
if not byArea[key] then
byArea[key] = {}
order[#order + 1] = key
end
local into = byArea[key]
into[#into + 1] = q
end
sort(order, function(a, b)
return areaName(a) < areaName(b)
end)
for _, key in ipairs(order) do
section(format(L.WHATSTRAINING_QUESTS_IN, areaName(key)), byArea[key], questCost)
end
else
section(L.WHATSTRAINING_QUESTS_HEADER, list, questCost)
end
end
if module.db.showTalent then
section(L.WHATSTRAINING_TALENT, plan.talent)
end
if module.db.showKnown then
section(L.WHATSTRAINING_KNOWN, plan.known)
end
local summary = #plan.now > 0 and format(L.WHATSTRAINING_SUMMARY, #plan.now, nowCost) or L.WHATSTRAINING_NOTHING
if pct > 0 and where then
summary = summary .. "  " .. format(L.WHATSTRAINING_DISCOUNT_NOTE, pct, where)
end
-- Second line: what the spells you know cost, and what the discount saves on the ones to train.
local saved = pct > 0 and plan.nowCost - module.Discounted(plan.nowCost, pct) or 0
summary = summary .. "\n" .. format(L.WHATSTRAINING_TOTALS, ns.Money(plan.knownCost), ns.Money(saved))
if weaponNow > 0 then
summary = summary .. "  " .. format(L.WHATSTRAINING_WEAPONS_NOW, weaponNow, ns.Money(weaponCost))
end
return lines, summary
end
local function professionLines()
local lines = {}
local count, cost = 0, 0
for _, prof in ipairs(module.RecipePlan()) do
lines[#lines + 1] = { header = format(L.WHATSTRAINING_PROFESSION, prof.name, prof.rank, ns.Money(prof.nowCost)) }
for _, e in ipairs(prof.now) do
lines[#lines + 1] = { spell = e, cost = ns.Money(e.cost) }
end
for _, e in ipairs(prof.later) do
-- Purple: needs a specialization you haven't chosen yet.
lines[#lines + 1] = { spell = e, cost = (e.needsSpec and "|cffcc99ff" or "|cff999999") .. ns.Money(e.cost) }
end
if #prof.locked > 0 then
lines[#lines + 1] = { header = format(L.WHATSTRAINING_SPEC_LOCKED, prof.name) }
for _, e in ipairs(prof.locked) do
lines[#lines + 1] = { spell = e, cost = "|cff666666" .. ns.Money(e.cost) }
end
end
count, cost = count + #prof.now, cost + prof.nowCost
end
if #lines == 0 then
return lines, L.WHATSTRAINING_NO_PROFESSIONS
end
return lines, count > 0 and format(L.WHATSTRAINING_RECIPES_SUMMARY, count, ns.Money(cost)) or L.WHATSTRAINING_NO_RECIPES
end
module.classLines, module.professionLines = classLines, professionLines
-- The lines whose spell, item or weapon name holds the search text, each under its header.
local function lineName(spell)
if spell.item and not spell.recipe then
return itemName(spell.item)
end
local name = spellName(spell.id)
if not name and spell.recipe and spell.item then
name = itemName(spell.item)
end
return name
end
function module.FilterLines(lines, query)
if not ns.IsText(query) or query == "" then
return lines
end
query = query:lower()
local out, header = {}, nil
for _, line in ipairs(lines) do
if line.header then
header = line
else
local name = lineName(line.spell)
local item = line.spell.recipe and line.spell.item and itemName(line.spell.item)
if (name and name:lower():find(query, 1, true)) or (item and item:lower():find(query, 1, true)) then
if header then
out[#out + 1] = header
header = nil
end
out[#out + 1] = line
end
end
end
return out
end
function draw()
if not (window and window:IsShown()) then
return
end
local level = playerLevel()
local tab = module.db.tab == "professions" and "professions" or "class"
for _, b in ipairs(window.tabs) do
if b.key == tab then
b:LockHighlight()
else
b:UnlockHighlight()
end
end
local lines, summary
if tab == "professions" then
lines, summary = professionLines()
else
lines, summary = classLines(level)
end
window.summary:SetText(summary)
window.price:SetText(priceLabel(module.db.priceFaction))
window.price:SetShown(tab == "class" and module.db.discount and true or false)
lines = module.FilterLines(lines, window.search:GetText())
local width = WIDTH - 36
for i, line in ipairs(lines) do
local row = rows[i] or newRow(window.content)
rows[i] = row
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
row:SetWidth(width)
row.spell = line.spell
local spell = line.spell
row.header:SetShown(spell == nil)
row.icon:SetShown(spell ~= nil)
row.name:SetShown(spell ~= nil)
row.cost:SetShown(spell ~= nil)
if spell then
local text
if spell.item and not spell.recipe then
row.icon:SetTexture(itemIcon(spell.item))
local name = itemName(spell.item)
text = (name or ("#" .. spell.item)) .. (spell.family and (" |cff999999(" .. spell.family .. ")|r") or "")
else
local name, rank = spellName(spell.id)
row.icon:SetTexture(spell.recipe and spell.item and itemIcon(spell.item) or spellIcon(spell.id))
text = name and (rank and format("%s |cff999999(%s)|r", name, rank) or name) or ("#" .. spell.id)
end
-- A weapon skill names the cities that teach it (unless already listed by city).
if spell.masters and not module.db.byZone then
local cities, seen = {}, {}
for _, npc in ipairs(spell.masters) do
local master = module.Master(npc)
local city = master and areaName(master.area)
if city and not seen[city] then
seen[city] = true
cities[#cities + 1] = city
end
end
text = text .. " |cff999999(" .. table.concat(cities, ", ") .. ")|r"
end
row.name:SetText(format("|cff999999%d|r  %s", spell.level, text))
row.cost:SetText(line.cost or ns.Money(spell.cost or 0))
row:EnableMouse(true)
else
row.header:SetText(line.header)
row:EnableMouse(false)
end
row:Show()
end
for i = #lines + 1, #rows do
rows[i]:Hide()
end
window.content:SetHeight(max(1, #lines * ROW))
end
local redraw = ns.Frames.Coalesce(function() draw() end, 0.2, module)
function module.Toggle()
if not module.enabled then
return
end
window = window or makeWindow()
if window:IsShown() then
window:Hide()
else
place()
window:Show()
end
end
local function openAtTrainer()
if module.db.withTrainer then
window = window or makeWindow()
place()
window:Show()
end
end
local function closeWithTrainer()
if window and module.db.withTrainer and not module.db.moved then
window:Hide()
end
end

-- A button on the spellbook's side that opens the window.
local spellbookButton
local function makeSpellbookButton()
local book = _G.SpellBookFrame
if spellbookButton or not book then
return
end
local b = CreateFrame("Button", nil, book)
b:SetSize(32, 32)
b:SetPoint("TOPLEFT", book, "TOPRIGHT", -32, -300)
b:SetNormalTexture("Interface\\Icons\\INV_Misc_Book_11")
b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
b:SetScript("OnClick", module.Toggle)
b:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.WHATSTRAINING_TITLE)
local plan = module.Plan()
GameTooltip:AddLine(#plan.now > 0 and format(L.WHATSTRAINING_SUMMARY, #plan.now, ns.Money(plan.nowCost))
or L.WHATSTRAINING_NOTHING, 1, 1, 1, true)
GameTooltip:Show()
end)
b:SetScript("OnLeave", function() GameTooltip:Hide() end)
spellbookButton = b
end
local function updateButton()
if module.enabled and module.db.button then
makeSpellbookButton()
end
if spellbookButton then
spellbookButton:SetShown(module.enabled and module.db.button and true or false)
end
end

-- A data-broker launcher (Titan, ChocolateBar...) and, through LibDBIcon, a minimap button.
-- Both libraries come with other addons; without them there's neither.
local BROKER = "MyForeverSuite_Training"
local function brokerLibs()
local LibStub = _G.LibStub
if type(LibStub) ~= "table" then
return
end
return LibStub("LibDataBroker-1.1", true), LibStub("LibDBIcon-1.0", true)
end
local function brokerTooltip(tooltip)
tooltip:AddLine(L.WHATSTRAINING_TITLE)
local plan = module.Plan()
local _, class = UnitClass("player")
local pct = module.db.discount and module.Discount(class) or 0
tooltip:AddLine(#plan.now > 0 and format(L.WHATSTRAINING_SUMMARY, #plan.now, moneyAfter(plan.nowCost, pct))
or L.WHATSTRAINING_NOTHING, 1, 1, 1, true)
local weapons = 0
for _, e in ipairs(plan.weapons) do
if e.now then
weapons = weapons + 1
end
end
if module.db.weapons and weapons > 0 then
tooltip:AddLine(format(L.WHATSTRAINING_BROKER_WEAPONS, weapons), 1, 1, 1, true)
end
tooltip:AddLine(L.WHATSTRAINING_BROKER_HINT, 0.2, 1, 0.2, true)
end
local brokerObject
local function updateBroker()
local ldb, icons = brokerLibs()
if not ldb then
return
end
local on = module.enabled and module.db.minimap and true or false
if on and not brokerObject then
brokerObject = ldb:GetDataObjectByName(BROKER) or ldb:NewDataObject(BROKER, {
type = "launcher",
label = L.WHATSTRAINING_TITLE,
icon = "Interface\\Icons\\INV_Misc_Book_11",
OnClick = function()
module.Toggle()
end,
OnTooltipShow = brokerTooltip,
})
end
if not (icons and brokerObject) then
return
end
if type(module.db.dbicon) ~= "table" then
module.db.dbicon = {}
end
if on then
if not icons:IsRegistered(BROKER) then
icons:Register(BROKER, brokerObject, module.db.dbicon)
end
icons:Show(BROKER)
elseif icons:IsRegistered(BROKER) then
icons:Hide(BROKER)
end
end
module.updateBroker = updateBroker

local function onLevelUp(_, level)
if ns.IsNumber(level) and module.db.announce then
local plan = module.Plan(level)
local new = 0
for _, entry in ipairs(plan.now) do
if entry.level == level then
new = new + 1
end
end
if new > 0 then
module:Print(format(L.WHATSTRAINING_LEVEL_UP, new, #plan.now, ns.Money(plan.nowCost)))
end
end
redraw()
end

module.actions = {
{ name = L.WHATSTRAINING_OPEN, button = L.WHATSTRAINING_OPEN_BUTTON, description = L.WHATSTRAINING_OPEN_DESC,
fn = function() module.Toggle() end },
{ name = L.WHATSTRAINING_MACRO, button = L.SLASH_MACRO_BUTTON, description = L.WHATSTRAINING_MACRO_DESC,
fn = function() ns.Slash.PickupMacro(L.WHATSTRAINING_MACRO_NAME, "INV_Misc_Book_11", "/training") end },
}
function module:OnEnable()
ns.Slash.Add("MFSTRAINING", "/training", module.Toggle, L.WHATSTRAINING_SLASH_HELP)
self:On("PLAYER_LEVEL_UP", onLevelUp)
self:On("LEARNED_SPELL_IN_SKILL_LINE", redraw)
self:On("SPELLS_CHANGED", redraw)
self:On("TRAINER_SHOW", function()
notePetTrainer()
openAtTrainer()
end)
self:On("CHAT_MSG_SYSTEM", onSystem)
self:On("UNIT_PET", redraw)
self:On("TRADE_SKILL_LIST_UPDATE", function()
noteRecipes()
redraw()
end)
self:On("SKILL_LINES_CHANGED", redraw)
self:On("UPDATE_FACTION", redraw)
self:On("TRAINER_CLOSED", closeWithTrainer)
if ns.HasEvent("SPELL_DATA_LOAD_RESULT") then
self:On("SPELL_DATA_LOAD_RESULT", redraw)
end
updateButton()
updateBroker()
end
function module:OnDisable()
ns.Slash.Remove("MFSTRAINING", "/training")
if window then
window:Hide()
end
updateButton()
updateBroker()
end
function module:OnOptionChanged()
updateButton()
updateBroker()
redraw()
end
