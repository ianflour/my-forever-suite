local _, ns = ...
local format, ipairs, sort, concat, pcall, type, tostring = string.format, ipairs, table.sort,
table.concat, pcall, type, tostring
local CreateFrame, GameTooltip, UnitLevel, UnitClass = CreateFrame, GameTooltip, UnitLevel, UnitClass
local L = ns.L
local Frames = ns.Frames
-- Gold Farms: a window of good ways to make gold on WoW: Forever, per class, spec and level. Filter to what you
-- can do now, read the route and what sells, and see current auction prices of the key drops. Data: Data.lua
-- (hand-written from Forever guides, each entry with its source).
local module = ns.NewModule("GoldFarms", L.GOLDFARMS_DESC, {
enabled = false,
layout = {},
})
module.title = L.GOLDFARMS_TITLE
module.category = "character"
module.added = "1.37.0"
module.internal = { D = {} }
local internal = module.internal
local D = internal.D

local GOLD, GREY, RED, GREEN, WHITE = "|cffffd100", "|cff999999", "|cffff4040", "|cff20ff20", "|cffffffff"
local ROW_HEIGHT = 20
local COPPER_PER_GOLD = 10000
internal.KINDS = { "solo", "gather", "dungeon", "profession", "other" }

local function myLevel()
local level = UnitLevel("player")
return ns.IsNumber(level) and level > 0 and level or nil
end

local function myClass()
local _, token = UnitClass("player")
return ns.IsText(token) and D.Specs and D.Specs[token] and token or nil
end

-- The talent tab with the most points (1-3), or nil when untalented or unknown.
local function mySpec()
if not (ns.Talents and ns.Talents.Dominant) then
return nil
end
local ok, tab, total = pcall(ns.Talents.Dominant)
if ok and type(tab) == "table" and type(total) == "number" and total > 0 and type(tab.index) == "number" then
return tab.index
end
return nil
end

function internal.ClassName(token)
local names = LOCALIZED_CLASS_NAMES_MALE
local name = type(names) == "table" and names[token]
return ns.IsText(name) and name or (D.ClassNames and D.ClassNames[token]) or token
end

-- Whether a farm suits a class (nil = any class shown) and a spec index (nil/0 = any spec).
function internal.Fits(farm, class, spec)
if not class then
return true
end
if farm.classes then
local found = false
for _, c in ipairs(farm.classes) do
if c == class then
found = true
break
end
end
if not found then
return false
end
end
local wanted = spec and spec > 0 and farm.specs and farm.specs[class]
if not wanted then
return true
end
for _, s in ipairs(wanted) do
if s == spec then
return true
end
end
return false
end

-- Level filter: "now" = you're at least the minimum level, "band" = you're inside the range (a few levels over
-- the top still count), "all" = no level filter.
local OVER_BAND = 5
function internal.LevelFits(farm, how, level)
if how == "all" or not level then
return true
end
if level < farm.min then
return false
end
return how ~= "band" or level <= farm.max + OVER_BAND
end

function internal.LevelText(farm)
return farm.max > farm.min and format("%d-%d", farm.min, farm.max) or tostring(farm.min)
end

function internal.GoldText(farm)
if farm.gph then
return format("%dg", farm.gph)
end
return farm.reports and "~" or "?"
end

-- Live value of one item: auction price when a price source is on, else the vendor price.
function internal.ItemValue(itemID)
local Prices = ns.Prices
if not Prices then
return nil
end
local copper = Prices.Available() and Prices.Auction(itemID)
if type(copper) == "number" and copper > 0 then
return copper, "auction"
end
copper = Prices.Vendor(itemID)
if type(copper) == "number" and copper > 0 then
return copper, "vendor"
end
return nil
end

local searchCache = setmetatable({}, { __mode = "k" })
local function searchText(farm)
local text = searchCache[farm]
if not text then
text = concat({ farm.name, farm.zone, farm.route or "", farm.drops or "", farm.needs or "" }, "\n"):lower()
searchCache[farm] = text
end
return text
end

-- Window state; class/spec/level start from your character when the window first opens.
local state = { class = nil, spec = 0, level = "now", kind = "all", sort = "gold", text = "", primed = false }
internal.state = state

function internal.Prime()
if state.primed then
return
end
state.primed = true
state.class = myClass()
state.spec = state.class and mySpec() or 0
end

