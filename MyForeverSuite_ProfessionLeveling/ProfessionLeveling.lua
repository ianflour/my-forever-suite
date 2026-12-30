local _, ns = ...
local _G, ipairs, pairs, type, format, floor, ceil, max, min = _G, ipairs, pairs, type, string.format, math.floor,
math.ceil, math.max, math.min
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
-- Profession Leveling: the cheapest way from your skill to the next cap, or from 1 to 300, for each
-- crafting profession. For every skill point it takes the recipe with the lowest expected cost per
-- skill-up: its materials at auction (or vendor) prices, less what the crafted item sells for, divided
-- by the chance of a skill-up at that point. A recipe that sells well (bags, for tailors) wins where
-- selling it back makes it the cheaper skill-up. Recipes come with the profession, from a trainer, from
-- a vendor's pattern, or from a pattern listed at auction; any recipe you already know counts too.
local module = ns.NewModule("ProfessionLeveling", L.PROFLEVEL_DESC, {
enabled = false,
sellBack = true,
auctionPatterns = true,
-- skill line -> { [recipe spell] = true }: what this character knows, seen in the professions window.
known = {},
line = nil,
fromOne = false,
window = {},
})
module.title = L.PROFLEVEL_TITLE
-- Saved without a default: kept when settings are loaded.
module.keep = { "line" }
module.category = "character"
module.added = "1.25.0"
module.perCharacter = { known = true, line = true }
module.options = {
{ key = "sellBack", name = L.PROFLEVEL_SELL_BACK, description = L.PROFLEVEL_SELL_BACK_DESC },
{ key = "auctionPatterns", name = L.PROFLEVEL_AUCTION_PATTERNS, description = L.PROFLEVEL_AUCTION_PATTERNS_DESC },
}
module.internal = {}
local internal = module.internal

-- Professions with recipes in the data, in the order the window lists them.
local LINES = { 197, 171, 164, 165, 202, 333, 185, 129 }
internal.LINES = LINES
local LINE_NAME = {
[197] = L.PROFLEVEL_TAILORING, [171] = L.PROFLEVEL_ALCHEMY, [164] = L.PROFLEVEL_BLACKSMITHING,
[165] = L.PROFLEVEL_LEATHERWORKING, [202] = L.PROFLEVEL_ENGINEERING, [333] = L.PROFLEVEL_ENCHANTING,
[185] = L.PROFLEVEL_COOKING, [129] = L.PROFLEVEL_FIRST_AID,
}
internal.LINE_NAME = LINE_NAME
local CAP = 300
-- Recipe fields (see Data.lua).
local SPELL, ITEM, YIELD, LEARN, YELLOW, GREEN, GRAY, SOURCE, EXTRA, REAGENTS = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
internal.F = { SPELL = SPELL, ITEM = ITEM, YIELD = YIELD, LEARN = LEARN, YELLOW = YELLOW, GREEN = GREEN, GRAY = GRAY,
SOURCE = SOURCE, EXTRA = EXTRA, REAGENTS = REAGENTS }

