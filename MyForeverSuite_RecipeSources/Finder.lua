local _, ns = ...
local format, ipairs, pairs, sort, pcall = string.format, ipairs, pairs, table.sort, pcall
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local C_Item = C_Item
local L = ns.L
local Frames = ns.Frames
local module = ns.modules.RecipeSources
local internal = module.internal

-- Recipe Finder: every recipe of a profession for any of your characters, with what they
-- still miss and where to get it. Works anywhere, without opening the profession.

local ROW_HEIGHT = 22
local KIND_ORDER = { "trainer", "vendor", "quest", "drop", "object" }
local SHOW = {
{ "missing", L.RECIPESOURCES_SHOW_MISSING },
{ "learnable", L.RECIPESOURCES_SHOW_LEARNABLE },
{ "all", L.RECIPESOURCES_SHOW_ALL },
}
local ALL_LINES = 0

local window
local state = { guid = nil, line = nil, show = "missing", text = "" }
local refresh

local function characterEntry()
local db = module.db
local entry = state.guid and db.characters[state.guid]
if not entry then
state.guid = internal.me()
entry = internal.remember()
end
return entry
end

local function linesOf(entry)
local lines = {}
for line in pairs(entry and entry.skills or {}) do
lines[#lines + 1] = line
end
sort(lines, function(a, b)
return internal.LineName(a) < internal.LineName(b)
end)
return lines
end

local function wanted(stateName)
if state.show == "all" then
return true
end
if state.show == "learnable" then
return stateName == "now"
end
return stateName ~= "known"
end

local function collect()
local entry = characterEntry()
local list = {}
if not entry then
return list
end
local text = state.text
local byText = text ~= "" and {}
if byText then
for _, spell in ipairs(internal.Search(text)) do
byText[spell] = true
end
end
for spell, recipe in pairs(internal.spells) do
local line = recipe[1]
local inLine = state.line == ALL_LINES and (byText or entry.skills[line]) or line == state.line
if inLine and (not byText or byText[spell]) then
local stateName, skill = internal.State(state.guid, entry, spell)
if wanted(stateName) then
list[#list + 1] = { spell = spell, need = recipe[2], state = stateName, skill = skill,
name = internal.SpellName(spell) }
end
end
end
sort(list, function(a, b)
if a.need ~= b.need then
return a.need < b.need
end
return a.name < b.name
end)
return list
end

local function kindIcons(spell)
local kinds = internal.Kinds(spell)
local out = {}
for _, kind in ipairs(KIND_ORDER) do
if kinds[kind] then
out[#out + 1] = format("|T%s:14:14|t", internal.ICONS[kind])
end
end
return table.concat(out, "")
end

local function initRow(row, data)
if not row.made then
row.made = true
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(18, 18)
row.icon:SetPoint("LEFT", 4, 0)
row.kinds = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.kinds:SetPoint("RIGHT", -6, 0)
row.need = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.need:SetPoint("RIGHT", row.kinds, "LEFT", -8, 0)
row.need:SetWidth(36)
row.need:SetJustifyH("RIGHT")
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
row.text:SetPoint("RIGHT", row.need, "LEFT", -6, 0)
row.text:SetJustifyH("LEFT")
row.text:SetWordWrap(false)
row.selected = row:CreateTexture(nil, "BACKGROUND")
row.selected:SetAllPoints()
row.selected:SetColorTexture(1, 0.82, 0, 0.15)
local highlight = row:CreateTexture(nil, "HIGHLIGHT")
highlight:SetAllPoints()
highlight:SetColorTexture(1, 1, 1, 0.08)
row:SetScript("OnClick", function(self)
if IsModifiedClick and IsModifiedClick("CHATLINK") then
local recipe = internal.spells[self.data.spell]
local item = recipe[7][1] or (recipe[3] > 0 and recipe[3])
if item then
internal.Link(item)
end
return
end
state.selected = self.data.spell
window.pane:SetRecipe(self.data.spell)
window.pane:Show()
refresh(true)
end)
row:SetScript("OnEnter", function(self)
local recipe = internal.spells[self.data.spell]
local item = recipe[3] > 0 and recipe[3] or recipe[7][1]
if item then
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetItemByID(item)
GameTooltip:Show()
end
end)
row:SetScript("OnLeave", GameTooltip_Hide)
end
row.data = data
local recipe = internal.spells[data.spell]
local product = recipe[3] > 0 and recipe[3] or nil
row.icon:SetTexture(product and C_Item.GetItemIconByID(product) or 134939)
local quality = product and C_Item.GetItemQualityByID(product)
local color = quality and ns.Colors.Quality(quality)
row.text:SetText(color and color.WrapTextInColorCode and color:WrapTextInColorCode(data.name) or data.name)
local stateColor = internal.STATE_COLORS[data.state] or HIGHLIGHT_FONT_COLOR
row.need:SetText(stateColor:WrapTextInColorCode(data.need))
row.kinds:SetText(kindIcons(data.spell))
row.selected:SetShown(state.selected == data.spell)
end

local function setupCharacter(dropdown, root)
for _, c in ipairs(internal.Characters()) do
root:CreateRadio(internal.ColoredName(c.entry), function()
return state.guid == c.guid
end, function()
state.guid = c.guid
state.line = nil
refresh()
end)
end
end

local function setupLine(dropdown, root)
local entry = characterEntry()
root:CreateRadio(L.RECIPESOURCES_ALL_PROFESSIONS, function()
return state.line == ALL_LINES
end, function()
state.line = ALL_LINES
refresh()
end)
for _, line in ipairs(linesOf(entry)) do
local skill = entry.skills[line]
root:CreateRadio(format("%s (%d/%d)", internal.LineName(line), skill[1], skill[2]), function()
return state.line == line
end, function()
state.line = line
refresh()
end)
end
end

local function setupShow(dropdown, root)
for _, choice in ipairs(SHOW) do
root:CreateRadio(choice[2], function()
return state.show == choice[1]
end, function()
state.show = choice[1]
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
local f = Frames.PortraitWindow("MyForeverSuiteRecipeFinder", L.RECIPESOURCES_FINDER, {
width = 720, height = 500, resize = { 620, 360, 1400, 1200 }, strata = "HIGH",
layout = function()
return module.db.layout
end,
})
if f.Inset then
f.Inset:Hide()
end
f.character = newDropdown(f, 150, setupCharacter)
f.line = newDropdown(f, 170, setupLine)
f.show = newDropdown(f, 140, setupShow)
local previous
for _, dropdown in ipairs({ f.character, f.line, f.show }) do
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
search:SetSize(160, 22)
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
inset:SetPoint("TOPLEFT", 4, -62)
inset:SetPoint("BOTTOMRIGHT", -310, 26)
f.inset = inset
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
local right = Frames.Inset(f)
right:SetPoint("TOPLEFT", inset, "TOPRIGHT", 4, 0)
right:SetPoint("BOTTOMRIGHT", -6, 26)
f.pane = internal.NewPane(right, { everyone = true, character = function()
return state.guid, characterEntry()
end })
f.pane:SetAllPoints()
f.pane:Hide()
f.hint = right:CreateFontString(nil, "OVERLAY", "GameFontDisable")
f.hint:SetPoint("CENTER")
f.hint:SetWidth(240)
f.hint:SetText(L.RECIPESOURCES_PICK)
f.count = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.count:SetPoint("BOTTOMLEFT", 12, 8)
f.source = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.source:SetPoint("BOTTOMRIGHT", -24, 8)
f.source:SetText(format(L.RECIPESOURCES_DATA, internal.dataBuild or "?"))
f:SetScript("OnShow", function()
refresh()
end)
return f
end

refresh = function(keepScroll)
if not (window and window:IsShown()) then
return
end
local entry = characterEntry()
if state.line == nil then
local lines = linesOf(entry)
state.line = lines[1] or ALL_LINES
end
for _, dropdown in ipairs({ window.character, window.line, window.show }) do
if dropdown then
dropdown:GenerateMenu()
end
end
local list = collect()
window.box:SetDataProvider(CreateDataProvider(list), keepScroll and ScrollBoxConstants.RetainScrollPosition
or ScrollBoxConstants.DiscardScrollPosition)
window.count:SetText(format(L.RECIPESOURCES_COUNT, #list))
window.hint:SetShown(not window.pane:IsShown())
if window.pane:IsShown() then
window.pane:Redraw()
end
end

function internal.OpenFinder(text)
if not module.enabled then
return
end
window = window or newWindow()
text = ns.IsText(text) and text:match("^%s*(.-)%s*$") or ""
if text ~= "" then
state.text = text
state.line = ALL_LINES
window.search:SetText(text)
window:Show()
refresh()
return
end
if window:IsShown() then
window:Hide()
else
window:Show()
end
end

internal.OnChanged(function()
refresh(true)
end)

internal.WhenEnabled(function() end, function()
if window then
window:Hide()
end
end)
