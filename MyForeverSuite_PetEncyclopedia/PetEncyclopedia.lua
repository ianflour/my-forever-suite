local _, ns = ...
local format, tonumber, concat, ipairs, pairs, sort, pcall = string.format, tonumber, table.concat, ipairs, pairs,
table.sort, pcall
local CreateFrame, GameTooltip, UnitLevel = CreateFrame, GameTooltip, UnitLevel
local L = ns.L
local Frames = ns.Frames
-- Pet Encyclopedia: a window of every tameable beast and every pet ability rank. Pick a family, search for a
-- beast, area or ability, filter to what you can tame now. Data: Petopia's Forever pages (Data.lua).
local module = ns.NewModule("PetEncyclopedia", L.PETENCYCLOPEDIA_DESC, {
enabled = false,
layout = {},
})
module.title = L.PETENCYCLOPEDIA_TITLE
module.category = "character"
module.added = "1.36.0"
module.internal = { D = {} }
local internal = module.internal
local D = internal.D

local GREEN, GREY, RED, PET, RARE, ELITE = "|cff20ff20", "|cff999999", "|cffff4040", "|cffabd473", "|cff0070dd",
"|cffffd100"
local ROW_HEIGHT = 20

-- npc id -> "name \t family \t min \t max \t speed \t flags \t zone \t knows \t look \t note", parsed once.
local parsed = {}
function internal.Beast(id)
if parsed[id] ~= nil then
return parsed[id] or nil
end
local text = D.Beasts and D.Beasts[id]
if not text then
parsed[id] = false
return nil
end
local f, i = {}, 1
for part in (text .. "\t"):gmatch("([^\t]*)\t") do
f[i] = part
i = i + 1
end
local b = {
id = id, name = f[1], family = f[2], min = tonumber(f[3]) or 0, max = tonumber(f[4]) or 0,
speed = tonumber(f[5]), rare = f[6]:find("R", 1, true) ~= nil, elite = f[6]:find("E", 1, true) ~= nil,
dungeon = f[6]:find("D", 1, true) ~= nil, boss = f[6]:find("B", 1, true) ~= nil, zone = f[7],
teaches = f[8] ~= "" and f[8] or nil, look = f[9] ~= "" and f[9] or nil, note = f[10] ~= "" and f[10] or nil,
}
b.search = (b.name .. "\n" .. b.family .. "\n" .. b.zone .. "\n" .. (b.teaches or "") .. "\n" .. (b.look or "")
.. "\n" .. (b.note or "")):lower()
parsed[id] = b
return b
end

