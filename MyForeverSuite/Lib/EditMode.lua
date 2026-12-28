local _, ns = ...
local pairs, ipairs, type, pcall, setmetatable = pairs, ipairs, type, pcall, setmetatable
local abs, min, max, ceil = math.abs, math.min, math.max, math.ceil
local format = string.format
local CreateFrame, UIParent = CreateFrame, UIParent
local GetCursorPosition, Screenshot, wipe = GetCursorPosition, Screenshot, wipe
local InCombatLockdown = InCombatLockdown
local L = ns.L
local call = ns.Call
local EditMode = {}
ns.EditMode = EditMode
local SNAP = 10
local GOLD = { NORMAL_FONT_COLOR:GetRGB() }
local registered = {}
local unregistered = setmetatable({}, { __mode = "k" })
local selected
-- The suite's own Layout Mode. It never hooks or opens Blizzard's Edit Mode: the two are
-- separate, so moving the suite's frames can't taint or disturb the game's own layout.
local active = false
function EditMode.IsActive()
return active
end
-- Blizzard's Edit Mode, for the modules that must give the game's frames back while it's open.
function EditMode.BlizzardActive()
local manager = _G.EditModeManagerFrame
if not manager then
return false
end
if type(manager.IsEditModeActive) == "function" then
return manager:IsEditModeActive() and true or false
end
return manager:IsShown() and true or false
end
local GRID = 32
local function prefs()
local db = ns.db
if type(db) ~= "table" then
return { snap = true, grid = false }
end
if type(db.layoutMode) ~= "table" then
db.layoutMode = { snap = true, grid = false }
end
return db.layoutMode
end
EditMode.Prefs = prefs
local function clamp(center, length, size)
return max(length / 2, min(size - length / 2, center))
end
function EditMode.Place(frame, x, y)
local scale = frame:GetScale()
local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
local width, height = UIParent:GetWidth(), UIParent:GetHeight()
x = clamp(x + width / 2, frame:GetWidth() * ratio, width) - width / 2
y = clamp(y + height / 2, frame:GetHeight() * ratio, height) - height / 2
frame:ClearAllPoints()
frame:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
end
local function box(frame)
local cx, cy = frame:GetCenter()
if not cx then
return
end
local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
return cx * ratio, cy * ratio, frame:GetWidth() * ratio, frame:GetHeight() * ratio
end
local function moveTo(frame, info, cx, cy)
local ux, uy = UIParent:GetCenter()
local x, y = cx - ux, cy - uy
EditMode.Place(frame, x, y)
info.onMove(x, y)
end
local guides
local function guide(index)
guides = guides or {}
if not guides[index] then
local line = UIParent:CreateTexture(nil, "OVERLAY")
line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.8)
line:SetDrawLayer("OVERLAY", 7)
line:Hide()
guides[index] = line
end
return guides[index]
end
local function hideGuides()
if guides then
for _, line in pairs(guides) do
line:Hide()
end
end
end
local function lines(frame, axis)
local size = axis == 1 and UIParent:GetWidth() or UIParent:GetHeight()
local list = { 0, size / 2, size }
if prefs().grid then
for offset = GRID, size / 2, GRID do
list[#list + 1] = size / 2 - offset
list[#list + 1] = size / 2 + offset
end
end
for other in pairs(registered) do
if other ~= frame and other:IsShown() then
local cx, cy, w, h = box(other)
if cx then
local center, length = axis == 1 and cx or cy, axis == 1 and w or h
list[#list + 1] = center - length / 2
list[#list + 1] = center
list[#list + 1] = center + length / 2
end
end
end
return list
end
local function snap(frame, center, length, axis)
if not prefs().snap then
return center
end
local best, bestLine
for _, line in pairs(lines(frame, axis)) do
for _, edge in pairs({ -length / 2, 0, length / 2 }) do
local off = line - (center + edge)
if abs(off) <= SNAP and (not best or abs(off) < abs(best)) then
best, bestLine = off, line
end
end
end
if best then
return center + best, bestLine
end
return center
end
local function showGuides(vertical, horizontal)
if vertical then
local line = guide(1)
line:ClearAllPoints()
line:SetPoint("TOP", UIParent, "BOTTOMLEFT", vertical, UIParent:GetHeight())
line:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", vertical, 0)
line:SetWidth(2)
line:Show()
elseif guides and guides[1] then
guides[1]:Hide()
end
if horizontal then
local line = guide(2)
line:ClearAllPoints()
line:SetPoint("LEFT", UIParent, "BOTTOMLEFT", 0, horizontal)
line:SetPoint("RIGHT", UIParent, "BOTTOMRIGHT", 0, horizontal)
line:SetHeight(2)
line:Show()
elseif guides and guides[2] then
guides[2]:Hide()
end
end
local function dragUpdate(selection)
local frame = selection:GetParent()
local info = registered[frame]
if not info or not info.grab then
return
end
local mx, my = GetCursorPosition()
local ratio = UIParent:GetEffectiveScale()
local _, _, width, height = box(frame)
if not width then
return
end
local cx, vertical = snap(frame, mx / ratio + info.grab[1], width, 1)
local cy, horizontal = snap(frame, my / ratio + info.grab[2], height, 2)
cx = clamp(cx, width, UIParent:GetWidth())
cy = clamp(cy, height, UIParent:GetHeight())
moveTo(frame, info, cx, cy)
showGuides(vertical, horizontal)
end
local function dragStart(frame, info)
local cx, cy = box(frame)
if not cx then
return
end
local mx, my = GetCursorPosition()
local ratio = UIParent:GetEffectiveScale()
info.grab = { cx - mx / ratio, cy - my / ratio }
info.selection:SetScript("OnUpdate", dragUpdate)
end
local function dragStop(frame, info)
info.grab = nil
info.selection:SetScript("OnUpdate", nil)
hideGuides()
EditMode.Refresh()
end
local KITS = { [false] = "editmode-actionbar-highlight", [true] = "editmode-actionbar-selected" }
local LAYOUT = {
TopRightCorner = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = 8, y = 8 },
TopLeftCorner = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = -8, y = 8 },
BottomLeftCorner = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = -8, y = -8 },
BottomRightCorner = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = 8, y = -8 },
TopEdge = { atlas = "_%s-NineSlice-EdgeTop" },
BottomEdge = { atlas = "_%s-NineSlice-EdgeBottom" },
LeftEdge = { atlas = "!%s-NineSlice-EdgeLeft" },
RightEdge = { atlas = "!%s-NineSlice-EdgeRight" },
Center = { layer = "BORDER", atlas = "%s-NineSlice-Center", x = -8, y = 8, x1 = 8, y1 = -8 },
}
local KIT_PARTS = { "Corner", "Center" }
local glow = 1
function EditMode.DimBox(container, alpha)
if type(container) ~= "table" then
return
end
for piece in pairs(LAYOUT) do
local texture = container[piece]
if type(texture) == "table" and texture.SetAlpha then
texture:SetAlpha(alpha)
end
end
end
local function hasKit(kit)
if not (NineSliceUtil and NineSliceUtil.ApplyLayout) then
return false
end
for _, part in pairs(KIT_PARTS) do
if not ns.Frames.HasAtlas(kit .. "-NineSlice-" .. part) then
return false
end
end
return true
end
local function showHint(selection, isSelected)
local hint = selection.hint
hint:SetText(isSelected and selection.info.label or L.EDITMODE_CLICK_TO_EDIT)
-- Small frames get the small font; what still doesn't fit ends in "..." (the hint spans the frame).
hint:SetFontObject("GameFontHighlightLarge")
local room, need = selection:GetWidth(), ns.Text.Width(hint)
if type(room) == "number" and type(need) == "number" and need > room - 4 then
hint:SetFontObject("GameFontHighlightSmall")
end
hint:SetShown(selection.hovered or isSelected or false)
end
local function look(selection, isSelected)
showHint(selection, isSelected)
local kit = KITS[isSelected]
if hasKit(kit) then
NineSliceUtil.ApplyLayout(selection, LAYOUT, kit)
selection.tint:Hide()
else
if isSelected then
selection.tint:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.3)
else
selection.tint:SetColorTexture(0.2, 0.5, 1, 0.3)
end
selection.tint:Show()
end
EditMode.DimBox(selection, glow)
selection.tint:SetAlpha(glow)
end
function EditMode.SetGlow(alpha)
glow = alpha
for _, info in pairs(registered) do
EditMode.DimBox(info.selection, alpha)
info.selection.tint:SetAlpha(alpha)
end
end
local pick, deselect, refreshDialog, updateToolbar
local function valueText(setting, value)
local fmt = setting.format
if type(fmt) == "function" then
return fmt(value)
end
return format(fmt or "%d", value)
end
local function addMenuSettings(root, info)
for _, setting in ipairs(info.settings or {}) do
if setting.kind == "checkbox" then
root:CreateCheckbox(setting.name, function() return setting.get() and true or false end,
function()
call(setting.set, not setting.get())
EditMode.Refresh()
end)
else
local sub = root:CreateButton(setting.name)
local function add(label, value)
sub:CreateRadio(label, function() return setting.get() == value end, function()
call(setting.set, value)
EditMode.Refresh()
end)
end
if setting.kind == "dropdown" then
for _, choice in ipairs(setting.choices) do
add(choice[2], choice[1])
end
else
for value = setting.min, setting.max, setting.step do
add(valueText(setting, value), value)
end
end
end
end
end
local function newSelection(frame, info)
local selection = CreateFrame("Frame", nil, frame)
selection:SetAllPoints(frame)
selection:SetFrameLevel(frame:GetFrameLevel() + 10)
selection:EnableMouse(true)
selection:RegisterForDrag("LeftButton")
selection.info = info
selection.hint = selection:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
selection.hint:SetPoint("LEFT", 2, 0)
selection.hint:SetPoint("RIGHT", -2, 0)
selection.hint:SetJustifyH("CENTER")
selection.hint:SetWordWrap(false)
selection.tint = selection:CreateTexture(nil, "BACKGROUND")
selection.tint:SetAllPoints()
selection.tint:Hide()
look(selection, false)
selection:SetScript("OnShow", function(self)
self.hovered = false
look(self, selected == frame)
end)
selection:SetScript("OnEnter", function(self)
self.hovered = true
showHint(self, selected == frame)
end)
selection:SetScript("OnLeave", function(self)
self.hovered = false
showHint(self, selected == frame)
end)
selection:SetScript("OnMouseDown", function(_, button)
if button == "LeftButton" then
pick(frame)
end
end)
selection:SetScript("OnMouseUp", function(self, button)
if button == "RightButton" and ns.Menus.Available() then
pick(frame)
ns.Menus.Open(self, function(_, root)
root:CreateTitle(info.label)
local scale = info.scale
if scale then
local sub = root:CreateButton(L.EDITMODE_SCALE)
for value = scale.min, scale.max, scale.step do
sub:CreateRadio(format(scale.format or "%d%%", value),
function() return scale.get() == value end,
function()
scale.set(value)
EditMode.Refresh()
end)
end
end
addMenuSettings(root, info)
if info.reset then
root:CreateButton(L.EDITMODE_RESET_POSITION, function() call(info.reset) end)
end
end)
end
end)
selection:SetScript("OnDragStart", function() pick(frame) dragStart(frame, info) end)
selection:SetScript("OnDragStop", function() dragStop(frame, info) end)
selection:Hide()
return selection
end
local dialog
local adjusting = false
local function adjust(set, value)
adjusting = true
call(set, value)
EditMode.Refresh()
adjusting = false
end
local downKeys = {}
local NUDGE = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }
local function nudge(key)
local frame = selected
local info = frame and registered[frame]
local step = NUDGE[key]
if not (info and step) then
return
end
local cx, cy, width, height = box(frame)
if not cx then
return
end
local amount = (downKeys.LSHIFT or downKeys.RSHIFT) and 10 or 1
moveTo(frame, info, clamp(cx + step[1] * amount, width, UIParent:GetWidth()),
clamp(cy + step[2] * amount, height, UIParent:GetHeight()))
end
local function newSlider(parent)
local ok, slider = pcall(CreateFrame, "Slider", nil, parent, "MinimalSliderWithSteppersTemplate")
if ok and slider and slider.Init and slider.RegisterCallback and MinimalSliderWithSteppersMixin then
return slider
end
end
local function newDialog()
local frame = ns.Frames.TemplateBox(UIParent, "DialogBorderTranslucentTemplate")
frame:SetFrameStrata("DIALOG")
frame:SetSize(380, 130)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:EnableKeyboard(true)
frame:SetScript("OnKeyDown", function(_, key)
downKeys[key] = true
if key == "PRINTSCREEN" then
Screenshot()
elseif key == "ESCAPE" then
deselect()
else
nudge(key)
end
end)
frame:SetScript("OnKeyUp", function(_, key)
downKeys[key] = nil
end)
frame:SetScript("OnHide", function()
wipe(downKeys)
end)
frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
frame.title:SetPoint("TOP", 0, -15)
frame.title:SetWidth(380 - 70)
frame.title:SetWordWrap(false)
local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 0, 0)
close:SetScript("OnClick", function() deselect() end)
frame.scaleLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
frame.scaleLabel:SetPoint("TOPLEFT", 20, -50)
frame.scaleLabel:SetText(L.EDITMODE_SCALE)
frame.slider = newSlider(frame)
if frame.slider then
frame.slider:SetWidth(200)
frame.slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged,
function(_, value)
local info = selected and registered[selected]
if info and info.scale and not frame.refreshing then
adjust(info.scale.set, value)
end
end, frame)
end
frame.reset = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
frame.reset:SetSize(200, 24)
frame.reset:SetText(L.EDITMODE_RESET_POSITION)
frame.reset:SetScript("OnClick", function()
local info = selected and registered[selected]
if info and info.reset then
call(info.reset)
end
end)
frame:Hide()
return frame
end
local settingRows = {}
local ROW_HEIGHT, ROW_STEP = 30, 36
local DIALOG_WIDTH, LABEL_COLUMN, MAX_LABEL_COLUMN = 380, 90, 200
local function sliderLabels(setting)
local formatter = CreateMinimalSliderFormatter and MinimalSliderWithSteppersMixin.Label
and CreateMinimalSliderFormatter(MinimalSliderWithSteppersMixin.Label.Right,
function(value) return valueText(setting, value) end)
return formatter and { [MinimalSliderWithSteppersMixin.Label.Right] = formatter } or nil
end
local function newSettingRow(setting)
local row = CreateFrame("Frame", nil, dialog)
row:SetSize(340, ROW_HEIGHT)
row.update = function() end
if setting.kind == "checkbox" then
local box = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
box:SetSize(28, 28)
box:SetPoint("LEFT", -4, 0)
local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
text:SetPoint("LEFT", box, "RIGHT", 2, 0)
text:SetPoint("RIGHT", row, "RIGHT", 0, 0)
text:SetJustifyH("LEFT")
text:SetWordWrap(false)
text:SetText(setting.name)
box:SetScript("OnClick", function(self)
adjust(setting.set, self:GetChecked() and true or false)
end)
row.update = function() box:SetChecked(setting.get() and true or false) end
return row
end
local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
label:SetPoint("LEFT")
label:SetJustifyH("LEFT")
label:SetWordWrap(false)
label:SetText(setting.name)
row.label = label
if setting.kind == "dropdown" then
local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, row, "WowStyle1DropdownTemplate")
if ok and dropdown and dropdown.SetupMenu then
dropdown:SetWidth(200)
row.control = dropdown
ns.Menus.SetupDropdown(dropdown, function(_, root)
for _, choice in ipairs(setting.choices) do
root:CreateRadio(choice[2], function() return setting.get() == choice[1] end, function()
adjust(setting.set, choice[1])
end)
end
end)
row.update = function() dropdown:GenerateMenu() end
end
return row
end
local slider = newSlider(row)
if slider then
slider:SetWidth(200)
row.control = slider
slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
if not dialog.refreshing then
adjust(setting.set, value)
end
end, row)
row.update = function()
if adjusting then
return
end
slider:Init(setting.get(), setting.min, setting.max, (setting.max - setting.min) / setting.step,
sliderLabels(setting))
end
end
return row
end
function refreshDialog()
local frame = selected
local info = frame and registered[frame]
if not info then
if dialog then
dialog:Hide()
end
return
end
dialog = dialog or newDialog()
dialog.title:SetText(info.label)
-- Controls start where the widest label of this dialog ends (at least 90, at most 200 in);
-- the dialog widens to match, so long labels ("Background Opacity") never sit under a control.
local labels = {}
if info.scale and dialog.slider then
labels[#labels + 1] = dialog.scaleLabel
end
if info.settings then
info.rows = info.rows or {}
for i, setting in ipairs(info.settings) do
local row = info.rows[i]
if not row then
row = newSettingRow(setting)
info.rows[i] = row
settingRows[#settingRows + 1] = row
end
if row.label then
labels[#labels + 1] = row.label
end
end
end
local column = LABEL_COLUMN
for _, label in ipairs(labels) do
label:SetWidth(0)
local need = ns.Text.Width(label)
if type(need) == "number" then
column = max(column, min(MAX_LABEL_COLUMN, ceil(need) + 8))
end
end
dialog:SetWidth(DIALOG_WIDTH + column - LABEL_COLUMN)
dialog.title:SetWidth(DIALOG_WIDTH + column - LABEL_COLUMN - 70)
dialog.scaleLabel:SetWidth(column - 4)
if dialog.slider then
dialog.slider:ClearAllPoints()
dialog.slider:SetPoint("LEFT", dialog.scaleLabel, "LEFT", column, 0)
end
for _, row in ipairs(info.rows or {}) do
row:SetWidth(340 + column - LABEL_COLUMN)
if row.label then
row.label:SetWidth(column - 4)
end
if row.control then
row.control:ClearAllPoints()
row.control:SetPoint("LEFT", row.label, "LEFT", column, 0)
end
end
local height = 50
local scale = info.scale
local showSlider = scale and dialog.slider
dialog.scaleLabel:SetShown(showSlider and true or false)
if dialog.slider then
dialog.slider:SetShown(showSlider and true or false)
end
if showSlider and adjusting then
height = height + 40
elseif showSlider then
dialog.refreshing = true
local steps = (scale.max - scale.min) / scale.step
local formatter = CreateMinimalSliderFormatter and MinimalSliderWithSteppersMixin.Label
and CreateMinimalSliderFormatter(MinimalSliderWithSteppersMixin.Label.Right,
function(value) return format(scale.format or "%d%%", value) end)
dialog.slider:Init(scale.get(), scale.min, scale.max, steps,
formatter and { [MinimalSliderWithSteppersMixin.Label.Right] = formatter } or nil)
dialog.refreshing = false
height = height + 40
end
local mine = {}
for _, row in ipairs(info.rows or {}) do
mine[row] = true
end
for _, row in ipairs(settingRows) do
if not mine[row] then
row:Hide()
end
end
if info.settings then
info.rows = info.rows or {}
dialog.refreshing = true
for i, setting in ipairs(info.settings) do
local row = info.rows[i]
if not row then
row = newSettingRow(setting)
info.rows[i] = row
settingRows[#settingRows + 1] = row
end
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 20, -(height - 8))
call(row.update)
row:Show()
height = height + ROW_STEP
end
dialog.refreshing = false
end
dialog.reset:SetShown(info.reset ~= nil)
if info.reset then
dialog.reset:ClearAllPoints()
dialog.reset:SetPoint("TOP", 0, -height)
height = height + 34
end
dialog:SetHeight(height + 20)
if adjusting and dialog:IsShown() then
return
end
local cx, cy, width, tall = box(frame)
dialog:ClearAllPoints()
if cx then
local left = cx - width / 2
local right = UIParent:GetWidth() - (cx + width / 2)
if left >= dialog:GetWidth() + 10 or right >= dialog:GetWidth() + 10 then
if right >= left then
dialog:SetPoint("LEFT", UIParent, "BOTTOMLEFT", cx + width / 2 + 10, cy)
else
dialog:SetPoint("RIGHT", UIParent, "BOTTOMLEFT", cx - width / 2 - 10, cy)
end
elseif cy > UIParent:GetHeight() / 2 then
dialog:SetPoint("TOP", UIParent, "BOTTOMLEFT", cx, cy - tall / 2 - 10)
else
dialog:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", cx, cy + tall / 2 + 10)
end
else
dialog:SetPoint("CENTER")
end
dialog:Show()
end
function EditMode.Refresh()
if selected then
refreshDialog()
end
end
function deselect()
if selected then
local info = registered[selected]
selected = nil
if info then
info.selection:SetScript("OnUpdate", nil)
look(info.selection, false)
end
end
hideGuides()
refreshDialog()
updateToolbar()
end
function pick(frame)
if selected == frame then
return
end
deselect()
local info = registered[frame]
if not info then
return
end
selected = frame
look(info.selection, true)
refreshDialog()
updateToolbar()
end
local OVER_WINDOW = { DIALOG = true, FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true }
local function layer(frame, info, active)
if active then
local strata = frame:GetFrameStrata()
if OVER_WINDOW[strata] then
info.strata = strata
frame:SetFrameStrata("MEDIUM")
end
elseif info.strata then
frame:SetFrameStrata(info.strata)
info.strata = nil
end
end
local function setActive(on)
if not on then
deselect()
end
active = on
for frame, info in pairs(registered) do
layer(frame, info, on)
info.selection:SetShown(on)
if info.onChange then
call(info.onChange, on)
end
end
end
local gridFrame
local function showGrid(on)
if not on then
if gridFrame then
gridFrame:Hide()
end
return
end
if not gridFrame then
gridFrame = CreateFrame("Frame", nil, UIParent)
gridFrame:SetAllPoints(UIParent)
gridFrame:SetFrameStrata("BACKGROUND")
gridFrame.lines = {}
end
for _, line in ipairs(gridFrame.lines) do
line:Hide()
end
local width, height = UIParent:GetWidth(), UIParent:GetHeight()
local used = 0
local function add(vertical, at, center)
used = used + 1
local line = gridFrame.lines[used]
if not line then
line = gridFrame:CreateTexture(nil, "BACKGROUND")
gridFrame.lines[used] = line
end
if center then
line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.45)
else
line:SetColorTexture(1, 1, 1, 0.12)
end
line:ClearAllPoints()
if vertical then
line:SetPoint("TOP", gridFrame, "TOPLEFT", at, 0)
line:SetPoint("BOTTOM", gridFrame, "BOTTOMLEFT", at, 0)
line:SetWidth(1)
else
line:SetPoint("LEFT", gridFrame, "BOTTOMLEFT", 0, at)
line:SetPoint("RIGHT", gridFrame, "BOTTOMRIGHT", 0, at)
line:SetHeight(1)
end
line:Show()
end
add(true, width / 2, true)
add(false, height / 2, true)
for offset = GRID, width / 2, GRID do
add(true, width / 2 - offset)
add(true, width / 2 + offset)
end
for offset = GRID, height / 2, GRID do
add(false, height / 2 - offset)
add(false, height / 2 + offset)
end
gridFrame:Show()
end
-- The Layout Mode window: every frame the suite lets you move, plus snapping, the grid, reset and done.
local toolbar
local TOOLBAR_WIDTH, ROW = 260, 20
local function sortedFrames()
local list = {}
for frame, info in pairs(registered) do
list[#list + 1] = { frame = frame, info = info }
end
table.sort(list, function(a, b)
return tostring(a.info.label) < tostring(b.info.label)
end)
return list
end
local function newCheck(parent, text, key, after)
local box = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
box:SetSize(26, 26)
local label = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
label:SetPoint("LEFT", box, "RIGHT", 2, 0)
label:SetText(text)
box:SetScript("OnClick", function(self)
prefs()[key] = self:GetChecked() and true or false
if after then
after()
end
end)
box.key = key
return box
end
local function newToolbar()
local frame = ns.Frames.TemplateBox(UIParent, "DialogBorderTranslucentTemplate")
frame:SetFrameStrata("DIALOG")
frame:SetWidth(TOOLBAR_WIDTH)
frame:SetPoint("TOP", UIParent, "TOP", 0, -60)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:EnableKeyboard(true)
frame:SetScript("OnKeyDown", function(self, key)
local escape = key == "ESCAPE"
if not InCombatLockdown() and self.SetPropagateKeyboardInput then
self:SetPropagateKeyboardInput(not escape)
end
if escape then
if selected then
deselect()
else
EditMode.Exit()
end
end
end)
frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
frame.title:SetPoint("TOP", 0, -16)
frame.title:SetText(L.LAYOUT_TITLE)
frame.hint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
frame.hint:SetPoint("TOP", frame.title, "BOTTOM", 0, -4)
frame.hint:SetWidth(TOOLBAR_WIDTH - 40)
frame.hint:SetText(L.LAYOUT_HINT)
local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 0, 0)
close:SetScript("OnClick", function() EditMode.Exit() end)
frame.rows = {}
frame.empty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
frame.empty:SetText(L.LAYOUT_EMPTY)
frame.snap = newCheck(frame, L.LAYOUT_SNAP, "snap")
frame.grid = newCheck(frame, L.LAYOUT_GRID, "grid", function() showGrid(prefs().grid) end)
frame.reset = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
frame.reset:SetSize(110, 22)
frame.reset:SetText(L.LAYOUT_RESET_ALL)
frame.reset:SetScript("OnClick", function()
ns.Confirm("LAYOUT_RESET_ALL", L.LAYOUT_RESET_ALL_CONFIRM, function()
for _, entry in ipairs(sortedFrames()) do
if entry.info.reset then
call(entry.info.reset)
end
end
EditMode.Refresh()
end)
end)
frame.done = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
frame.done:SetSize(110, 22)
frame.done:SetText(DONE or L.LAYOUT_DONE)
frame.done:SetScript("OnClick", function() EditMode.Exit() end)
frame:Hide()
return frame
end
local function toolbarRow(index)
local row = toolbar.rows[index]
if row then
return row
end
row = CreateFrame("Button", nil, toolbar)
row:SetSize(TOOLBAR_WIDTH - 40, ROW)
row.highlight = row:CreateTexture(nil, "BACKGROUND")
row.highlight:SetAllPoints()
row.highlight:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.25)
row.hover = row:CreateTexture(nil, "BACKGROUND")
row.hover:SetAllPoints()
row.hover:SetColorTexture(1, 1, 1, 0.08)
row.hover:Hide()
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
row.text:SetPoint("LEFT", 6, 0)
row.text:SetPoint("RIGHT", -6, 0)
row.text:SetJustifyH("LEFT")
row:SetScript("OnEnter", function(self) self.hover:Show() end)
row:SetScript("OnLeave", function(self) self.hover:Hide() end)
row:SetScript("OnClick", function(self)
if self.frame then
pick(self.frame)
end
end)
toolbar.rows[index] = row
return row
end
function updateToolbar()
if not (toolbar and active) then
return
end
local y = -56
local list = sortedFrames()
for i, entry in ipairs(list) do
local row = toolbarRow(i)
row.frame = entry.frame
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 20, y)
local shown = entry.frame:IsShown()
row.text:SetText(shown and entry.info.label or format("|cff808080%s|r", tostring(entry.info.label)))
row.highlight:SetShown(selected == entry.frame)
row:Show()
y = y - ROW
end
for i = #list + 1, #toolbar.rows do
toolbar.rows[i]:Hide()
toolbar.rows[i].frame = nil
end
toolbar.empty:SetShown(#list == 0)
if #list == 0 then
toolbar.empty:ClearAllPoints()
toolbar.empty:SetPoint("TOP", 0, y - 4)
y = y - ROW - 4
end
y = y - 8
toolbar.snap:ClearAllPoints()
toolbar.snap:SetPoint("TOPLEFT", 18, y)
toolbar.grid:ClearAllPoints()
toolbar.grid:SetPoint("TOPLEFT", TOOLBAR_WIDTH / 2, y)
toolbar.snap:SetChecked(prefs().snap and true or false)
toolbar.grid:SetChecked(prefs().grid and true or false)
y = y - 32
toolbar.reset:ClearAllPoints()
toolbar.reset:SetPoint("TOPLEFT", 18, y)
toolbar.done:ClearAllPoints()
toolbar.done:SetPoint("TOPRIGHT", -18, y)
toolbar:SetHeight(-y + 40)
end
local function onCombat()
if active then
EditMode.Exit()
ns.Print(L.LAYOUT_LEFT_FOR_COMBAT)
end
end
local waitingForSettings, settingsHooked = false, false
function EditMode.Enter()
if active then
return true
end
if InCombatLockdown() then
ns.Print(L.LAYOUT_NOT_IN_COMBAT)
return false
end
if EditMode.BlizzardActive() then
ns.Print(L.LAYOUT_LEAVE_EDIT_MODE)
return false
end
local settings = _G.SettingsPanel
if settings and settings:IsShown() then
-- Hiding Blizzard's settings straight from addon code taints them. HideUIPanel hands a panel
-- the game manages to its secure panel manager, which closes it in the game's own code: then
-- Layout Mode starts once it's closed. A settings window the manager doesn't know is left for
-- you to close.
if not settingsHooked then
settingsHooked = true
settings:HookScript("OnHide", function()
if waitingForSettings then
waitingForSettings = false
EditMode.Enter()
end
end)
end
waitingForSettings = true
local windows = _G.UIPanelWindows
local managed = settings:GetAttribute("UIPanelLayout-defined") or (type(windows) == "table" and windows.SettingsPanel)
local hide = _G.HideUIPanel
if managed and hide then
hide(settings)
if not settings:IsShown() then
return active
end
end
ns.Print(L.LAYOUT_AFTER_SETTINGS)
return false
end
toolbar = toolbar or newToolbar()
setActive(true)
showGrid(prefs().grid)
ns.On("PLAYER_REGEN_DISABLED", onCombat)
toolbar:Show()
updateToolbar()
return true
end
function EditMode.Exit()
waitingForSettings = false
if not active then
return
end
setActive(false)
showGrid(false)
hideGuides()
ns.Off("PLAYER_REGEN_DISABLED", onCombat)
if toolbar then
toolbar:Hide()
end
end
function EditMode.Toolbar()
return toolbar
end
function EditMode.Toggle()
if active then
EditMode.Exit()
else
EditMode.Enter()
end
end
_G.BINDING_NAME_MYFOREVERSUITE_LAYOUT = L.LAYOUT_BINDING
function MyForeverSuite_ToggleLayout()
EditMode.Toggle()
end
if ns.AddCommand then
ns.AddCommand("layout", "", L.SLASH_LAYOUT, function() EditMode.Toggle() end)
end
function EditMode.Register(frame, label, onMove, options)
options = options or {}
local wasRegistered = registered[frame] ~= nil
local info = registered[frame] or unregistered[frame] or {}
info.label, info.onMove, info.onChange = label, onMove, options.onChange
info.scale, info.reset = options.scale, options.reset
if info.settings ~= options.settings then
info.settings, info.rows = options.settings, nil
end
if wasRegistered then
return
end
unregistered[frame] = nil
frame:SetClampedToScreen(true)
info.selection = info.selection or newSelection(frame, info)
registered[frame] = info
updateToolbar()
if active then
layer(frame, info, true)
info.selection:Show()
if info.onChange then
call(info.onChange, true)
end
end
end
local moduleSettings = setmetatable({}, { __mode = "k" })
local function settingsOf(module)
if moduleSettings[module] then
return moduleSettings[module]
end
local list = {}
for _, option in ipairs(module.options or {}) do
if option.editMode then
local key = option.key
list[#list + 1] = {
name = option.name,
kind = option.choices and "dropdown" or option.min and "slider" or "checkbox",
choices = option.choices,
min = option.min, max = option.max, step = option.step, format = option.format,
get = function() return module.db[key] end,
set = function(value) ns.SetOption(module.name, key, value) end,
}
end
end
moduleSettings[module] = #list > 0 and list or false
return moduleSettings[module]
end
function EditMode.RegisterModule(module, frame, label, apply, onChange)
EditMode.Register(frame, label, function(x, y)
module.db.x, module.db.y = x, y
end, {
onChange = onChange,
settings = settingsOf(module) or nil,
reset = function()
module.db.x, module.db.y = nil, nil
apply()
end,
scale = {
min = 50, max = 200, step = 10, format = "%d%%",
get = function() return module.db.scale end,
set = function(value)
module.db.scale = value
apply()
end,
},
})
end
function EditMode.Unregister(frame)
local info = registered[frame]
if not info then
return
end
if selected == frame then
deselect()
end
registered[frame] = nil
unregistered[frame] = info
updateToolbar()
layer(frame, info, false)
info.selection:Hide()
if info.onChange then
call(info.onChange, false)
end
end
function EditMode.Layouts()
local list = {}
local C, presets = _G.C_EditMode, _G.EditModePresetLayoutManager
if not (C and C.GetLayouts and presets and presets.GetCopyOfPresetLayouts) then
return list, nil
end
local preset = presets:GetCopyOfPresetLayouts()
local saved = C.GetLayouts()
if not (type(preset) == "table" and type(saved) == "table" and type(saved.layouts) == "table") then
return list, nil
end
local styles = _G.Enum and _G.Enum.InputDeviceInterfaceType
local function add(layouts)
for _, layout in ipairs(layouts) do
local name = layout.layoutName
if type(name) == "string" then
local index = #list + 1
list[index] = {
key = format("%s:%s", tostring(layout.layoutType), name), name = name, index = index,
gamepad = styles ~= nil and styles.Gamepad ~= nil and layout.interfaceStyle == styles.Gamepad,
}
else
list[#list + 1] = { index = #list + 1 }
end
end
end
add(preset)
add(saved.layouts)
local active = list[saved.activeLayout]
return list, active and active.key
end
local function savedLayouts()
local C, presets = _G.C_EditMode, _G.EditModePresetLayoutManager
if not (C and C.GetLayouts and presets and presets.GetCopyOfPresetLayouts) then
return nil
end
local saved, preset = C.GetLayouts(), presets:GetCopyOfPresetLayouts()
if not (type(saved) == "table" and type(saved.layouts) == "table" and type(preset) == "table"
and type(saved.activeLayout) == "number") then
return nil
end
return saved, preset, saved.layouts[saved.activeLayout - #preset]
end
function EditMode.OwnLayout()
local saved, _, layout = savedLayouts()
if not saved then
return nil
end
return layout ~= nil
end
function EditMode.SaveSettings(system, values)
local C = _G.C_EditMode
local saved, preset, layout = savedLayouts()
if not (saved and C.SaveLayouts and C.SetActiveLayout) then
return nil
end
if InCombatLockdown() or EditMode.BlizzardActive() or not layout then
return false
end
local entry
for _, candidate in ipairs(type(layout.systems) == "table" and layout.systems or {}) do
if candidate.system == system then
entry = candidate
break
end
end
if not (entry and type(entry.settings) == "table") then
return nil
end
local wanted, written = 0, 0
for _ in pairs(values) do
wanted = wanted + 1
end
for _, setting in ipairs(entry.settings) do
local value = values[setting.setting]
if value ~= nil then
setting.value = value
written = written + 1
end
end
if written < wanted then
return nil
end
local all = preset
for _, own in ipairs(saved.layouts) do
all[#all + 1] = own
end
saved.layouts = all
C.SaveLayouts(saved)
C.SetActiveLayout(saved.activeLayout)
return true
end
function EditMode.SetLayout(key)
local layouts, active = EditMode.Layouts()
if active == key then
return true
end
local found
for _, layout in ipairs(layouts) do
if layout.key == key then
found = layout
break
end
end
if not found then
return nil
end
local now = not InCombatLockdown()
ns.AfterCombat(function()
local list, current = EditMode.Layouts()
for _, layout in ipairs(list) do
if layout.key == key and current ~= key then
_G.C_EditMode.SetActiveLayout(layout.index)
break
end
end
end)
return now
end
