local _, ns = ...
local ipairs, max = ipairs, math.max
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip
local hasTemplate, hasAtlas = ns.Frames.HasTemplate, ns.Frames.HasAtlas
local Kit = {}
ns.SettingsKit = Kit
local LIST_LEFT, LIST_ROW = 7, 20
local L = ns.L
local CATEGORIES = {
{ "automation", L.CATEGORY_AUTOMATION },
{ "character", L.CATEGORY_CHARACTER },
{ "chat", L.CATEGORY_CHAT },
{ "interface", L.CATEGORY_INTERFACE },
{ "items", L.CATEGORY_ITEMS },
{ "map", L.CATEGORY_MAP },
{ "quests", L.CATEGORY_QUESTS },
{ "system", L.CATEGORY_SYSTEM },
{ "units", L.CATEGORY_UNITS },
}
table.sort(CATEGORIES, function(a, b) return string.lower(a[2]) < string.lower(b[2]) end)
CATEGORIES[#CATEGORIES + 1] = { "other", L.CATEGORY_OTHER }
local CATEGORY_NAMES, CATEGORY_RANKS = {}, {}
for i, group in ipairs(CATEGORIES) do
CATEGORY_NAMES[group[1]] = group[2]
CATEGORY_RANKS[group[1]] = i
end
Kit.CATEGORIES = CATEGORIES
Kit.CATEGORY_NAMES, Kit.CATEGORY_RANKS = CATEGORY_NAMES, CATEGORY_RANKS
function Kit.CategoryOf(module)
return CATEGORY_NAMES[module.category] and module.category or "other"
end
function Kit.AddPageTitle(frame, text)
local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightHuge")
title:SetPoint("TOPLEFT", 7, -22)
title:SetText(text)
local divider = frame:CreateTexture(nil, "ARTWORK")
divider:SetAtlas("Options_HorizontalDivider", true)
divider:SetPoint("TOP", 0, -50)
return title
end
function Kit.NewScroll(parent)
local template = "ScrollFrameTemplate"
if not hasTemplate(template) then
template = "UIPanelScrollFrameTemplate"
end
return CreateFrame("ScrollFrame", nil, parent, template)
end
function Kit.ShowTooltip(owner, title, text)
GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
GameTooltip:SetText(title, 1, 1, 1)
if text and text ~= "" then
local gold = NORMAL_FONT_COLOR
GameTooltip:AddLine(text, gold.r, gold.g, gold.b, true)
end
GameTooltip:Show()
end
function Kit.HideTooltip(owner)
if GameTooltip:GetOwner() == owner then
GameTooltip:Hide()
end
end
function Kit.AddTooltip(row, title, text, ...)
if not text or text == "" then
return
end
local function enter()
local shown = text
if type(shown) == "function" then
shown = shown()
end
Kit.ShowTooltip(row, title, shown)
end
local function leave()
Kit.HideTooltip(row)
end
for _, frame in ipairs({ row, ... }) do
frame:HookScript("OnEnter", enter)
frame:HookScript("OnLeave", leave)
end
end
function Kit.NewCheckbox(parent, size, onClick)
local box
if hasAtlas("checkbox-minimal") then
box = CreateFrame("CheckButton", nil, parent)
box:SetSize(size, size)
box:SetNormalAtlas("checkbox-minimal")
box:SetPushedAtlas("checkbox-minimal")
local check = box:CreateTexture(nil, "ARTWORK")
check:SetAtlas("checkmark-minimal")
check:SetAllPoints()
box:SetCheckedTexture(check)
local grey = box:CreateTexture(nil, "ARTWORK")
grey:SetAtlas("checkmark-minimal-disabled")
grey:SetAllPoints()
box:SetDisabledCheckedTexture(grey)
else
box = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
box:SetSize(size, size)
end
box:SetScript("OnClick", function(self)
local checked = self:GetChecked() and true or false
if PlaySound and SOUNDKIT then
PlaySound(checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON
or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
end
onClick(checked)
end)
return box
end
function Kit.AddLabeledCheck(frame, anchor, text, onClick)
local box = Kit.NewCheckbox(frame, 22, onClick)
local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
label:SetText(text)
label:SetPoint("RIGHT", anchor, "LEFT", -12, 0)
box:SetPoint("RIGHT", label, "LEFT", -2, 0)
box:SetHitRectInsets(0, -(ns.Text.Width(label) + 2), 0, 0)
return box
end
function Kit.NewButton(parent, text, width, fn)
return ns.Frames.Button(parent, text, width, fn)
end
function Kit.NewDropdown(parent, width, list, get, set)
if not _G.WowStyle1DropdownMixin then
return nil
end
local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
if not (ok and dropdown and dropdown.SetupMenu) then
return nil
end
dropdown:SetWidth(width)
ns.Menus.SetupDropdown(dropdown, function(_, root)
for _, entry in ipairs(list()) do
root:CreateRadio(entry[2], function(value)
return get() == value
end, function(value)
set(value)
end, entry[1])
end
end)
return dropdown
end
function Kit.NewResetButton(row, size, onClick)
local atlas = ns.Frames.FirstAtlas("common-icon-undo", "talents-button-undo")
if not atlas then
return nil
end
local button = CreateFrame("Button", nil, row)
button:SetSize(size, size)
button:SetPoint("RIGHT", -2, 0)
local icon = button:CreateTexture(nil, "ARTWORK")
icon:SetAtlas(atlas)
icon:SetSize(16, 16)
icon:SetPoint("CENTER")
button:SetHighlightAtlas(atlas, "ADD")
button:GetHighlightTexture():SetAllPoints(icon)
button:SetScript("OnMouseDown", function(self)
if self:IsEnabled() then
icon:SetPoint("CENTER", 1, -1)
end
end)
button:SetScript("OnMouseUp", function() icon:SetPoint("CENTER") end)
button:SetScript("OnClick", function()
if PlaySound and SOUNDKIT then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
end
onClick()
end)
return button, icon
end
function Kit.NewStack(parent, width, gap)
local stack = CreateFrame("Frame", nil, parent)
stack:SetWidth(width)
stack.entries, stack.gap, stack.top, stack.bottom = {}, gap, 0, 0
return stack
end
function Kit.AddEntry(stack, frame, shown, gap)
stack.entries[#stack.entries + 1] = { frame = frame, shown = shown, gap = gap }
end
function Kit.Layout(stack)
local y, any = -stack.top, false
for _, entry in ipairs(stack.entries) do
local shown = not entry.shown or entry.shown() and true or false
entry.frame:SetShown(shown)
if shown then
if any then
y = y - (entry.gap or stack.gap)
end
entry.frame:ClearAllPoints()
entry.frame:SetPoint("TOPLEFT", 0, y)
y = y - entry.frame:GetHeight()
any = true
end
end
stack:SetHeight(max(-y + stack.bottom, 1))
end
function Kit.NewSplit(frame, listWidth, scrollBox, top)
local width = frame:GetWidth()
width = width > 0 and width or 615
local paneLeft = LIST_LEFT + listWidth + 41
local split = {}
top = top or 60
local list = Kit.NewScroll(frame)
list:SetPoint("TOPLEFT", LIST_LEFT, -top)
list:SetPoint("BOTTOMLEFT", LIST_LEFT, 8)
list:SetWidth(listWidth)
split.listScroll = list
split.list = Kit.NewStack(list, listWidth, 2)
split.list.bottom = 8
list:SetScrollChild(split.list)
local line = frame:CreateTexture(nil, "ARTWORK")
line:SetColorTexture(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, 0.25)
line:SetWidth(1)
line:SetPoint("TOPLEFT", paneLeft - 12, -(top + 6))
line:SetPoint("BOTTOMLEFT", paneLeft - 12, 14)
local pane
if scrollBox then
pane = CreateFrame("Frame", nil, frame, "WowScrollBoxList")
split.scrollBar = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
split.scrollBar:SetPoint("TOPLEFT", pane, "TOPRIGHT", 8, 0)
split.scrollBar:SetPoint("BOTTOMLEFT", pane, "BOTTOMRIGHT", 8, 0)
else
pane = Kit.NewScroll(frame)
end
pane:SetPoint("TOPLEFT", paneLeft, -top)
pane:SetPoint("BOTTOMRIGHT", -32, 8)
split.pane, split.paneWidth = pane, width - paneLeft - 32
if not scrollBox then
split.paneContent = CreateFrame("Frame", nil, pane)
split.paneContent:SetWidth(split.paneWidth)
pane:SetScrollChild(split.paneContent)
end
return split
end
function Kit.Paint(row)
local atlas
if row.isSelected() then
atlas = "Options_List_Active"
elseif row.over then
atlas = "Options_List_Hover"
end
if atlas and hasAtlas(atlas) then
row.highlight:SetAtlas(atlas)
row.highlight:Show()
else
row.highlight:Hide()
end
end
function Kit.Hover(row, over)
row.over = over
Kit.Paint(row)
end
function Kit.NewListButton(list, isSelected)
local row = CreateFrame("Button", nil, list)
row:SetSize(list:GetWidth(), LIST_ROW)
row.isSelected = isSelected
row.highlight = row:CreateTexture(nil, "BACKGROUND")
row.highlight:SetAllPoints()
row:SetScript("OnEnter", function() Kit.Hover(row, true) end)
row:SetScript("OnLeave", function() Kit.Hover(row, false) end)
return row
end
function Kit.NewEmptyRow(list, width)
local empty = CreateFrame("Frame", nil, list)
empty:SetSize(width, 40)
empty.text = empty:CreateFontString(nil, "OVERLAY", "GameFontDisable")
empty.text:SetPoint("TOPLEFT", 2, -4)
empty.text:SetWidth(width - 4)
empty.text:SetJustifyH("LEFT")
return empty
end
function Kit.AddSearchBox(frame, anchor, instructions, onChange)
if not hasTemplate("SearchBoxTemplate") then
return
end
local box = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
box:SetSize(200, 20)
if anchor then
box:SetPoint("RIGHT", anchor, "LEFT", -12, 0)
else
box:SetPoint("TOPRIGHT", -12, -19)
end
box:SetAutoFocus(false)
if box.Instructions then
box.Instructions:SetText(instructions)
end
box:HookScript("OnTextChanged", function(self)
onChange(strtrim(self:GetText()))
end)
return box
end