function internal.Collect()
local text = state.text:lower()
local level = myLevel()
local list = {}
for _, farm in ipairs(D.Farms or {}) do
if internal.Fits(farm, state.class, state.spec) and internal.LevelFits(farm, state.level, level)
and (state.kind == "all" or farm.kind == state.kind)
and (text == "" or searchText(farm):find(text, 1, true)) then
list[#list + 1] = farm
end
end
local by = state.sort
sort(list, function(a, b)
if by == "gold" then
local ga, gb = a.gph or -1, b.gph or -1
if ga ~= gb then
return ga > gb
end
if (a.reports ~= nil) ~= (b.reports ~= nil) then
return a.reports ~= nil
end
end
if by ~= "name" and a.min ~= b.min then
if by == "gold" then
return a.min > b.min
end
return a.min < b.min
end
return a.name < b.name
end)
return list
end

-- Tooltip lines for a farm: { text, wrap } pairs; class is the window's class filter.
function internal.Lines(farm, class)
local lines = {}
local function add(text, color)
if text and text ~= "" then
lines[#lines + 1] = (color or WHITE) .. text .. "|r"
end
end
local head = { L["GOLDFARMS_KIND_" .. farm.kind:upper()] or farm.kind, format(L.GOLDFARMS_LEVEL, internal.LevelText(farm)) }
if farm.group then
head[#head + 1] = farm.group
end
add(concat(head, "  ·  "), GOLD)
add(farm.zone)
if farm.classes or farm.specs then
local who = {}
for _, c in ipairs(farm.classes or D.Classes) do
local specs = farm.specs and farm.specs[c]
local name = internal.ClassName(c)
if specs then
local names = {}
for _, s in ipairs(specs) do
names[#names + 1] = D.Specs[c][s]
end
name = name .. " (" .. concat(names, "/") .. ")"
end
who[#who + 1] = name
end
add(format(L.GOLDFARMS_FOR, concat(who, ", ")), GREY)
end
if farm.gph then
add(format(L.GOLDFARMS_GPH, farm.gph), GREEN)
end
if farm.reports then
add(format(L.GOLDFARMS_REPORTS, farm.reports), GREEN)
end
if farm.warn then
add(farm.warn, RED)
end
if farm.route then
add(format(L.GOLDFARMS_ROUTE, farm.route))
end
if farm.drops then
add(format(L.GOLDFARMS_DROPS, farm.drops))
end
if farm.needs then
add(format(L.GOLDFARMS_NEEDS, farm.needs))
end
if farm.risks then
add(format(L.GOLDFARMS_RISKS, farm.risks), "|cffff9933")
end
local note = class and farm.notes and farm.notes[class]
if note then
add(format(L.GOLDFARMS_NOTE, internal.ClassName(class), note), "|cff66ccff")
end
if farm.items and #farm.items > 0 then
local prices = {}
for _, id in ipairs(farm.items) do
local copper, kind = internal.ItemValue(id)
if copper then
prices[#prices + 1] = format("%s %s%s", (D.Items and D.Items[id]) or ("item " .. id),
ns.MoneyShort and ns.MoneyShort(copper) or format("%.2fg", copper / COPPER_PER_GOLD),
kind == "vendor" and (" " .. L.GOLDFARMS_VENDOR) or "")
end
end
if #prices > 0 then
add(format(L.GOLDFARMS_PRICES, concat(prices, ", ")), GOLD)
end
end
if farm.classic then
add(L.GOLDFARMS_CLASSIC, RED)
end
add(format(L.GOLDFARMS_SOURCE_LINE, (D.Sources and D.Sources[farm.source]) or farm.source or "?"), GREY)
return lines
end

local window, refresh

local function initRow(row, farm)
if not row.made then
row.made = true
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.name:SetPoint("LEFT", 6, 0)
row.name:SetWidth(250)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.level = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.level:SetPoint("LEFT", row.name, "RIGHT", 4, 0)
row.level:SetWidth(50)
row.level:SetJustifyH("LEFT")
row.gold = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.gold:SetPoint("LEFT", row.level, "RIGHT", 4, 0)
row.gold:SetWidth(50)
row.gold:SetJustifyH("RIGHT")
row.kind = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.kind:SetPoint("LEFT", row.gold, "RIGHT", 10, 0)
row.kind:SetWidth(80)
row.kind:SetJustifyH("LEFT")
row.zone = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.zone:SetPoint("LEFT", row.kind, "RIGHT", 4, 0)
row.zone:SetPoint("RIGHT", -6, 0)
row.zone:SetJustifyH("LEFT")
row.zone:SetWordWrap(false)
local highlight = row:CreateTexture(nil, "HIGHLIGHT")
highlight:SetAllPoints()
highlight:SetColorTexture(1, 1, 1, 0.08)
row:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:AddLine(self.data.name)
for _, line in ipairs(internal.Lines(self.data, state.class)) do
GameTooltip:AddLine(line, 1, 1, 1, true)
end
GameTooltip:Show()
end)
row:SetScript("OnLeave", GameTooltip_Hide)
end
row.data = farm
local level = myLevel()
local high = level and farm.min > level
row.name:SetText((farm.warn and RED or (farm.classic and GREY or WHITE)) .. farm.name .. "|r")
row.level:SetText((high and RED or "") .. internal.LevelText(farm) .. (high and "|r" or ""))
row.gold:SetText((farm.gph and GOLD or GREY) .. internal.GoldText(farm) .. "|r")
row.kind:SetText(GREY .. (L["GOLDFARMS_KIND_" .. farm.kind:upper()] or farm.kind) .. "|r")
row.zone:SetText(farm.zone)
end

local LEVELS = {
{ "now", L.GOLDFARMS_LEVEL_NOW }, { "band", L.GOLDFARMS_LEVEL_BAND }, { "all", L.GOLDFARMS_LEVEL_ALL },
}
local SORTS = {
{ "gold", L.GOLDFARMS_SORT_GOLD }, { "level", L.GOLDFARMS_SORT_LEVEL }, { "name", L.GOLDFARMS_SORT_NAME },
}
local function radio(root, text, key, value)
root:CreateRadio(text, function()
return state[key] == value
end, function()
state[key] = value
if key == "class" then
state.spec = 0
end
refresh()
end)
end
local function setupClass(_, root)
radio(root, L.GOLDFARMS_ALL_CLASSES, "class", nil)
for _, c in ipairs(D.Classes or {}) do
radio(root, internal.ClassName(c), "class", c)
end
end
local function setupSpec(_, root)
radio(root, L.GOLDFARMS_ANY_SPEC, "spec", 0)
for i, name in ipairs(state.class and D.Specs[state.class] or {}) do
radio(root, name, "spec", i)
end
end
local function setupKind(_, root)
radio(root, L.GOLDFARMS_ALL_KINDS, "kind", "all")
for _, k in ipairs(internal.KINDS) do
radio(root, L["GOLDFARMS_KIND_" .. k:upper()], "kind", k)
end
end
local function setupList(choices, key)
return function(_, root)
for _, c in ipairs(choices) do
radio(root, c[2], key, c[1])
end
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
local f = Frames.PortraitWindow("MyForeverSuiteGoldFarms", L.GOLDFARMS_WINDOW, {
width = 860, height = 520, resize = { 700, 360, 1500, 1200 }, strata = "HIGH",
layout = function()
return module.db.layout
end,
})
if f.Inset then
f.Inset:Hide()
end
f.class = newDropdown(f, 120, setupClass)
f.spec = newDropdown(f, 130, setupSpec)
f.level = newDropdown(f, 150, setupList(LEVELS, "level"))
f.kind = newDropdown(f, 120, setupKind)
f.sort = newDropdown(f, 120, setupList(SORTS, "sort"))
-- Dropdowns may be missing on an old client: keep only the ones that exist.
f.dropdowns = {}
local made = { f.class, f.spec, f.level, f.kind, f.sort }
for i = 1, 5 do
if made[i] then
f.dropdowns[#f.dropdowns + 1] = made[i]
end
end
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
search:SetSize(130, 22)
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
f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.hint:SetPoint("TOPLEFT", 12, -64)
f.hint:SetPoint("TOPRIGHT", -12, -64)
f.hint:SetJustifyH("LEFT")
f.hint:SetWordWrap(false)
f.hint:SetText(L.GOLDFARMS_HINT)
local inset = Frames.Inset(f)
inset:SetPoint("TOPLEFT", 4, -80)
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
f.empty:SetText(L.GOLDFARMS_NOTHING)
f.count = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.count:SetPoint("BOTTOMLEFT", 12, 8)
f.source = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.source:SetPoint("BOTTOMRIGHT", -24, 8)
f.source:SetText(L.GOLDFARMS_SOURCE)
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
if window.spec then
window.spec:SetShown(state.class ~= nil)
end
local list = internal.Collect()
window.box:SetDataProvider(CreateDataProvider(list), ScrollBoxConstants.DiscardScrollPosition)
window.count:SetText(format(L.GOLDFARMS_COUNT, #list))
window.empty:SetShown(#list == 0)
end

function internal.Open(text)
if not module.enabled then
return
end
internal.Prime()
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

local function pricesChanged()
refresh()
end

function module:OnEnable()
ns.Slash.Add("MFSGOLDFARMS", "/goldfarms", internal.Open, L.GOLDFARMS_SLASH_HELP)
if ns.Prices and ns.Prices.OnChanged and not internal.listening then
internal.listening = true
ns.Prices.OnChanged(pricesChanged)
end
end

function module:OnDisable()
ns.Slash.Remove("MFSGOLDFARMS", "/goldfarms")
if window then
window:Hide()
end
end

module.actions = {
{ name = L.GOLDFARMS_OPEN, button = L.GOLDFARMS_OPEN_BUTTON, description = L.GOLDFARMS_OPEN_DESC,
fn = function() internal.Open("") end },
ns.Slash.MacroAction(L.GOLDFARMS_MACRO_WHAT, "Gold Farms - MFS", "INV_Misc_Coin_01", "/goldfarms"),
}