-- Prices: buy at the cheaper of auction and vendor; sell at auction after the cut, or to a vendor.
local priceCache
local function auctionPrice(item)
if not priceCache then
return ns.Prices.Auction(item)
end
local p = priceCache[item]
if p == nil then
p = ns.Prices.Auction(item)
priceCache[item] = ns.IsNumber(p) and p or false
end
return p or nil
end
local function buyPrice(item)
local auction = auctionPrice(item)
local vendor = internal.vendor[item]
if not ns.IsNumber(auction) then
auction = nil
end
if auction and vendor then
return min(auction, vendor)
end
return auction or vendor
end
internal.buyPrice = buyPrice
local function sellValue(item, sellBack)
if not sellBack then
return 0
end
local vendor = ns.Prices.Vendor(item)
vendor = ns.IsNumber(vendor) and vendor or 0
local auction = auctionPrice(item)
if ns.IsNumber(auction) then
return max(ns.Prices.AfterCut(auction), vendor)
end
return vendor
end
-- One craft: materials, what it sells for, and the difference; nil while a material has no price.
function internal.CraftCost(r, sellBack)
local mats = 0
for i = REAGENTS, #r, 2 do
local p = buyPrice(r[i])
if not p then
return nil
end
mats = mats + p * r[i + 1]
end
local sells = sellValue(r[ITEM], sellBack) * r[YIELD]
return mats, sells, mats - sells
end
-- The chance of a skill-up: certain while orange, then falling from yellow to nothing at gray.
function internal.Chance(r, skill)
if skill >= r[GRAY] then
return 0
end
if skill < r[YELLOW] then
return 1
end
return (r[GRAY] - skill) / (r[GRAY] - r[YELLOW])
end
-- What learning a recipe costs, and whether you can learn it at all.
function internal.LearnCost(r, known, auctionPatterns)
if known and known[r[SPELL]] then
return 0
end
local source = r[SOURCE]
if source == 0 then
return 0
elseif source == 1 then
return r[EXTRA]
elseif source == 2 then
return internal.vendor[r[EXTRA]] or 0
elseif source == 3 and auctionPatterns then
local p = auctionPrice(r[EXTRA])
return ns.IsNumber(p) and p or nil
end
return nil
end
-- The plan: { steps = { { r, from, to, crafts, mats, sells, learn } }, mats, sells, learn, unpriced }.
-- A learn cost counts once, spread over the first few skill-ups when choosing, so a pattern has to pay
-- for itself.
local SPREAD = 5
function internal.Plan(line, from, to, known, sellBack, auctionPatterns)
local list = internal.recipes[line] or {}
local plan = { steps = {}, mats = 0, sells = 0, learn = 0, unpriced = 0 }
-- Costs don't change with skill: work them out once per recipe (each price is an Auctionator lookup).
local costs, learns, learnsAny = {}, {}, {}
for i, r in ipairs(list) do
local mats, sells, net = internal.CraftCost(r, sellBack)
costs[i] = net and { mats, sells, net } or false
learns[i] = internal.LearnCost(r, known, auctionPatterns) or false
learnsAny[i] = learns[i] or internal.LearnCost(r, known, true) or false
end
local learned = {}
local step
for skill = from, to - 1 do
local best, bestCost, bestMats, bestSells, bestChance, bestLearn
for i, r in ipairs(list) do
if skill >= r[LEARN] and costs[i] then
local chance = internal.Chance(r, skill)
local learn = chance > 0 and (learned[r[SPELL]] and 0 or learns[i])
if learn then
local mats, sells, net = costs[i][1], costs[i][2], costs[i][3]
do
local cost = net / chance + learn / SPREAD
if not best or cost < bestCost then
best, bestCost, bestMats, bestSells, bestChance, bestLearn = r, cost, mats, sells, chance, learn
end
end
end
end
end
if not best then
-- Nothing priced: the surest recipe you can use, without a cost.
for i, r in ipairs(list) do
local chance = skill >= r[LEARN] and internal.Chance(r, skill) or 0
if chance > 0 and learnsAny[i] and (not best or chance > bestChance) then
best, bestChance, bestMats, bestSells, bestLearn = r, chance, nil, nil, 0
end
end
end
if not best then
break
end
local crafts = 1 / bestChance
if not (step and step.r == best) then
step = { r = best, from = skill, to = skill, crafts = 0, mats = 0, sells = 0, learn = bestLearn or 0,
priced = bestMats ~= nil }
plan.steps[#plan.steps + 1] = step
learned[best[SPELL]] = true
plan.learn = plan.learn + step.learn
end
step.to = skill + 1
step.crafts = step.crafts + crafts
if bestMats then
step.mats = step.mats + bestMats * crafts
step.sells = step.sells + bestSells * crafts
plan.mats = plan.mats + bestMats * crafts
plan.sells = plan.sells + bestSells * crafts
else
plan.unpriced = plan.unpriced + 1
end
end
for _, s in ipairs(plan.steps) do
s.crafts = ceil(s.crafts - 0.001)
end
plan.reached = step and step.to or from
return plan
end

-- Your professions: { [line] = { rank, max } }.
function internal.Skills()
local out = {}
local list = _G.GetProfessions and { _G.GetProfessions() } or {}
for _, index in pairs(list) do
if ns.IsNumber(index) and _G.GetProfessionInfo then
local _, _, rank, maxRank, _, _, line = _G.GetProfessionInfo(index)
if ns.IsNumber(line) and ns.IsNumber(rank) then
out[line] = { rank = rank, max = ns.IsNumber(maxRank) and maxRank or CAP }
end
end
end
return out
end
-- Which profession each recipe spell belongs to: made once, the first time recipes are read.
local lineOf
local function spellLines()
if not lineOf then
lineOf = {}
for _, line in ipairs(LINES) do
for _, r in ipairs(internal.recipes[line] or {}) do
lineOf[r[SPELL]] = line
end
end
end
return lineOf
end
-- The recipes this character knows, seen when a professions window opens. The game sends a list update
-- for every craft too: the recipes are read again only when their number changed (one learned).
local lastCount
function internal.LearnKnown(force)
local T = _G.C_TradeSkillUI
if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo) then
return false
end
local ok, ids = pcall(T.GetAllRecipeIDs)
if not (ok and type(ids) == "table") then
return false
end
if not force and #ids == lastCount then
return false
end
lastCount = #ids
local lines, known, added = spellLines(), module.db.known, false
for _, id in ipairs(ids) do
local line = lines[id]
-- only recipes the data has and not yet noted: those are the only ones that change the plan
if line and not (known[line] and known[line][id]) then
local info = T.GetRecipeInfo(id)
if type(info) == "table" and info.learned then
known[line] = known[line] or {}
known[line][id] = true
added = true
end
end
end
return added
end

