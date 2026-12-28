local _, ns = ...
local format, concat, ipairs, pairs, sort, pcall, min, max, tostring = string.format, table.concat, ipairs, pairs,
table.sort, pcall, math.min, math.max, tostring
local CreateFrame, GameTooltip, UnitLevel = CreateFrame, GameTooltip, UnitLevel
local L = ns.L
local Frames = ns.Frames
-- Enchants: every enchant you can put on gear (Enchanting recipes and items that apply one: armor kits, scopes,
-- spikes, arcanums, stones, oils), by slot, with filters for profession skill, character level and item level,
-- and what the materials cost at the auction house or a vendor. Data: Data.lua (gen_enchants.py).
local module = ns.NewModule("Enchants", L.ENCHANTS_DESC, {
enabled = false,
layout = {},
})
module.title = L.ENCHANTS_TITLE
module.category = "items"
module.added = "1.45.0"
module.internal = {}
local internal = module.internal

local haveText, altsLine
local GREY, RED, GREEN, WHITE = "|cff999999", "|cffff4040", "|cff20ff20", "|cffffffff"
local ROW_HEIGHT = 20
local READY_MINE = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t "
local READY_ALTS = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12|t "

-- Slot codes used by Data.lua.
local SLOTS = {
{ 1, "INVTYPE_HEAD", "Head" }, { 2, "INVTYPE_NECK", "Neck" }, { 3, "INVTYPE_SHOULDER", "Shoulder" },
{ 4, "INVTYPE_CLOAK", "Back" }, { 5, "INVTYPE_CHEST", "Chest" }, { 6, "INVTYPE_WRIST", "Wrist" },
{ 7, "INVTYPE_HAND", "Hands" }, { 8, "INVTYPE_WAIST", "Waist" }, { 9, "INVTYPE_LEGS", "Legs" },
{ 10, "INVTYPE_FEET", "Feet" }, { 11, "INVTYPE_FINGER", "Finger" }, { 12, "INVTYPE_WEAPON", "One-Hand" },
{ 13, "INVTYPE_2HWEAPON", "Two-Hand" }, { 14, "INVTYPE_SHIELD", "Shield" }, { 15, "INVTYPE_RANGED", "Ranged" },
{ 16, "INVTYPE_HOLDABLE", "Held In Off-hand" },
}
local slotName = {}
for _, s in ipairs(SLOTS) do
local text = _G[s[2]]
slotName[s[1]] = ns.IsText(text) and text or s[3]
end
internal.SlotName = slotName
local WEAPON, TWOHAND = 12, 13

local PROFESSION_NAMES = { [333] = "Enchanting", [165] = "Leatherworking", [164] = "Blacksmithing",
[202] = "Engineering", [171] = "Alchemy", [197] = "Tailoring" }
function internal.ProfessionName(line)
local name = ns.Professions and ns.Professions.LineName and ns.Professions.LineName(line)
return ns.IsText(name) and name or PROFESSION_NAMES[line] or tostring(line)
end