function internal.AllBeasts()
local list = {}
for id in pairs(D.Beasts or {}) do
list[#list + 1] = internal.Beast(id)
end
return list
end

function internal.Families()
local list = {}
for name in pairs(D.Families or {}) do
list[#list + 1] = name
end
sort(list)
return list
end

function internal.LevelText(b)
if b.min <= 0 then
return b.boss and "??" or "?"
end
return b.max > b.min and format("%d-%d", b.min, b.max) or tostring(b.min)
end

function internal.FamilyText(name)
local fam = D.Families and D.Families[name]
if not fam then
return nil
end
local bonus = {}
for _, k in ipairs({ "damage", "armor", "health" }) do
if fam[k] and fam[k] ~= 0 then
bonus[#bonus + 1] = format(L["PETENCYCLOPEDIA_BONUS_" .. k:upper()], fam[k])
end
end
local parts = {}
if fam.ability and fam.ability ~= "" then
parts[#parts + 1] = fam.ability
end
if #bonus > 0 then
parts[#parts + 1] = concat(bonus, ", ")
end
if fam.diet and fam.diet ~= "" then
parts[#parts + 1] = format(L.PETENCYCLOPEDIA_DIET, fam.diet)
end
return format(L.PETENCYCLOPEDIA_FAMILY, name, concat(parts, "  ·  "))
end

-- Tooltip lines for a beast; mine is your level.
function internal.BeastLines(b, mine)
local lines = {}
local head = { format(L.PETENCYCLOPEDIA_TAMEABLE, b.family) }
head[#head + 1] = b.speed and format(L.PETENCYCLOPEDIA_SPEED, format("%.1f", b.speed))
or L.PETENCYCLOPEDIA_SPEED_UNKNOWN
if b.rare then
head[#head + 1] = L.PETENCYCLOPEDIA_RARE
end
if b.elite then
head[#head + 1] = L.PETENCYCLOPEDIA_ELITE
end
if b.boss then
head[#head + 1] = L.PETENCYCLOPEDIA_BOSS
end
lines[#lines + 1] = PET .. concat(head, "  ·  ") .. "|r"
lines[#lines + 1] = format(L.PETENCYCLOPEDIA_LEVEL, internal.LevelText(b)) .. "  ·  " .. b.zone
if b.look then
lines[#lines + 1] = GREY .. format(L.PETENCYCLOPEDIA_LOOK, b.look) .. "|r"
end
if b.teaches then
lines[#lines + 1] = GREEN .. format(L.PETENCYCLOPEDIA_TEACHES, b.teaches) .. "|r"
end
if b.note then
lines[#lines + 1] = GREY .. b.note .. "|r"
end
local fam = internal.FamilyText(b.family)
if fam then
lines[#lines + 1] = GREY .. fam .. "|r"
end
if mine and b.min > mine then
lines[#lines + 1] = RED .. format(L.PETENCYCLOPEDIA_TOO_HIGH, b.min) .. "|r"
end
return lines
end

local function costText(tp)
if tp < 0 then
return L.PETENCYCLOPEDIA_TP_UNKNOWN
end
if tp == 0 then
return L.PETENCYCLOPEDIA_TP_FREE
end
return format(L.PETENCYCLOPEDIA_TP, tp)
end
internal.CostText = costText

-- Every ability rank: { ability, rank, pet level, cost, teacher npc ids, from, new }.
function internal.AllRanks()
local list = {}
for name, a in pairs(D.Abilities or {}) do
for _, r in ipairs(a.ranks) do
list[#list + 1] = { ability = name, rank = r[1], pet = r[2], tp = r[3], npcs = r[4], from = a.from, new = a.new }
end
end
return list
end

-- Whether a family can have an ability: its own ability, any of its beasts teaches it, or the trainer has it.
function internal.FamilyHas(family, rank)
if rank.from == "trainer" then
return true
end
local fam = D.Families and D.Families[family]
if fam and fam.ability == rank.ability then
return true
end
for _, a in ipairs(D.Abilities[rank.ability].ranks) do
for _, id in ipairs(a[4]) do
local b = internal.Beast(id)
if b and b.family == family then
return true
end
end
end
return false
end

local function myLevel()
local level = UnitLevel("player")
return ns.IsNumber(level) and level > 0 and level or nil
end

-- Window state and filtering.
local state = { view = "beasts", family = nil, show = "all", sort = "level", text = "" }
internal.state = state
local window, refresh

function internal.Collect()
local text = state.text:lower()
local list = {}
if state.view == "abilities" then
for _, r in ipairs(internal.AllRanks()) do
local ok = not state.family or internal.FamilyHas(state.family, r)
if ok and text ~= "" then
ok = r.ability:lower():find(text, 1, true) ~= nil
if not ok then
for _, id in ipairs(r.npcs) do
local b = internal.Beast(id)
if b and b.search:find(text, 1, true) then
ok = true
break
end
end
end
end
if ok then
list[#list + 1] = r
end
end
sort(list, function(a, b)
if a.ability ~= b.ability then
return a.ability < b.ability
end
return a.rank < b.rank
end)
return list
end
local mine = myLevel()
for _, b in ipairs(internal.AllBeasts()) do
local ok = (not state.family or b.family == state.family) and (text == "" or b.search:find(text, 1, true))
if ok and state.show == "now" then
ok = mine and b.min > 0 and b.min <= mine
elseif ok and state.show == "rare" then
ok = b.rare
elseif ok and state.show == "open" then
ok = not b.dungeon
end
if ok then
list[#list + 1] = b
end
end
local by = state.sort
sort(list, function(a, b)
if by == "speed" and a.speed ~= b.speed then
return (a.speed or 99) < (b.speed or 99)
end
if by ~= "name" and a.min ~= b.min then
return a.min < b.min
end
if a.name ~= b.name then
return a.name < b.name
end
return a.id < b.id
end)
return list
end

local function nameColor(b)
if b.rare then
return RARE
end
if b.elite or b.boss then
return ELITE
end
return "|cffffffff"
end

local function rankTooltip(owner, r)
GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
GameTooltip:AddLine(format(L.PETENCYCLOPEDIA_RANK, r.ability, r.rank))
GameTooltip:AddLine(format(L.PETENCYCLOPEDIA_PET_LEVEL, r.pet) .. "  ·  " .. costText(r.tp), 1, 1, 1)
if r.new then
GameTooltip:AddLine(L.PETENCYCLOPEDIA_NEW, 0.67, 0.83, 0.45)
end
if r.from == "trainer" then
GameTooltip:AddLine(L.PETENCYCLOPEDIA_FROM_TRAINER, 0.6, 0.6, 0.6)
elseif #r.npcs == 0 then
GameTooltip:AddLine(L.PETENCYCLOPEDIA_NO_TEACHER, 0.6, 0.6, 0.6)
else
local mine = myLevel()
for i, id in ipairs(r.npcs) do
if i > 15 then
GameTooltip:AddLine(format(L.PETENCYCLOPEDIA_MORE, #r.npcs - 15), 0.6, 0.6, 0.6)
break
end
local b = internal.Beast(id)
if b then
local high = mine and b.min > mine
GameTooltip:AddLine(nameColor(b) .. format(L.PETENCYCLOPEDIA_TEACHER, b.name, internal.LevelText(b), b.zone)
.. "|r", high and 1 or 0.8, high and 0.25 or 0.8, high and 0.25 or 0.8, true)
end
end
end
GameTooltip:Show()
end

local function initRow(row, data)
if not row.made then
row.made = true
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.name:SetPoint("LEFT", 6, 0)
row.name:SetWidth(190)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.level = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.level:SetPoint("LEFT", row.name, "RIGHT", 4, 0)
row.level:SetWidth(54)
row.level:SetJustifyH("LEFT")
row.speed = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.speed:SetPoint("LEFT", row.level, "RIGHT", 4, 0)
row.speed:SetWidth(110)
row.speed:SetJustifyH("LEFT")
row.speed:SetWordWrap(false)
row.extra = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.extra:SetPoint("LEFT", row.speed, "RIGHT", 4, 0)
row.extra:SetPoint("RIGHT", -6, 0)
row.extra:SetJustifyH("LEFT")
row.extra:SetWordWrap(false)
local highlight = row:CreateTexture(nil, "HIGHLIGHT")
highlight:SetAllPoints()
highlight:SetColorTexture(1, 1, 1, 0.08)
row:SetScript("OnEnter", function(self)
local d = self.data
if d.ability then
rankTooltip(self, d)
return
end
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:AddLine(nameColor(d) .. d.name .. "|r")
for _, line in ipairs(internal.BeastLines(d, myLevel())) do
GameTooltip:AddLine(line, 1, 1, 1, true)
end
GameTooltip:Show()
end)
row:SetScript("OnLeave", GameTooltip_Hide)
end
row.data = data
if data.ability then
row.name:SetText(format(L.PETENCYCLOPEDIA_RANK, data.ability, data.rank))
row.level:SetText(tostring(data.pet))
row.speed:SetText(GREY .. costText(data.tp) .. "|r")
if data.from == "trainer" then
row.extra:SetText(GREY .. L.PETENCYCLOPEDIA_FROM_TRAINER .. "|r")
elseif #data.npcs == 0 then
row.extra:SetText(GREY .. L.PETENCYCLOPEDIA_NO_TEACHER .. "|r")
else
local names = {}
for i = 1, math.min(3, #data.npcs) do
local b = internal.Beast(data.npcs[i])
names[#names + 1] = b and b.name or "?"
end
row.extra:SetText(format(L.PETENCYCLOPEDIA_TEACHERS, #data.npcs) .. ": " .. GREY .. concat(names, ", ") .. "|r")
end
return
end
local mine = myLevel()
row.name:SetText(nameColor(data) .. data.name .. "|r")
local high = mine and data.min > mine
row.level:SetText((high and RED or "") .. internal.LevelText(data) .. (high and "|r" or ""))
row.speed:SetText(data.speed and format("%.1f  %s", data.speed, GREY .. data.family .. "|r") or (GREY .. "?  " .. data.family .. "|r"))
local extra = data.zone
if data.teaches then
extra = extra .. "  " .. GREEN .. data.teaches .. "|r"
end
row.extra:SetText(extra)
end

local VIEWS = { { "beasts", L.PETENCYCLOPEDIA_BEASTS }, { "abilities", L.PETENCYCLOPEDIA_ABILITIES } }
local SHOWS = {
{ "all", L.PETENCYCLOPEDIA_SHOW_ALL }, { "now", L.PETENCYCLOPEDIA_SHOW_NOW },
{ "rare", L.PETENCYCLOPEDIA_SHOW_RARE }, { "open", L.PETENCYCLOPEDIA_SHOW_OPEN },
}
local SORTS = {
{ "level", L.PETENCYCLOPEDIA_SORT_LEVEL }, { "speed", L.PETENCYCLOPEDIA_SORT_SPEED },
{ "name", L.PETENCYCLOPEDIA_SORT_NAME },
}
local function radios(root, choices, key)
for _, c in ipairs(choices) do
root:CreateRadio(c[2], function()
return state[key] == c[1]
end, function()
state[key] = c[1]
refresh()
end)
end
end
local function setupFamily(_, root)
root:CreateRadio(L.PETENCYCLOPEDIA_ALL_FAMILIES, function()
return state.family == nil
end, function()
state.family = nil
refresh()
end)
for _, name in ipairs(internal.Families()) do
root:CreateRadio(name, function()
return state.family == name
end, function()
state.family = name
refresh()
end)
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
local f = Frames.PortraitWindow("MyForeverSuitePetEncyclopedia", L.PETENCYCLOPEDIA_WINDOW, {
width = 820, height = 520, resize = { 680, 360, 1500, 1200 }, strata = "HIGH",
layout = function()
return module.db.layout
end,
})
if f.Inset then
f.Inset:Hide()
end
f.view = newDropdown(f, 110, function(_, root) radios(root, VIEWS, "view") end)
f.family = newDropdown(f, 140, setupFamily)
f.show = newDropdown(f, 160, function(_, root) radios(root, SHOWS, "show") end)
f.sort = newDropdown(f, 140, function(_, root) radios(root, SORTS, "sort") end)
local previous
for _, dropdown in ipairs({ f.view, f.family, f.show, f.sort }) do
if dropdown then
if previous then
dropdown:SetPoint("LEFT", previous, "RIGHT", 6, 0)
else
dropdown:SetPoint("TOPLEFT", 64, -30)
end
previous = dropdown
end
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
f.familyLine = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.familyLine:SetPoint("TOPLEFT", 12, -64)
f.familyLine:SetPoint("TOPRIGHT", -12, -64)
f.familyLine:SetJustifyH("LEFT")
f.familyLine:SetWordWrap(false)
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
f.empty:SetText(L.PETENCYCLOPEDIA_NOTHING)
f.count = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.count:SetPoint("BOTTOMLEFT", 12, 8)
f.source = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.source:SetPoint("BOTTOMRIGHT", -24, 8)
f.source:SetText(L.PETENCYCLOPEDIA_SOURCE)
f:SetScript("OnShow", function()
refresh()
end)
return f
end

refresh = function()
if not (window and window:IsShown()) then
return
end
for _, dropdown in ipairs({ window.view, window.family, window.show, window.sort }) do
if dropdown then
dropdown:GenerateMenu()
end
end
local beasts = state.view == "beasts"
if window.show then
window.show:SetShown(beasts)
end
if window.sort then
window.sort:SetShown(beasts)
end
window.familyLine:SetText(state.family and (internal.FamilyText(state.family) or state.family) or "")
local list = internal.Collect()
window.box:SetDataProvider(CreateDataProvider(list), ScrollBoxConstants.DiscardScrollPosition)
window.count:SetText(format(L.PETENCYCLOPEDIA_COUNT, #list))
window.empty:SetShown(#list == 0)
end

function internal.Open(text)
if not module.enabled then
return
end
window = window or newWindow()
text = ns.IsText(text) and text:match("^%s*(.-)%s*$") or ""
if text ~= "" then
state.text = text
state.family = nil
window.search:SetText(text)
window:Show()
refresh()
return
end
window:SetShown(not window:IsShown())
end

function module:OnEnable()
ns.Slash.Add("MFSPETS", "/pets", internal.Open, L.PETENCYCLOPEDIA_SLASH_HELP)
end

function module:OnDisable()
ns.Slash.Remove("MFSPETS", "/pets")
if window then
window:Hide()
end
end

module.actions = {
{ name = L.PETENCYCLOPEDIA_OPEN, button = L.PETENCYCLOPEDIA_OPEN_BUTTON, description = L.PETENCYCLOPEDIA_OPEN_DESC,
fn = function() internal.Open("") end },
ns.Slash.MacroAction(L.PETENCYCLOPEDIA_MACRO_WHAT, "Pets - MFS", "Ability_Hunter_BeastTaming", "/pets"),
}