-- Names, filled in as the game loads them.
local function itemName(id)
local name = _G.C_Item.GetItemNameByID(id)
if ns.IsText(name) then
return name
end
if _G.C_Item.RequestLoadItemDataByID then
_G.C_Item.RequestLoadItemDataByID(id)
end
return "item:" .. id
end
local coins = function(c)
return ns.Money(floor((c or 0) + 0.5))
end

-- The window.
local window, rows, redraw
local ROW = 20
local COLOR = { [0] = "|cffff8040", [1] = "|cffffff00", [2] = "|cff40c040" }
local function stepColor(s)
local r = s.r
if s.from < r[YELLOW] then
return COLOR[0]
end
return s.from < r[GREEN] and COLOR[1] or COLOR[2]
end
local function showStep(owner, s)
GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
GameTooltip:AddLine(itemName(s.r[ITEM]))
GameTooltip:AddDoubleLine(L.PROFLEVEL_LEVELS, format("%d / %d / %d / %d", s.r[LEARN], s.r[YELLOW], s.r[GREEN], s.r[GRAY]),
1, 0.82, 0, 1, 1, 1)
for i = REAGENTS, #s.r, 2 do
local item, count = s.r[i], s.r[i + 1]
local p = buyPrice(item)
GameTooltip:AddDoubleLine(format("%d x %s", count * s.crafts, itemName(item)),
p and coins(p * count * s.crafts) or L.PROFLEVEL_NO_PRICE, 1, 1, 1, 1, 1, 1)
end
local source = s.r[SOURCE]
local known = module.db.known[module.db.line] or {}
local how = known[s.r[SPELL]] and L.PROFLEVEL_KNOWN or source == 0 and L.PROFLEVEL_FROM_START
or source == 1 and format(L.PROFLEVEL_FROM_TRAINER, coins(s.r[EXTRA]))
or format(source == 2 and L.PROFLEVEL_FROM_VENDOR or L.PROFLEVEL_FROM_PATTERN, itemName(s.r[EXTRA]))
GameTooltip:AddLine(how, 0.6, 0.6, 0.6, true)
if s.sells > 0 then
GameTooltip:AddLine(format(L.PROFLEVEL_SELLS_TIP, coins(s.sells)), 0.25, 1, 0.25, true)
end
GameTooltip:Show()
end
local function row(i)
local r = rows[i]
if r then
return r
end
r = CreateFrame("Button", nil, window.child)
r:SetHeight(ROW)
r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
r:SetPoint("RIGHT", window.child, "RIGHT")
local function text(x, width, justify, font)
local fs = r:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
fs:SetPoint("LEFT", x, 0)
fs:SetWidth(width)
fs:SetJustifyH(justify)
fs:SetWordWrap(false)
return fs
end
r.range = text(4, 64, "LEFT")
r.what = text(72, 210, "LEFT")
r.mats = text(286, 70, "RIGHT")
r.sells = text(360, 70, "RIGHT")
r.net = text(434, 70, "RIGHT")
r:SetScript("OnEnter", function(self)
if self.step then
showStep(self, self.step)
end
end)
r:SetScript("OnLeave", function() GameTooltip:Hide() end)
rows[i] = r
return r
end
local planKey, planCache
local function currentPlan(line)
local skills = internal.Skills()
local mine = skills[line]
local from = (module.db.fromOne or not mine) and 1 or mine.rank
local to = (module.db.fromOne or not mine) and CAP or max(mine.max, mine.rank + 1)
to = min(to, CAP)
local known = module.db.known[line]
local key = table.concat({ line, from, to, tostring(module.db.sellBack), tostring(module.db.auctionPatterns) }, ":")
-- hold this profession's parsed recipes (the data keeps them only while something uses them)
internal.held = internal.recipes[line]
if planCache and planKey == key then
return planCache[1], planCache[2], from, to
end
priceCache = {}
local plan = internal.Plan(line, from, to, known, module.db.sellBack, module.db.auctionPatterns)
local without = module.db.sellBack and internal.Plan(line, from, to, known, false, module.db.auctionPatterns)
priceCache = nil
planKey, planCache = key, { plan, without }
return plan, without, from, to
end
-- Prices, known recipes or settings changed: plan again on the next draw.
function internal.Stale()
planCache = nil
end
internal.currentPlan = currentPlan
local function defaultLine()
local skills = internal.Skills()
for _, line in ipairs(LINES) do
if skills[line] then
return line
end
end
return LINES[1]
end
redraw = function()
if not (window and window:IsShown()) then
return
end
local line = module.db.line or defaultLine()
module.db.line = line
for l, b in pairs(window.lineButtons) do
b:SetEnabled(l ~= line)
end
window.fromButton:SetText(module.db.fromOne and L.PROFLEVEL_FROM_ONE or L.PROFLEVEL_FROM_SKILL)
local plan, without, from, to = currentPlan(line)
for i, s in ipairs(plan.steps) do
local r = row(i)
r.step = s
r.range:SetText(format("%d-%d", s.from, s.to))
r.what:SetText(format("%s%d x|r %s", stepColor(s), s.crafts, itemName(s.r[ITEM])))
if s.priced then
r.mats:SetText(coins(s.mats))
r.sells:SetText(s.sells > 0 and ("|cff40ff40" .. coins(s.sells) .. "|r") or "|cff808080-|r")
r.net:SetText(coins(s.mats - s.sells))
else
r.mats:SetText("|cff808080" .. L.PROFLEVEL_NO_PRICE .. "|r")
r.sells:SetText("")
r.net:SetText("")
end
r:Show()
end
for i = #plan.steps + 1, #rows do
rows[i]:Hide()
rows[i].step = nil
end
window.child:SetHeight(max(1, #plan.steps * ROW))
local lines = { format(L.PROFLEVEL_SUMMARY, LINE_NAME[line], from, plan.reached, coins(plan.mats + plan.learn),
coins(plan.sells), coins(plan.mats + plan.learn - plan.sells)) }
if without then
local saved = (without.mats + without.learn) - (plan.mats + plan.learn - plan.sells)
lines[#lines + 1] = saved > 0 and format(L.PROFLEVEL_SELL_SAVES, coins(saved))
or L.PROFLEVEL_SELL_NO_GAIN
end
if plan.unpriced > 0 then
lines[#lines + 1] = "|cffff8040" .. format(L.PROFLEVEL_UNPRICED, plan.unpriced) .. "|r"
end
if plan.reached < to then
lines[#lines + 1] = "|cffff8040" .. format(L.PROFLEVEL_STUCK, plan.reached) .. "|r"
end
window.summary:SetText(table.concat(lines, "\n"))
end
internal.redraw = function() redraw() end
-- Many events come in bursts (item names loading, the recipe list updating while crafting): draw once
-- after a burst instead of for each event.
local pending, stalePending, learnPending
local function soon(stale, learn)
stalePending = stalePending or stale
-- "open" (the professions window opened) reads all recipes; true only after a count change
learnPending = (learn == "open" or learnPending == "open") and "open" or learnPending or learn
if not (stale or learn or (window and window:IsShown())) then
return
end
if pending then
return
end
pending = true
_G.C_Timer.After(0.3, function()
pending = false
if not module.enabled then
return
end
if learnPending and internal.LearnKnown(learnPending == "open") then
stalePending = true
end
if stalePending then
internal.Stale()
end
stalePending, learnPending = false, false
redraw()
end)
end
internal.soon = soon
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteProfessionLeveling", L.PROFLEVEL_TITLE, {
width = 560, height = 520, resize = { 520, 300, 900, 1100 },
layout = function() return module.db.window end,
})
rows = {}
window.lineButtons = {}
local previous
for _, line in ipairs(LINES) do
local b = ns.Frames.Button(window, LINE_NAME[line], 64, function()
module.db.line = line
internal.Stale()
redraw()
end)
if previous then
b:SetPoint("LEFT", previous, "RIGHT", 2, 0)
else
b:SetPoint("TOPLEFT", 14, -58)
end
window.lineButtons[line] = b
previous = b
end
window.fromButton = ns.Frames.Button(window, L.PROFLEVEL_FROM_SKILL, 140, function()
module.db.fromOne = not module.db.fromOne
internal.Stale()
redraw()
end)
window.fromButton:SetPoint("TOPLEFT", 14, -84)
window.summary = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
window.summary:SetPoint("TOPLEFT", window.fromButton, "BOTTOMLEFT", 2, -6)
window.summary:SetPoint("RIGHT", -34, 0)
window.summary:SetJustifyH("LEFT")
window.summary:SetSpacing(2)
local head = CreateFrame("Frame", nil, window)
head:SetPoint("TOPLEFT", window.summary, "BOTTOMLEFT", -2, -8)
head:SetPoint("RIGHT", -34, 0)
head:SetHeight(ROW)
local function column(text, x, width, justify)
local fs = head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
fs:SetPoint("LEFT", x, 0)
fs:SetWidth(width)
fs:SetJustifyH(justify)
fs:SetText(text)
end
column(L.PROFLEVEL_COL_SKILL, 4, 64, "LEFT")
column(L.PROFLEVEL_COL_CRAFT, 72, 210, "LEFT")
column(L.PROFLEVEL_COL_MATS, 286, 70, "RIGHT")
column(L.PROFLEVEL_COL_SELLS, 360, 70, "RIGHT")
column(L.PROFLEVEL_COL_NET, 434, 70, "RIGHT")
local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -2)
scroll:SetPoint("BOTTOMRIGHT", -30, 12)
window.child = CreateFrame("Frame", nil, scroll)
window.child:SetSize(500, 10)
scroll:SetScrollChild(window.child)
scroll:SetScript("OnSizeChanged", function(_, width)
if ns.IsNumber(width) then
window.child:SetWidth(width)
end
end)
window:SetScript("OnShow", function()
internal.Stale()
redraw()
end)
window:Hide()
end
function module.Toggle()
if not window then
makeWindow()
end
window:SetShown(not window:IsShown())
end
module.actions = {
{ name = L.PROFLEVEL_OPEN, button = L.PROFLEVEL_OPEN_BUTTON, description = L.PROFLEVEL_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.PROFLEVEL_MACRO_WHAT, "ProfLeveling - MFS", "INV_Misc_Note_01", "/skillup"),
}
function module:OnEnable()
-- Known recipes only matter for the plan: read them in batches, and only once per burst.
self:On("TRADE_SKILL_LIST_UPDATE", function() soon(false, true) end)
self:On("TRADE_SKILL_SHOW", function() soon(false, "open") end)
self:On("SKILL_LINES_CHANGED", function() soon(true) end)
self:On("GET_ITEM_INFO_RECEIVED", function()
if window and window:IsShown() then
soon(false)
end
end)
if not internal.listening then
internal.listening = true
ns.Prices.OnChanged(function()
if module.enabled and window and window:IsShown() then
soon(true)
end
end)
end
ns.Slash.Add("MFSSKILLUP", "/skillup", function() module.Toggle() end, L.PROFLEVEL_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSSKILLUP", "/skillup")
if window then
window:Hide()
end
end