-- Rows of Data.lua as tables, made once when the window first needs them.
local list
function internal.All()
if list then
return list
end
list = {}
for i, r in ipairs(internal.enchants or {}) do
local e = {
index = i, spell = r[1], item = r[2] ~= 0 and r[2] or nil, name = r[3], effect = r[4], slots = r[5],
line = r[6], skill = r[7], level = r[8], ilvl = r[9], temporary = r[10], reagents = r[11],
}
local slots = {}
for _, code in ipairs(e.slots) do
slots[code] = true
end
e.slotSet = slots
e.search = (e.name .. "\n" .. e.effect):lower()
list[#list + 1] = e
end
return list
end

-- What one item costs: the cheaper of a vendor and the auction house, and where.
function internal.ItemCost(id)
local info = internal.items and internal.items[id]
local vendor = info and info[3] > 0 and info[3] or nil
local ok, auction = pcall(ns.Prices.Auction, id)
auction = ok and type(auction) == "number" and auction > 0 and auction or nil
if vendor and (not auction or vendor <= auction) then
return vendor, "vendor", auction, vendor
end
return auction, auction and "auction" or nil, auction, vendor
end

-- The cost of one enchant: its materials (or, for an item, the item itself when that's cheaper); nil when
-- some price is unknown, with a flag.
function internal.Cost(e)
local total, unknown = 0, false
local r = e.reagents
for i = 1, #r, 2 do
local each = internal.ItemCost(r[i])
if each then
total = total + each * r[i + 1]
else
unknown = true
end
end
if e.item then
local buy = internal.ItemCost(e.item)
if buy and (#r == 0 or unknown or buy < total) then
return buy, false, true
end
if #r == 0 then
return nil, true
end
end
if #r == 0 then
return 0, false
end
return total, unknown
end

local function myLevel()
local level = UnitLevel("player")
return ns.IsNumber(level) and level > 0 and level or nil
end
local function myRank(line)
if not (ns.Professions and ns.Professions.Rank) then
return nil
end
local ok, rank = pcall(ns.Professions.Rank, line)
return ok and ns.IsNumber(rank) and rank or nil
end

-- How many of an item you have (bags and bank) and your other characters have: from Syndicator (Baganator)
-- when it's installed, else Alt Items when it's on. { mine, alts, list = { { name, count }, ... } }; cached per window refresh.
local haveCache = {}
function internal.ForgetHave()
haveCache = {}
end
local function altsFromAltItems(id)
local alt = ns.modules and ns.modules.AltItems
if not (alt and alt.enabled and alt.internal and alt.internal.Holders) then
return nil
end
local ok, holders = pcall(alt.internal.Holders, id, true)
if not ok or type(holders) ~= "table" then
return nil
end
local list = {}
for _, h in ipairs(holders) do
list[#list + 1] = { (h.key or "?"):match("^([^%-]+%-?[^%-]*)") or h.key, h.total or 0 }
end
return list
end
local function altsFromSyndicator(id)
local api = _G.Syndicator and _G.Syndicator.API
if not (api and api.GetInventoryInfoByItemID) then
return nil
end
local ok, info = pcall(api.GetInventoryInfoByItemID, id, true, false)
if not ok or type(info) ~= "table" or type(info.characters) ~= "table" then
return nil
end
local me = _G.UnitName("player")
local list = {}
for _, c in ipairs(info.characters) do
local total = (c.bags or 0) + (c.bank or 0) + (c.mail or 0)
if total > 0 and c.character ~= me then
list[#list + 1] = { c.character, total }
end
end
return list
end
function internal.Have(id)
local cached = haveCache[id]
if cached then
return cached
end
local count = 0
local getCount = _G.C_Item and _G.C_Item.GetItemCount
if getCount then
local ok, n = pcall(getCount, id, true, false, true, true)
count = ok and ns.IsNumber(n) and n or 0
end
local list = altsFromSyndicator(id) or altsFromAltItems(id) or {}
sort(list, function(a, b) return a[2] > b[2] end)
local alts = 0
for _, entry in ipairs(list) do
alts = alts + entry[2]
end
cached = { mine = count, alts = alts, list = list }
haveCache[id] = cached
return cached
end
-- Whether you have everything for an enchant: "mine" on this character, "alts" with your other characters
-- added, or nil. Having the finished item (an armor kit, a scope) counts too.
function internal.Ready(e)
if e.item then
local h = internal.Have(e.item)
if h.mine > 0 then
return "mine"
end
end
local r = e.reagents
if #r == 0 then
if e.item and internal.Have(e.item).alts > 0 then
return "alts"
end
return nil
end
local onMe = true
for i = 1, #r, 2 do
local h = internal.Have(r[i])
if h.mine < r[i + 1] then
onMe = false
if h.mine + h.alts < r[i + 1] then
return nil
end
end
end
return onMe and "mine" or "alts"
end

-- Filters; levels and item levels are upper limits ("up to"), 0 = any.
local state = { slot = 0, source = "all", kind = "permanent", level = 0, ilvl = 0, skill = "any", sort = "slot",
text = "", have = "any" }
internal.state = state

function internal.Passes(e, mine)
if state.slot ~= 0 and not e.slotSet[state.slot] then
-- A one-hand weapon enchant also fits two-handers.
if not (state.slot == TWOHAND and e.slotSet[WEAPON]) then
return false
end
end
if state.kind == "permanent" and e.temporary or state.kind == "temporary" and not e.temporary then
return false
end
if state.source == "other" then
if e.line ~= 0 then
return false
end
elseif state.source ~= "all" and e.line ~= state.source then
return false
end
local level = state.level == -1 and (mine or 0) or state.level
if level > 0 and e.level > level then
return false
end
if state.ilvl > 0 and e.ilvl > state.ilvl then
return false
end
if state.have ~= "any" then
local ready = internal.Ready(e)
if not ready or state.have == "mine" and ready ~= "mine" then
return false
end
end
if state.skill == "mine" and e.line ~= 0 then
local rank = myRank(e.line)
if not rank or rank < e.skill then
return false
end
elseif type(state.skill) == "number" and e.skill > state.skill then
return false
end
if state.text ~= "" then
local text = state.text:lower()
if not e.search:find(text, 1, true) then
local found = false
local r = e.reagents
for i = 1, #r, 2 do
local info = internal.items and internal.items[r[i]]
if info and info[1]:lower():find(text, 1, true) then
found = true
break
end
end
if not found then
return false
end
end
end
return true
end

function internal.Collect()
local mine = myLevel()
local out = {}
for _, e in ipairs(internal.All()) do
if internal.Passes(e, mine) then
out[#out + 1] = e
end
end
local by = state.sort
local costs = {}
if by == "cost" then
for _, e in ipairs(out) do
costs[e] = internal.Cost(e) or math.huge
end
end
sort(out, function(a, b)
if by == "cost" and costs[a] ~= costs[b] then
return costs[a] < costs[b]
end
if by == "skill" and a.skill ~= b.skill then
return a.skill < b.skill
end
if by == "slot" and a.slots[1] ~= b.slots[1] then
return (a.slots[1] or 99) < (b.slots[1] or 99)
end
if a.name ~= b.name then
return a.name < b.name
end
return a.index < b.index
end)
return out
end

local function slotsText(e)
local names = {}
for _, code in ipairs(e.slots) do
names[#names + 1] = slotName[code]
end
return concat(names, ", ")
end
internal.SlotsText = slotsText

local function sourceText(e)
if e.line ~= 0 then
local text = format("%s %d", internal.ProfessionName(e.line), e.skill)
local rank = myRank(e.line)
if rank and rank >= e.skill then
return GREEN .. text .. "|r"
end
return text
end
return GREY .. L.ENCHANTS_NOT_CRAFTED .. "|r"
end

local function costText(e)
local cost, unknown, bought = internal.Cost(e)
if not cost then
return GREY .. "?" .. "|r"
end
local text = ns.MoneyShort(cost)
if bought then
text = text .. " " .. GREY .. L.ENCHANTS_BUY_SHORT .. "|r"
elseif unknown then
text = text .. GREY .. "+?" .. "|r"
end
return text
end

local function itemName(id)
local info = internal.items and internal.items[id]
return info and info[1] or ("item " .. id)
end

local function priceLine(id, count)
local each, where, auction, vendor = internal.ItemCost(id)
local parts = {}
if vendor then
parts[#parts + 1] = format(L.ENCHANTS_VENDOR, ns.MoneyShort(vendor))
end
if auction then
parts[#parts + 1] = format(L.ENCHANTS_AUCTION, ns.MoneyShort(auction))
end
if #parts == 0 then
parts[1] = GREY .. L.ENCHANTS_NO_PRICE .. "|r"
end
local left = count and format("%dx %s", count, itemName(id)) or itemName(id)
local right = concat(parts, "  ")
if each and count and count > 1 then
right = right .. "  = " .. ns.MoneyShort(each * count)
end
return left, right, where
end
internal.PriceLine = priceLine

-- "(have 3)" after a material: green when you carry enough, yellow when your characters together do.
haveText = function(id, need)
local h = internal.Have(id)
local color = h.mine >= need and GREEN or h.mine + h.alts >= need and "|cffffd100" or GREY
if h.alts > 0 then
return " " .. color .. format(L.ENCHANTS_HAVE_ALTS, h.mine, h.alts) .. "|r"
end
return " " .. color .. format(L.ENCHANTS_HAVE, h.mine) .. "|r"
end
altsLine = function(id)
local list = internal.Have(id).list
if #list == 0 then
return
end
local parts = {}
for i = 1, math.min(3, #list) do
parts[#parts + 1] = format("%s %d", list[i][1], list[i][2])
end
if #list > 3 then
parts[#parts + 1] = "..."
end
GameTooltip:AddLine("    " .. concat(parts, ", "), 0.6, 0.6, 0.6)
end
internal.HaveText = haveText

-- Shift-click: the materials you're missing go onto an Auctionator shopping list, added up over clicks.
local SHOPPING_LIST = "Enchants - MFS"
local shopping = { order = {}, count = {} }
internal.shopping = shopping
local function auctionatorAPI()
local api = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
return api and api.CreateShoppingList and api.ConvertToSearchString and api or nil
end
internal.AuctionatorAPI = auctionatorAPI
function internal.AddToShopping(e)
local api = auctionatorAPI()
if not api then
ns.Print(L.ENCHANTS_NO_AUCTIONATOR)
return false
end
local wanted = {}
local r = e.reagents
for i = 1, #r, 2 do
wanted[#wanted + 1] = { r[i], r[i + 1] }
end
if #wanted == 0 and e.item then
wanted[1] = { e.item, 1 }
end
local added = 0
for _, w in ipairs(wanted) do
local missing = w[2] - internal.Have(w[1]).mine
if missing > 0 then
local id = w[1]
if not shopping.count[id] then
shopping.order[#shopping.order + 1] = id
end
shopping.count[id] = (shopping.count[id] or 0) + missing
added = added + 1
end
end
if added == 0 then
ns.Print(format(L.ENCHANTS_SHOPPING_NOTHING, e.name))
return false
end
local terms = {}
for _, id in ipairs(shopping.order) do
local ok, term = pcall(api.ConvertToSearchString, "MyForeverSuite",
{ searchString = itemName(id), isExact = true, quantity = shopping.count[id] })
if ok and type(term) == "string" then
terms[#terms + 1] = term
end
end
local ok = pcall(api.CreateShoppingList, "MyForeverSuite", SHOPPING_LIST, terms)
if ok then
ns.Print(format(L.ENCHANTS_SHOPPING_ADDED, e.name, SHOPPING_LIST))
end
return ok
end

local function tooltip(owner, e)
GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
GameTooltip:AddLine(e.name)
GameTooltip:AddLine(e.effect, 1, 1, 1, true)
GameTooltip:AddLine(slotsText(e) .. (e.temporary and ("  ·  " .. L.ENCHANTS_TEMPORARY) or ""), 0.8, 0.8, 0.8, true)
if e.line ~= 0 then
local rank = myRank(e.line)
local ok = rank and rank >= e.skill
GameTooltip:AddLine(format(L.ENCHANTS_NEEDS_SKILL, internal.ProfessionName(e.line), e.skill)
.. (rank and format(" (%d)", rank) or ""), ok and 0.2 or 1, ok and 1 or 0.4, ok and 0.2 or 0.4)
end
if e.level > 0 then
local mine = myLevel()
local high = mine and e.level > mine
GameTooltip:AddLine(format(L.ENCHANTS_NEEDS_LEVEL, e.level), 1, high and 0.4 or 1, high and 0.4 or 1)
end
if e.ilvl > 0 then
GameTooltip:AddLine(format(L.ENCHANTS_NEEDS_ILVL, e.ilvl), 1, 1, 1)
end
local r = e.reagents
if #r > 0 then
GameTooltip:AddLine(" ")
GameTooltip:AddLine(L.ENCHANTS_MATERIALS)
for i = 1, #r, 2 do
local left, right, where = priceLine(r[i], r[i + 1])
GameTooltip:AddDoubleLine(left .. haveText(r[i], r[i + 1]), right, 1, 1, 1, where == "vendor" and 0.2 or 1, 1,
where == "vendor" and 0.2 or 1)
altsLine(r[i])
end
end
if e.item then
GameTooltip:AddLine(" ")
local left, right = priceLine(e.item)
GameTooltip:AddDoubleLine(format(L.ENCHANTS_BUY_ITEM, left) .. haveText(e.item, 1), right, 1, 0.82, 0, 1, 1, 1)
altsLine(e.item)
end
local cost, unknown, bought = internal.Cost(e)
if cost then
GameTooltip:AddLine(" ")
GameTooltip:AddDoubleLine(bought and L.ENCHANTS_TOTAL_BUY or L.ENCHANTS_TOTAL, ns.MoneyShort(cost)
.. (unknown and " +?" or ""), 1, 0.82, 0, 1, 1, 1)
end
GameTooltip:Show()
end

local function initRow(row, e)
if not row.made then
row.made = true
local function column(width, anchor)
local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
if anchor then
fs:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
else
fs:SetPoint("LEFT", 6, 0)
end
if width then
fs:SetWidth(width)
end
fs:SetJustifyH("LEFT")
fs:SetWordWrap(false)
return fs
end
row.name = column(220)
row.effect = column(220, row.name)
row.slot = column(110, row.effect)
row.source = column(120, row.slot)
row.cost = column(nil, row.source)
row.cost:SetPoint("RIGHT", -6, 0)
row.cost:SetJustifyH("RIGHT")
local highlight = row:CreateTexture(nil, "HIGHLIGHT")
highlight:SetAllPoints()
highlight:SetColorTexture(1, 1, 1, 0.08)
row:SetScript("OnEnter", function(self)
tooltip(self, self.data)
end)
row:SetScript("OnLeave", GameTooltip_Hide)
row:SetScript("OnClick", function(self)
if _G.IsShiftKeyDown() then
internal.AddToShopping(self.data)
end
end)
end
row.data = e
local mine = myLevel()
local high = mine and e.level > mine
row.name:SetText((e.item and "|cffffd100" or WHITE) .. e.name .. "|r"
.. (e.level > 0 and ((high and RED or GREY) .. format(" (%d)", e.level) .. "|r") or ""))
row.effect:SetText(e.effect)
row.slot:SetText(GREY .. slotsText(e) .. "|r")
row.source:SetText(sourceText(e))
local ready = internal.Ready(e)
row.cost:SetText((ready == "mine" and READY_MINE or ready == "alts" and READY_ALTS or "") .. costText(e))
end

-- Dropdowns.
local window, refresh
local function radio(root, text, key, value)
root:CreateRadio(text, function()
return state[key] == value
end, function()
state[key] = value
refresh()
end)
end
local function setupSlot(_, root)
radio(root, L.ENCHANTS_ALL_SLOTS, "slot", 0)
for _, s in ipairs(SLOTS) do
radio(root, slotName[s[1]], "slot", s[1])
end
end
local function setupSource(_, root)
radio(root, L.ENCHANTS_ALL_SOURCES, "source", "all")
for _, line in ipairs({ 333, 165, 164, 202, 171 }) do
radio(root, internal.ProfessionName(line), "source", line)
end
radio(root, L.ENCHANTS_NOT_CRAFTED, "source", "other")
end
local function setupFilters(_, root)
radio(root, L.ENCHANTS_PERMANENT, "kind", "permanent")
radio(root, L.ENCHANTS_TEMPORARY_ONLY, "kind", "temporary")
radio(root, L.ENCHANTS_BOTH, "kind", "both")
local have = root:CreateButton(L.ENCHANTS_MATERIALS_HAVE)
radio(have, L.ENCHANTS_ANY, "have", "any")
radio(have, L.ENCHANTS_HAVE_MINE, "have", "mine")
radio(have, L.ENCHANTS_HAVE_CHARS, "have", "chars")
local level = root:CreateButton(L.ENCHANTS_CHAR_LEVEL)
radio(level, L.ENCHANTS_ANY, "level", 0)
radio(level, L.ENCHANTS_MY_LEVEL, "level", -1)
for _, n in ipairs({ 19, 29, 39, 49, 59 }) do
radio(level, format(L.ENCHANTS_UP_TO, n), "level", n)
end
local ilvl = root:CreateButton(L.ENCHANTS_ITEM_LEVEL)
radio(ilvl, L.ENCHANTS_ANY, "ilvl", 0)
for _, n in ipairs({ 15, 25, 35, 45, 60 }) do
radio(ilvl, format(L.ENCHANTS_UP_TO, n), "ilvl", n)
end
local skill = root:CreateButton(L.ENCHANTS_SKILL)
radio(skill, L.ENCHANTS_ANY, "skill", "any")
radio(skill, L.ENCHANTS_MY_SKILL, "skill", "mine")
for _, n in ipairs({ 75, 150, 225, 300 }) do
radio(skill, format(L.ENCHANTS_UP_TO, n), "skill", n)
end
end
local SORTS = { { "slot", L.ENCHANTS_SORT_SLOT }, { "name", L.ENCHANTS_SORT_NAME },
{ "skill", L.ENCHANTS_SORT_SKILL }, { "cost", L.ENCHANTS_SORT_COST } }
local function setupSort(_, root)
for _, s in ipairs(SORTS) do
radio(root, s[2], "sort", s[1])
end
end
local function newDropdown(parent, width, generator)
local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
if not (ok and dropdown and dropdown.SetupMenu) then
return nil
end
dropdown:SetWidth(width)
ns.Menus.SetupDropdown(dropdown, generator)
return dropdown
end

local function newWindow()
local f = Frames.PortraitWindow("MyForeverSuiteEnchants", L.ENCHANTS_WINDOW, {
width = 820, height = 520, resize = { 680, 360, 1500, 1200 },
layout = function()
return module.db.layout
end,
})
if f.Inset then
f.Inset:Hide()
end
f.slot = newDropdown(f, 130, setupSlot)
f.source = newDropdown(f, 130, setupSource)
f.filters = newDropdown(f, 150, setupFilters)
f.sort = newDropdown(f, 120, setupSort)
f.dropdowns = { f.slot, f.source, f.filters, f.sort }
local previous
for _, dropdown in ipairs(f.dropdowns) do
if previous then
dropdown:SetPoint("LEFT", previous, "RIGHT", 6, 0)
else
dropdown:SetPoint("TOPLEFT", 64, -30)
end
previous = dropdown
end
local ok, search = pcall(CreateFrame, "EditBox", nil, f, "SearchBoxTemplate")
if not ok then
search = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
end
search:SetSize(150, 22)
search:SetPoint("TOPRIGHT", -14, -31)
search:SetAutoFocus(false)
search:HookScript("OnTextChanged", function(self)
local text = self:GetText() or ""
if text ~= state.text then
state.text = text
refresh()
end
end)
f.search = search
local inset = Frames.Inset(f)
inset:SetPoint("TOPLEFT", 4, -64)
inset:SetPoint("BOTTOMRIGHT", -6, 26)
local box = CreateFrame("Frame", nil, inset, "WowScrollBoxList")
box:SetPoint("TOPLEFT", 4, -4)
box:SetPoint("BOTTOMRIGHT", -20, 4)
local bar = CreateFrame("EventFrame", nil, inset, "MinimalScrollBar")
bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 4, 0)
bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 4, 0)
local view = CreateScrollBoxListLinearView()
view:SetElementExtent(ROW_HEIGHT)
view:SetElementInitializer("Button", initRow)
ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
if ScrollUtil.AddManagedScrollBarVisibilityBehavior then
ScrollUtil.AddManagedScrollBarVisibilityBehavior(box, bar)
end
f.box = box
f.empty = inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
f.empty:SetPoint("CENTER")
f.empty:SetText(L.ENCHANTS_NOTHING)
f.count = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.count:SetPoint("BOTTOMLEFT", 12, 8)
f.note = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.note:SetPoint("BOTTOMRIGHT", -24, 8)
f:SetScript("OnShow", function()
refresh()
end)
return f
end

refresh = function()
if not (window and window:IsShown()) then
return
end
for _, dropdown in ipairs(window.dropdowns) do
dropdown:GenerateMenu()
end
internal.ForgetHave()
local shown = internal.Collect()
window.box:SetDataProvider(CreateDataProvider(shown), ScrollBoxConstants.RetainScrollPosition)
window.count:SetText(format(L.ENCHANTS_COUNT, #shown))
window.empty:SetShown(#shown == 0)
window.note:SetText(not ns.Prices.Available() and L.ENCHANTS_NO_PRICES
or auctionatorAPI() and L.ENCHANTS_SHOPPING_HINT or "")
end
internal.Refresh = function()
refresh()
end

function internal.Open(text)
if not module.enabled then
return
end
window = window or newWindow()
text = ns.IsText(text) and text:match("^%s*(.-)%s*$") or ""
if text ~= "" then
state.text = text
window.search:SetText(text)
window:Show()
refresh()
return
end
window:SetShown(not window:IsShown())
end

local function onBags()
if window and window:IsShown() then
refresh()
end
end
function module:OnEnable()
self:On("BAG_UPDATE_DELAYED", onBags)
ns.Slash.Add("MFSENCHANTS", "/enchants", internal.Open, L.ENCHANTS_SLASH_HELP)
if not internal.listening then
internal.listening = true
ns.Prices.OnChanged(function()
refresh()
end)
end
end

function module:OnDisable()
ns.Slash.Remove("MFSENCHANTS", "/enchants")
if window then
window:Hide()
end
end

module.actions = {
{ name = L.ENCHANTS_OPEN, button = L.ENCHANTS_OPEN_BUTTON, description = L.ENCHANTS_OPEN_DESC,
fn = function() internal.Open("") end },
ns.Slash.MacroAction(L.ENCHANTS_MACRO_WHAT, "Enchants - MFS", "Trade_Engraving", "/enchants"),
}
