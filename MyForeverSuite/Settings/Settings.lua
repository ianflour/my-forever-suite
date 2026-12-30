local _, ns = ...
local ipairs, pairs, next, format, type, sort = ipairs, pairs, next, string.format, type, table.sort
local strlower, concat = string.lower, table.concat
local min, max, abs, pcall, tostring = math.min, math.max, math.abs, pcall, tostring
local InCombatLockdown, CreateFrame = InCombatLockdown, CreateFrame
local wipe = wipe
local C_Timer = C_Timer
local L = ns.L
local hasTemplate = ns.Frames.HasTemplate
local Kit = ns.SettingsKit
local showTooltip, addTooltip = Kit.ShowTooltip, Kit.AddTooltip
local newCheckbox, newButton = Kit.NewCheckbox, Kit.NewButton
local newStack, addEntry, layoutStack = Kit.NewStack, Kit.AddEntry, Kit.Layout
local newSplit, paint, hover = Kit.NewSplit, Kit.Paint, Kit.Hover
local newListButton, newEmptyRow, addSearchBox = Kit.NewListButton, Kit.NewEmptyRow, Kit.AddSearchBox
local S = {}
ns.SettingsUI = S
local modulesCategory
local pages = {}
local pageOrder = {}
local aboutCategory
local pagesBefore = {}
local pagesAfter = {}
-- Opening Blizzard's Settings window from addon code leaves its "where to go back to" state
-- tainted. Closing it then reopens Edit Mode or the game menu in that taint, and Edit Mode stays
-- broken for the rest of the session (its own state gets written tainted). So it's only opened
-- when neither is showing, and through C_SettingsUtil where the client has it.
local function blocker()
if ns.EditMode and ns.EditMode.BlizzardActive() then
return L.SETTINGS_LEAVE_EDIT_MODE
end
local menu = _G.GameMenuFrame
if menu and menu:IsShown() then
return L.SETTINGS_CLOSE_GAME_MENU
end
end
function ns.OpenSettingsCategory(id)
if not id then
return false
end
local why = blocker()
if why then
ns.Print(why)
return false
end
if InCombatLockdown() then
ns.Print(L.SETTINGS_AFTER_COMBAT)
end
ns.Chat.QuietRefusals()
ns.AfterCombat(function()
local later = blocker()
if later then
ns.Print(later)
elseif C_SettingsUtil and C_SettingsUtil.OpenSettingsPanel then
C_SettingsUtil.OpenSettingsPanel(id)
elseif Settings.OpenToCategory then
Settings.OpenToCategory(id)
end
end)
return true
end
local function open(category)
if not (category and Settings.OpenToCategory and category.GetID) then
return false
end
return ns.OpenSettingsCategory(category:GetID())
end
local function canvasFrame(build)
local frame = CreateFrame("Frame")
frame:Hide()
local built = false
frame:SetScript("OnShow", function(self)
if not built then
built = true
build(self)
end
end)
return frame
end
local function addCanvasPage(category, name, build)
return Settings.RegisterCanvasLayoutSubcategory(category, canvasFrame(build), name)
end
local function pageShown(name)
local module = ns.modules[name]
return module.alwaysOn or module.enabled
end
local function updatePage(name)
local list = pages[name] and modulesCategory.GetSubcategories and modulesCategory:GetSubcategories()
if not list then
return
end
local want = {}
for _, page in ipairs(pagesBefore) do
want[#want + 1] = page
end
for _, other in ipairs(pageOrder) do
if pageShown(other) then
want[#want + 1] = pages[other]
end
end
for _, page in ipairs(pagesAfter) do
want[#want + 1] = page
end
local same = #list == #want
for i = 1, #want do
same = same and list[i] == want[i]
end
if same then
return
end
for i = #list, 1, -1 do
list[i] = nil
end
for i, page in ipairs(want) do
list[i] = page
end
end
local function askDefaults()
local Profiles = ns.Profiles
local text = L.DEFAULTS_ASK
if Profiles.Count() > 1 then
text = format(L.DEFAULTS_ASK_PROFILE, Profiles.Name(Profiles.Current()))
end
local buttons = ns.Presets.Buttons(2, ns.UsePreset)
buttons[#buttons + 1] = { text = L.DEFAULTS_RECOMMENDED, fn = function() ns.ApplyPreset() end }
ns.ConfirmButtons("DEFAULTS_CHOICE", text, buttons)
end
local newRows = {}
local newOrder
local selected
local viewing
local refreshAll
local function canLabel()
return hasTemplate("NewFeatureLabelTemplate")
end
-- The version to compare "new" marks with. A development copy has none, so it takes the newest
-- version any module or option was added or changed in: nothing counts as unreleased then.
local devVersion
local function lastRelease()
if not ns.dev then
return ns.version or "0"
end
if not devVersion then
local best, Text = "0", ns.Text
local function consider(v)
if type(v) == "string" and v:match("^%d") and Text.NewerVersion(v, best) then
best = v
end
end
for _, module in pairs(ns.modules) do
consider(module.added)
consider(module.changed)
for _, option in ipairs(type(module.options) == "table" and module.options or {}) do
if type(option) == "table" then
consider(option.added)
consider(option.changed)
end
end
end
devVersion = best
end
return devVersion
end
local function unreleased(version)
return type(version) == "string" and ns.Text.NewerVersion(version, lastRelease()) and true
or false
end
local function since(version, name)
local Text = ns.Text
if type(version) ~= "string" then
return false
end
if unreleased(version) then
return true
end
local seenIn = ns.db.seenVersion
local module = ns.db.seenModules[name]
if type(module) == "string" and Text.NewerVersion(module, seenIn) then
seenIn = module
end
return Text.NewerVersion(version, seenIn) and not Text.NewerVersion(version, lastRelease())
and true or false
end
local TAG_GAP = 6
local TAG_PADDING = 8
local function newLabel(parent, text, room, after)
local label
return function(shown)
if shown and not label and canLabel() then
label = CreateFrame("Frame", nil, parent, "NewFeatureLabelTemplate")
end
local tag = 0
if shown and label and label.Label then
tag = ns.Text.Width(label.Label)
elseif shown then
tag = 26
end
local full = ns.Text.Width(text)
local beside = shown and after
local inline = shown and not beside
text:SetWidth(min(full + 2, room - (inline and tag + TAG_PADDING or 0)))
if label then
label:ClearAllPoints()
if beside then
label:SetPoint("CENTER", after, "RIGHT", TAG_GAP + tag / 2, 0)
else
local width = min(full, text:GetWidth())
label:SetPoint("CENTER", text, "LEFT", width + TAG_GAP + tag / 2, 0)
end
label:SetShown(shown and true or false)
end
return inline and TAG_GAP + tag or 0
end
end
S.newLabel = newLabel
local function newMark(parent, text, room, key, other, after)
local show = newLabel(parent, text, room, after)
return function()
show(newRows[key] or (other and newRows[other]))
end
end
local function markNew()
wipe(newRows)
local unseen
local function mark(key, module, version, name)
if since(version, name) then
newRows[key] = true
if module then
newRows[module] = true
end
unseen = unseen or not unreleased(version)
return true
end
end
for _, name in ipairs(newOrder or {}) do
local module = ns.modules[name]
if not mark(name, nil, module.added, name) and not ns.Packs.IsStub(module) then
for _, option in ipairs(module.options or {}) do
if not option.debug and not option.editMode and not mark(option, module, option.added, name) then
mark(option, module, option.changed, name)
end
end
end
end
if not unseen and newOrder then
if ns.Text.NewerVersion(lastRelease(), ns.db.seenVersion) then
ns.db.seenVersion = lastRelease()
end
wipe(ns.db.seenModules)
end
end
local function moveOn(name)
local left = viewing
viewing = name
local module = left and left ~= name and ns.modules[left]
if module and (newRows[left] or newRows[module]) then
ns.db.seenModules[left] = lastRelease()
markNew()
refreshAll()
end
end
local function onModulesPage()
return SettingsPanel:IsShown() and SettingsPanel:GetCurrentCategory() == modulesCategory
end
local function updateSeen()
moveOn(onModulesPage() and selected or nil)
end
local function trackNew(order)
if not (SettingsPanel and SettingsPanel.GetCurrentCategory and EventRegistry
and EventRegistry.RegisterCallback and canLabel()) then
return
end
newOrder = order
markNew()
EventRegistry:RegisterCallback("Settings.CategoryChanged", updateSeen, newRows)
SettingsPanel:HookScript("OnShow", updateSeen)
SettingsPanel:HookScript("OnHide", updateSeen)
end
local function sliderText(option, value)
if type(option.format) == "function" then
return option.format(value)
end
return format(option.format or "%s", value)
end
local function sliderOptions(option)
local options = Settings.CreateSliderOptions(option.min, option.max, option.step or 1)
if MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
return sliderText(option, value)
end)
end
return options
end
local function actionFn(module, action, i)
if not action.confirm then
return action.fn
end
local key = action.key or format("%s_ACTION%d", module.name:upper(), i)
return function()
ns.Confirm(key, action.confirm, action.fn)
end
end
S.actionFn = actionFn
local CATEGORIES = Kit.CATEGORIES
local CATEGORY_NAMES, CATEGORY_RANKS = Kit.CATEGORY_NAMES, Kit.CATEGORY_RANKS
local categoryOf = Kit.CategoryOf
local Groups = ns.SettingsGroups
S.CATEGORY_NAMES, S.CATEGORY_RANKS, S.categoryOf = CATEGORY_NAMES, CATEGORY_RANKS, categoryOf
local LIST_WIDTH = 186
local ROW_HEIGHT = 26
local INDENT = 10
local CONTROL_LEFT = 165
local DESCRIPTION_LINES = 10
local listed = {}
local searchText = {}
local headerText = {}
S.listed, S.searchText = listed, searchText
local filter, filterText
local words
-- Every word of the search must be somewhere in text, in any order.
local function hasAll(text, list)
for i = 1, #list do
if not text:find(list[i], 1, true) then
return false
end
end
return true
end
local newOnly
local blockedOnly
local Rivals = ns.Rivals
local page
local bound = {}
local refreshModule
local selectModule
local function isNew(name)
return (newRows[name] or newRows[ns.modules[name]]) and true or false
end
local function matches(name)
if blockedOnly and not Rivals.Blocked(name) then
return false
end
if newOnly and not isNew(name) then
return false
end
return not words or hasAll(searchText[name] or "", words)
end
-- Whether an option of module name is what the search is after: it has every word, or every
-- word the module's title, group and keywords don't already account for.
local function optionHit(name, text)
if not words then
return false
end
if hasAll(text, words) then
return true
end
local header = headerText[name] or ""
local rest = {}
for _, word in ipairs(words) do
if not header:find(word, 1, true) then
rest[#rest + 1] = word
end
end
return #rest > 0 and #rest < #words and hasAll(text, rest)
end
S.hasAll, S.optionHit = hasAll, optionHit
local function anyNew()
for _, name in ipairs(listed) do
if isNew(name) then
return true
end
end
return false
end
local function folded(group)
local folds = ns.db.foldedCategories
return type(folds) == "table" and folds[group] == true and not (filter or newOnly or blockedOnly)
end
local function setFolded(group, fold)
local folds = type(ns.db.foldedCategories) == "table" and ns.db.foldedCategories or {}
folds[group] = fold or nil
ns.db.foldedCategories = next(folds) and folds or nil
end
local function anyMatch(group)
for _, name in ipairs(listed) do
if (not group or categoryOf(ns.modules[name]) == group) and matches(name) then
return true
end
end
return false
end
-- Whether a module is on, without loading the pack of one that's off.
function S.isOn(name)
local module = ns.modules[name]
if not module or ns.Packs.IsStub(module) then
return false
end
-- A pack that loaded before the suite set it up: set it up now.
if not rawget(module, "db") and ns.Started() then
ns.InitModule(module)
end
return ns.ModuleOn(module)
end
local function bind(name, fn)
local list = bound[name]
if not list then
list = {}
bound[name] = list
end
list[#list + 1] = fn
fn()
end
local function addPageDefaults(frame)
local button = newButton(frame, SETTINGS_DEFAULTS or L.HOME_DEFAULTS, 96, askDefaults)
button:SetPoint("TOPRIGHT", -10, -18)
return button
end
S.addPageDefaults = addPageDefaults
local function setEnabled(name, on)
ns.SetEnabled(name, on)
ns.RefreshSetting(name)
end
local function setOption(module, option, value)
ns.SetOption(module.name, option.key, value)
ns.RefreshSetting(module.name)
end
local LOCK_ATLAS = ns.Frames.FirstAtlas("LFG-lock", "groupfinder-icon-lock", "QuestSharing-Padlock")
local LOCK_FILE = "Interface\\LFGFrame\\UI-LFG-ICON-LOCK"
local function newModuleCheck(parent, name, size)
local module = ns.modules[name]
local box = newCheckbox(parent, size, function(checked) setEnabled(name, checked) end)
if module.locked then
box:SetAlpha(0)
box:SetEnabled(false)
local lock = parent:CreateTexture(nil, "OVERLAY")
lock:SetSize(size * 0.75, size * 0.75)
lock:SetPoint("CENTER", box)
if LOCK_ATLAS then
lock:SetAtlas(LOCK_ATLAS)
else
lock:SetTexture(LOCK_FILE)
end
box:HookScript("OnEnter", function(self)
Kit.ShowTooltip(self, module.title or name, module.lockedText or L.SETTINGS_LOCKED)
end)
box:HookScript("OnLeave", Kit.HideTooltip)
return box
end
bind(name, function()
box:SetChecked(S.isOn(name))
end)
return box
end
local function newSlider(parent, module, option, width)
if not (MinimalSliderWithSteppersMixin and Settings.CreateSliderOptions) then
return
end
local ok, slider = pcall(CreateFrame, "Frame", nil, parent, "MinimalSliderWithSteppersTemplate")
if not (ok and slider and slider.Init and slider.RegisterCallback) then
return
end
slider:SetWidth(width)
local options = sliderOptions(option)
slider:Init(module.db[option.key], options.minValue, options.maxValue, options.steps,
options.formatters)
slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
value = ns.SliderValue(option, value)
if value and value ~= module.db[option.key] then
setOption(module, option, value)
end
end, slider)
return slider
end
local function newDropdown(parent, module, option, width)
if not WowStyle1DropdownMixin then
return
end
local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, parent,
"WowStyle1DropdownTemplate")
if not (ok and dropdown and dropdown.SetupMenu) then
return
end
dropdown:SetWidth(width)
ns.Menus.SetupDropdown(dropdown, function(_, root)
for _, choice in ipairs(option.choices) do
root:CreateRadio(choice[2], function(value)
return module.db[option.key] == value
end, function(value)
setOption(module, option, value)
end, choice[1])
end
end)
return dropdown
end
local function scrollTo(scroll, content, frame, onlyIfHidden)
if not (C_Timer and frame) then
return
end
C_Timer.After(0, function()
local top, inner = content:GetTop(), frame:GetTop()
if not (top and inner) then
return
end
if onlyIfHidden then
local bottom, height = frame:GetBottom(), scroll:GetHeight()
if not (bottom and height and top - bottom > scroll:GetVerticalScroll() + height) then
return
end
end
local range = scroll:GetVerticalScrollRange() or 0
scroll:SetVerticalScroll(min(max(top - inner - 4, 0), range))
end)
end
local function optionText(option)
return strlower(format("%s\n%s", option.name or "", option.description or ""))
end
local function addRow(view, text, indent, on, shown)
local row = CreateFrame("Frame", nil, view)
row:EnableMouse(true)
row:SetWidth(view:GetWidth())
local label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
label:SetPoint("LEFT", 4 + indent, 0)
label:SetWidth(CONTROL_LEFT - 8 - indent)
label:SetJustifyH("LEFT")
label:SetText(text)
row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
addEntry(view, row, shown)
if on then
view.updates[#view.updates + 1] = function()
label:SetFontObject(on() and "GameFontNormal" or "GameFontDisable")
end
end
return row, label
end
local function controlWidth(room)
return min(180, room - 16)
end
local PLAY_WIDTH = 60
local SLIDER_WIDTH = 180
local function sliderWidth(row, option, room, left)
local measure = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
local widest = 0
for _, value in ipairs({ option.min, option.max }) do
measure:SetText(sliderText(option, value))
widest = max(widest, ns.Text.Width(measure))
end
measure:Hide()
return max(60, min(SLIDER_WIDTH, room - 16 - left - widest - 12))
end
local RESET_SIZE = 20
local function defaultText(module, option)
local value = ns.BaseValue(module, option.key)
local kind = ns.OptionKind(option)
if kind == "slider" then
return sliderText(option, value)
elseif kind == "dropdown" then
for _, choice in ipairs(option.choices) do
if choice[1] == value then
return choice[2]
end
end
return tostring(value)
end
return value and L.SETTINGS_CHECKED or L.SETTINGS_UNCHECKED
end
local function addResetButton(view, row, module, option, pair, on)
local keys = { option, pair }
local button, icon = Kit.NewResetButton(row, RESET_SIZE, function()
for _, each in ipairs(keys) do
ns.ResetOption(module.name, each.key)
end
ns.RefreshSetting(module.name)
end)
if not button then
return
end
local function changed()
for _, each in ipairs(keys) do
if module.db[each.key] ~= ns.BaseValue(module, each.key) then
return true
end
end
return false
end
button:SetMotionScriptsWhileDisabled(true)
button:SetScript("OnEnter", function(self)
local text = defaultText(module, option)
if pair then
text = format(L.SETTINGS_RESET_PAIR, text, defaultText(module, pair))
end
showTooltip(self, L.SETTINGS_RESET, format(L.SETTINGS_RESET_TO, text))
end)
button:SetScript("OnLeave", Kit.HideTooltip)
view.updates[#view.updates + 1] = function()
button:SetShown(changed())
button:SetEnabled(on())
icon:SetDesaturated(not on())
end
end
local function addOptionRow(view, module, option, byKey, done, gate)
local parent = option.requires and byKey[option.requires]
local function on()
if gate and not gate() then
return false
end
if not module.db.enabled or module.locked or option.part and not ns.PartOn(module, option.part) then
return false
end
if option.available and not option.available() then
return false
end
local up = parent
while up do
local value = module.db[up.key]
if not value or value == "off" then
return false
end
up = up.requires and byKey[up.requires]
end
return true
end
local description = option.description
if option.available and option.needs then
description = function()
if option.available() then
return option.description
end
return format("%s\n\n%s", option.description or "", RED_FONT_COLOR:WrapTextInColorCode(option.needs))
end
end
local depth, up = 0, parent
while up do
depth = depth + 1
up = up.requires and byKey[up.requires]
end
local indent = depth * INDENT
local name = option.toggle and not option.choices and L.SETTINGS_ENABLED or option.name
local shown = option.shown and function() return option.shown(module.db) and true or false end
local row, label = addRow(view, name, indent, on, shown)
local updates = view.updates
local pair = option.slider and byKey[option.slider]
local r, g, b = NORMAL_FONT_COLOR:GetRGB()
local highlight = ns.Frames.RowTexture(row, "BACKGROUND", "Options_List_Active", r, g, b, 0.15)
highlight:Hide()
local entry = { row = row, highlight = highlight,
text = optionText(option) .. (pair and "\n" .. optionText(pair) or "") }
view.found[#view.found + 1] = entry
view.optionRows[option.key] = entry
local paired = pair and ns.OptionKind(pair) == "slider"
local kind = ns.OptionKind(option)
local box
if paired or kind == "checkbox" then
box = newCheckbox(row, 30, function(checked) setOption(module, option, checked) end)
box:SetPoint("LEFT", CONTROL_LEFT, 0)
end
local mark = newMark(row, label, CONTROL_LEFT - 8 - indent, option, pair,
not paired and box or nil)
updates[#updates + 1] = function()
mark()
row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
end
local room = view:GetWidth() - CONTROL_LEFT - RESET_SIZE
addResetButton(view, row, module, option, paired and pair or nil, on)
if box then
updates[#updates + 1] = function()
box:SetChecked(module.db[option.key] and true or false)
box:SetEnabled(on())
end
addTooltip(row, option.name, description, box)
if not paired then
return
end
done[pair.key] = true
local slider = newSlider(row, module, pair, sliderWidth(row, pair, room, 36))
if slider then
slider:SetPoint("LEFT", box, "RIGHT", 6, 0)
updates[#updates + 1] = function()
slider:SetValue(module.db[pair.key])
slider:SetEnabled(on() and module.db[option.key] and true or false)
end
end
elseif kind == "slider" then
local slider = newSlider(row, module, option, sliderWidth(row, option, room, 6))
if not slider then
return
end
slider:SetPoint("LEFT", CONTROL_LEFT + 6, 0)
updates[#updates + 1] = function()
slider:SetValue(module.db[option.key])
slider:SetEnabled(on())
end
addTooltip(row, option.name, description, slider.Slider)
elseif kind == "dropdown" then
local width = controlWidth(room)
if option.sound then
width = max(100, min(width, room - 16 - PLAY_WIDTH - 6))
end
local dropdown = newDropdown(row, module, option, width)
if not dropdown then
return
end
dropdown:SetPoint("LEFT", CONTROL_LEFT + 6, 0)
updates[#updates + 1] = function()
dropdown:GenerateMenu()
dropdown:SetEnabled(on())
end
addTooltip(row, option.name, description, dropdown)
if option.sound then
local play = newButton(row, L.SOUND_PLAY, PLAY_WIDTH, function()
ns.Sounds.PlayOption(module, option.key)
end)
play:SetPoint("LEFT", dropdown, "RIGHT", 6, 0)
updates[#updates + 1] = function()
play:SetEnabled(on() and module.db[option.key] ~= "off")
end
addTooltip(play, L.SOUND_PLAY, L.SOUND_PLAY_DESC)
end
end
end
local function addButtonRow(view, text, on, shown, button, fn, tooltip, title)
local row = addRow(view, text, 0, on, shown)
local control = newButton(row, button, min(180, view:GetWidth() - CONTROL_LEFT - 16), fn)
control:SetPoint("LEFT", CONTROL_LEFT + 6, 0)
if on then
view.updates[#view.updates + 1] = function()
control:SetEnabled(on())
end
end
addTooltip(row, title or text, tooltip, control)
end
local FLASH = 1.5
local function goToOption(view, key)
local entry = view.optionRows[key]
if not (entry and page) then
return
end
scrollTo(page.pane, page.paneContent, entry.row)
entry.highlight:Show()
if C_Timer then
C_Timer.After(FLASH, function()
entry.highlight:SetShown(optionHit(view.name, entry.text))
end)
end
end
local function addConflictRows(view, module, options, index)
local option = options[index]
for _, conflict in ipairs(option.conflicts or {}) do
local beside = false
local other
local otherModule = conflict.module and ns.modules[conflict.module]
for i, each in ipairs(otherModule and otherModule.options or options) do
if each.key == conflict.key then
other, beside = each, not otherModule and i ~= index and abs(i - index) <= 2
end
end
if other and otherModule then
local function shown()
return module.db.enabled and otherModule.db.enabled
and conflict.when(module.db, otherModule.db) and true or false
end
addButtonRow(view, format("|cff999999%s|r", conflict.text), nil, shown,
format(L.SETTINGS_CONFLICT_GO, other.name), function()
selectModule(conflict.module)
local otherView = page and page.views[conflict.module]
if otherView then
goToOption(otherView, conflict.key)
end
end, nil, conflict.text)
elseif other then
local function shown()
return module.db.enabled and conflict.when(module.db) and true or false
end
local text = format("|cff999999%s|r", conflict.text)
if beside then
local row, label = addRow(view, text, 0, nil, shown)
label:SetWidth(view:GetWidth() - 8)
row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
else
addButtonRow(view, text, nil, shown, format(L.SETTINGS_CONFLICT_GO, other.name),
function()
goToOption(view, conflict.key)
end, nil, conflict.text)
end
end
end
end
local function addLine(view, font, text, gap)
local row = CreateFrame("Frame", nil, view)
row:SetSize(view:GetWidth(), font == "GameFontHighlightLarge" and 24 or ROW_HEIGHT)
local line = row:CreateFontString(nil, "OVERLAY", font)
line:SetPoint("LEFT", 4, 0)
line:SetText(text)
addEntry(view, row, nil, gap or 16)
end
local function addModuleRows(view, module)
if not rawget(module, "db") and not ns.Packs.IsStub(module) and ns.Started() then
ns.InitModule(module)
end
local name = module.name
local function on()
return module.db.enabled and not module.locked and true or false
end
local rival = Rivals.Blocked(name)
local rivals = Rivals.For(name)
if rival then
local text = format(L.RIVALS_BLOCKED_NOTE, rival.title, rival.title)
local row, label = addRow(view, format("|cffff8040%s|r", text), 0)
label:SetWidth(view:GetWidth() - 8)
row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
elseif rivals[1] then
local list = {}
for i, each in ipairs(rivals) do
list[i] = Rivals.Running(each.addon) and format(L.RIVALS_RUNNING, each.title) or each.title
end
local text = format(L.RIVALS_WATCHES, concat(list, ", "))
local row, label = addRow(view, format("|cff999999%s|r", text), 0)
label:SetWidth(view:GetWidth() - 8)
row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
end
-- A module that's off isn't loaded (to keep memory low): its options show once you turn it on.
if ns.Packs.IsStub(module) then
view.stub = true
local row, label = addRow(view, format("|cff999999%s|r", L.SETTINGS_OPTIONS_WHEN_ON), 0)
label:SetWidth(view:GetWidth() - 8)
row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
return
end
local notices = module.notice
if notices and not notices[1] then
notices = { notices }
end
if pages[name] and not module.alwaysOn then
local list = { { text = format(L.SETTINGS_PAGE_NOTE, module.pageTitle or module.title or name) } }
for _, notice in ipairs(notices or {}) do
list[#list + 1] = notice
end
notices = list
end
for _, notice in ipairs(notices or {}) do
if not notice.button then
local row, label = addRow(view, format("|cff999999%s|r", notice.text), 0, nil, notice.shown)
label:SetWidth(view:GetWidth() - 8)
row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
addTooltip(row, notice.text, notice.description)
else
addButtonRow(view, format("|cff999999%s|r", notice.text), nil, notice.shown,
notice.button, function()
notice.fn()
refreshModule(name)
if C_Timer then
C_Timer.After(0.2, function() refreshModule(name) end)
end
end, notice.description, notice.text)
end
end
if module.locked then
return
end
local options, byKey, done = {}, {}, {}
local inEditMode = false
for _, option in ipairs(module.options or {}) do
if option.editMode then
inEditMode = true
elseif not option.debug then
options[#options + 1] = option
byKey[option.key] = option
end
end
if inEditMode then
addButtonRow(view, format("|cff999999%s|r", L.SETTINGS_EDIT_MODE_NOTE), nil, nil, L.LAYOUT_BUTTON,
function() ns.EditMode.Enter() end, L.SETTINGS_EDIT_MODE_NOTE_DESC, L.SETTINGS_EDIT_MODE_NOTE)
local layoutMacro = ns.Slash.MacroAction(L.LAYOUT_MACRO_WHAT, "Layout - MFS", "INV_Misc_Spyglass_03", "/mfs layout")
addButtonRow(view, format("|cff999999%s|r", L.LAYOUT_MACRO), nil, nil, layoutMacro.button, layoutMacro.fn,
layoutMacro.description, L.LAYOUT_MACRO)
if #options == 0 and not module.actions then
return
end
end
if #options == 0 and not module.actions then
if not pages[name] then
addLine(view, "GameFontDisable", L.SETTINGS_NO_OPTIONS)
end
return
end
local actionsIn, loose = {}, {}
for i, action in ipairs(module.actions or {}) do
local list = action.section and actionsIn[action.section] or nil
if action.section and not list then
list = {}
actionsIn[action.section] = list
end
local entry = { action = action, index = i }
if list then
list[#list + 1] = entry
else
loose[#loose + 1] = entry
end
end
local function addActions(list)
for _, entry in ipairs(list or {}) do
local action = entry.action
addButtonRow(view, action.name, on, nil, action.button, actionFn(module, action, entry.index),
action.description)
end
end
local section, subsection
if not (options[1] and options[1].section) then
addLine(view, "GameFontHighlightLarge", L.SETTINGS_OPTIONS)
end
for i, option in ipairs(options) do
if option.section and option.section ~= section then
section, subsection = option.section, nil
if not (option.toggle and option.choices) then
addLine(view, "GameFontHighlightLarge", section)
end
addActions(actionsIn[section])
actionsIn[section] = nil
end
if option.subsection and option.subsection ~= subsection then
subsection = option.subsection
addLine(view, "GameFontHighlight", subsection, 8)
end
if not done[option.key] then
addOptionRow(view, module, option, byKey, done)
addConflictRows(view, module, options, i)
end
end
for _, action in ipairs(module.actions or {}) do
local list = action.section and actionsIn[action.section]
if list then
addLine(view, "GameFontHighlightLarge", action.section)
addActions(list)
actionsIn[action.section] = nil
end
end
addActions(loose)
end
S.addOptionRow, S.addButtonRow, S.addLine = addOptionRow, addButtonRow, addLine
local choose
local function buildView(name)
local module = ns.modules[name]
local title = module.title or name
local width = page.paneWidth
local view = newStack(page.paneContent, width, 4)
view:SetPoint("TOPLEFT")
view.updates, view.found, view.optionRows = {}, {}, {}
view.name = name
local heading = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightHuge")
heading:SetPoint("TOPLEFT", 4, -4)
heading:SetJustifyH("LEFT")
heading:SetWordWrap(false)
heading:SetText(title)
view.updates[#view.updates + 1] = newMark(view, heading, width - 12, name)
local group = view:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
group:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
group:SetText(format(L.SETTINGS_GROUP_HEADING, CATEGORY_NAMES[categoryOf(module)], Groups.Name((Groups.Of(name)))))
local description = view:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
description:SetPoint("TOPLEFT", group, "BOTTOMLEFT", 0, -10)
description:SetWidth(width - 12)
description:SetJustifyH("LEFT")
description:SetJustifyV("TOP")
-- As tall as the text (at least one line, at most DESCRIPTION_LINES): long descriptions aren't cut off.
description:SetText("X")
local line = description:GetStringHeight() or 12
description:SetText(("X\n"):rep(DESCRIPTION_LINES - 1) .. "X")
local most = description:GetStringHeight() or line * DESCRIPTION_LINES
if description.SetMaxLines then
description:SetMaxLines(DESCRIPTION_LINES)
end
description:SetText(module.description or "")
local height = math.max(line, math.min(most, description:GetStringHeight() or most))
description:SetHeight(height)
if description.IsTruncated then
local hit = CreateFrame("Frame", nil, view)
hit:SetAllPoints(description)
hit:EnableMouse(true)
hit:SetScript("OnEnter", function()
if description:IsTruncated() then
showTooltip(hit, title, module.description)
end
end)
hit:SetScript("OnLeave", Kit.HideTooltip)
end
view.top = 4 + heading:GetStringHeight() + 4 + group:GetStringHeight() + 10 + height + 6
view.bottom = 12
local row = addRow(view, L.SETTINGS_ENABLED, 0)
local box = newModuleCheck(row, name, 30)
box:SetPoint("LEFT", CONTROL_LEFT, 0)
addModuleRows(view, module)
local function update()
-- Turned on, its pack has loaded: build the view again, now with its options.
if view.stub and not ns.Packs.IsStub(ns.modules[name]) then
view.stub = false
view:Hide()
if page.views[name] == view then
page.views[name] = nil
if selected == name then
choose(name)
end
end
return
end
for _, each in ipairs(view.updates) do
each()
end
end
bind(name, update)
return view
end
function S.BuildDebugPage(frame)
local module = ns.modules.Debug
Kit.AddPageTitle(frame, module.pageTitle or module.title)
local scroll = Kit.NewScroll(frame)
scroll:SetPoint("TOPLEFT", 4, -60)
scroll:SetPoint("BOTTOMRIGHT", -28, 8)
local width = frame:GetWidth()
width = (width > 0 and width or 615) - 40
local view = newStack(scroll, width, 4)
view.updates, view.found, view.follows, view.optionRows = {}, {}, {}, {}
view.top, view.bottom = 4, 12
scroll:SetScrollChild(view)
S.AddDebugRows(view, function()
return module.db.enabled and true or false
end)
local function update()
for _, each in ipairs(view.updates) do
each()
end
layoutStack(view)
end
bind(module.name, update)
for other in pairs(view.follows) do
if other ~= module.name then
bind(other, update)
end
end
frame:HookScript("OnShow", update)
end
local function markFound(view, reveal)
local first
for _, entry in ipairs(view.found) do
local found = optionHit(view.name, entry.text)
entry.highlight:SetShown(found)
first = first or found and entry.row
end
if reveal then
scrollTo(page.pane, page.paneContent, first, true)
end
end
function choose(name)
selected = name
for _, row in pairs(page.rows) do
paint(row)
end
for other, view in pairs(page.views) do
view:SetShown(other == name)
end
if name then
local view = page.views[name]
if not view then
view = buildView(name)
page.views[name] = view
end
layoutStack(view)
page.paneContent:SetHeight(view:GetHeight())
page.pane:SetVerticalScroll(0)
markFound(view, true)
end
if newOrder and onModulesPage() then
moveOn(name)
end
end
function selectModule(name)
local group = categoryOf(ns.modules[name])
if folded(group) then
setFolded(group, false)
layoutStack(page.list)
end
choose(name)
scrollTo(page.listScroll, page.list, page.rows[name])
end
local function firstNew()
for _, name in ipairs(listed) do
if newRows[ns.modules[name]] then
return name
end
end
end
local RED = RED_FONT_COLOR
local function newListRow(name)
local module = ns.modules[name]
local row = newListButton(page.list, function() return selected == name end)
local box = newModuleCheck(row, name, 22)
box:SetPoint("LEFT", 0, 0)
box:HookScript("OnEnter", function() hover(row, true) end)
box:HookScript("OnLeave", function() hover(row, false) end)
local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
text:SetPoint("LEFT", box, "RIGHT", 2, 0)
text:SetJustifyH("LEFT")
text:SetWordWrap(false)
text:SetText(module.title or name)
local rival = Rivals.Blocked(name)
if rival then
local tag = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
tag:SetPoint("RIGHT", -4, 0)
tag:SetText(rival.title)
tag:SetTextColor(1, 0.5, 0.25)
text:SetPoint("RIGHT", tag, "LEFT", -4, 0)
end
local mark = newMark(row, text, LIST_WIDTH - 26, name, module)
if text.IsTruncated then
row:HookScript("OnEnter", function()
if text:IsTruncated() then
showTooltip(row, module.title or name)
end
end)
row:HookScript("OnLeave", Kit.HideTooltip)
end
bind(name, function()
local current = ns.modules[name]
local loaded = not ns.Packs.IsStub(current)
local font = S.isOn(name) and not (loaded and current.locked) and GameFontHighlight or GameFontDisable
text:SetFontObject(font)
if RED and loaded and current.Problem and current:Problem() then
text:SetTextColor(RED:GetRGB())
else
text:SetTextColor(font:GetTextColor())
end
mark()
end)
row:SetScript("OnClick", function()
if selected ~= name then
choose(name)
end
end)
return row
end
local function relayout(reveal)
if not page then
return
end
if newOnly and not anyNew() then
page.empty.text:SetText(L.SETTINGS_NOTHING_NEW)
else
page.empty.text:SetText(format(L.SETTINGS_NO_MATCH, filterText or ""))
end
layoutStack(page.list)
if not (selected and matches(selected)) then
local first
for _, name in ipairs(listed) do
if matches(name) then
first = name
break
end
end
choose(first)
elseif page.views[selected] then
layoutStack(page.views[selected])
page.paneContent:SetHeight(page.views[selected]:GetHeight())
markFound(page.views[selected], reveal)
end
end
function refreshModule(name)
for _, fn in ipairs(bound[name] or {}) do
fn()
end
relayout()
end
function refreshAll()
for _, list in pairs(bound) do
for _, fn in ipairs(list) do
fn()
end
end
relayout()
end
local function newCategoryLabel(group)
local label = CreateFrame("Button", nil, page.list)
label:SetSize(LIST_WIDTH, 16)
local button = label:CreateTexture(nil, "ARTWORK")
button:SetSize(14, 14)
button:SetPoint("BOTTOMLEFT", 0, 1)
local glow = label:CreateTexture(nil, "HIGHLIGHT")
glow:SetTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
glow:SetBlendMode("ADD")
glow:SetAllPoints(button)
local text = label:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
text:SetPoint("LEFT", button, "RIGHT", 3, 0)
local count = label:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
count:SetPoint("LEFT", text, "RIGHT", 4, 0)
text:SetText(CATEGORY_NAMES[group])
local names = {}
for _, name in ipairs(listed) do
if categoryOf(ns.modules[name]) == group then
names[#names + 1] = name
end
end
local showNew = newLabel(label, count, 60)
local function anyNewIn()
for _, name in ipairs(names) do
if isNew(name) then
return true
end
end
return false
end
function label.draw()
local fold = folded(group)
button:SetTexture("Interface\\Buttons\\UI-" .. (fold and "Plus" or "Minus") .. "Button-Up")
button:SetDesaturated((filter or newOnly or blockedOnly) and true or false)
count:SetText(fold and format("(%d)", #names) or "")
showNew(fold and anyNewIn())
end
label:SetScript("OnClick", function()
if filter or newOnly or blockedOnly then
return
end
setFolded(group, not folded(group))
relayout()
end)
return label
end
local function newGroupLabel(key)
local label = CreateFrame("Frame", nil, page.list)
label:SetSize(LIST_WIDTH, 13)
local text = label:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
text:SetPoint("BOTTOMLEFT", 18, 0)
text:SetText(Groups.Name(key))
return label
end
local function searchModules(text)
-- The search text is gathered when the modules page is first drawn, not at login.
if next(searchText) == nil then
S.collectSearchText()
end
local list = {}
for word in strlower(text or ""):gmatch("%S+") do
list[#list + 1] = word
end
words = list[1] and list or nil
filter = words and strlower(text) or nil
filterText = text
relayout(true)
end
S.searchModules = searchModules
local function addNewOnly(frame, anchor)
if not newOrder then
return
end
local box = Kit.AddLabeledCheck(frame, anchor, L.SETTINGS_NEW_ONLY, function(checked)
newOnly = checked or nil
relayout()
end)
SettingsPanel:HookScript("OnShow", function()
box:SetChecked(false)
if newOnly then
newOnly = nil
relayout()
end
end)
return box
end
-- "Blocked": only the modules another addon keeps off. Shown only while something is blocked.
local function addBlockedOnly(frame, anchor)
local any = false
for _, name in ipairs(listed) do
if Rivals.Blocked(name) then
any = true
break
end
end
if not any then
return
end
local box = Kit.AddLabeledCheck(frame, anchor, L.SETTINGS_BLOCKED_ONLY, function(checked)
blockedOnly = checked or nil
relayout()
end)
addTooltip(box, L.SETTINGS_BLOCKED_ONLY, L.SLASH_BLOCKED)
SettingsPanel:HookScript("OnShow", function()
box:SetChecked(false)
if blockedOnly then
blockedOnly = nil
relayout()
end
end)
end
local function followCVars(frame)
if not ns.HasEvent("CVAR_UPDATE") then
return
end
local byCVar = {}
for _, name in ipairs(ns.order) do
for _, option in ipairs(not ns.Packs.IsStub(ns.modules[name]) and ns.modules[name].options or {}) do
if option.cvar then
local cvar = strlower(option.cvar)
byCVar[cvar] = byCVar[cvar] or {}
byCVar[cvar][name] = true
end
end
end
if not next(byCVar) then
return
end
local changed = {}
local redraw = ns.Frames.Coalesce(function()
for name in pairs(changed) do
refreshModule(name)
end
wipe(changed)
end)
local function onCVar(_, cvar)
local names = type(cvar) == "string" and byCVar[strlower(cvar)]
if names then
for name in pairs(names) do
changed[name] = true
end
redraw()
end
end
local function listen()
ns.On("CVAR_UPDATE", onCVar)
end
listen()
frame:HookScript("OnShow", listen)
frame:HookScript("OnHide", function()
ns.Off("CVAR_UPDATE", onCVar)
end)
end
local function addProfileNote(frame, title)
local note = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
note:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 12, 2)
local Profiles = ns.Profiles
local function update()
note:SetShown(Profiles.Count() > 1)
note:SetText(format(L.PROFILES_MODULES_NOTE, Profiles.Name(Profiles.Current())))
end
update()
frame:HookScript("OnShow", update)
Profiles.OnChanged(update)
end
local function buildModules(frame)
S.collectSearchText()
addProfileNote(frame, Kit.AddPageTitle(frame, L.MODULES))
page = newSplit(frame, LIST_WIDTH)
page.rows, page.views = {}, {}
local defaults = addPageDefaults(frame)
-- Modules turned off this session still sit in memory: a reload frees them.
local reload = newButton(frame, format(L.PACKS_RELOAD_BUTTON, 0), 120, function() ReloadUI() end)
reload:SetPoint("RIGHT", defaults, "LEFT", -6, 0)
reload:SetScript("OnEnter", function(self)
showTooltip(self, reload:GetText(), L.PACKS_RELOAD_BUTTON_DESC)
end)
reload:SetScript("OnLeave", Kit.HideTooltip)
local function updateReload()
local n = ns.Packs.Freeable()
reload:SetText(format(L.PACKS_RELOAD_BUTTON, n))
local label = reload.GetFontString and reload:GetFontString()
local textWidth = label and label.GetStringWidth and label:GetStringWidth()
if type(textWidth) == "number" and textWidth > 0 then
reload:SetWidth(math.max(80, math.ceil(textWidth) + 24))
end
reload:SetShown(n > 0)
-- The search box (and the filters chained to it) sits left of the Reload button while it shows.
local search = page.search
if search then
search:ClearAllPoints()
search:SetPoint("RIGHT", n > 0 and reload or defaults, "LEFT", -12, 0)
-- a little narrower then, so the filters left of it keep their room
search:SetWidth(n > 0 and 160 or 200)
end
end
for _, name in ipairs(listed) do
bind(name, updateReload)
end
frame:HookScript("OnShow", updateReload)
page.search = addSearchBox(frame, defaults, L.SETTINGS_SEARCH, searchModules)
updateReload()
local newBox = addNewOnly(frame, page.search or defaults)
addBlockedOnly(frame, newBox or page.search or defaults)
local empty = newEmptyRow(page.list, LIST_WIDTH)
page.empty = empty
addEntry(page.list, empty, function() return not anyMatch() end)
local group, sub
for _, name in ipairs(listed) do
local current = categoryOf(ns.modules[name])
if current ~= group then
group, sub = current, nil
local label = newCategoryLabel(current)
addEntry(page.list, label, function()
label.draw()
return anyMatch(current)
end, 12)
end
local key = Groups.Of(name)
if key ~= sub then
sub = key
local members = {}
for _, other in ipairs(listed) do
if categoryOf(ns.modules[other]) == current and Groups.Of(other) == key then
members[#members + 1] = other
end
end
addEntry(page.list, newGroupLabel(key), function()
if folded(current) then
return false
end
for _, other in ipairs(members) do
if matches(other) then
return true
end
end
return false
end, 5)
end
page.rows[name] = newListRow(name)
addEntry(page.list, page.rows[name], function() return matches(name) and not folded(current) end)
end
selected = selected or firstNew()
if selected then
selectModule(selected)
end
relayout()
frame:HookScript("OnShow", refreshAll)
followCVars(frame)
end
S.buildModules = buildModules
S.lastRelease = lastRelease
S.choose = function(name) choose(name) end
function S.resetSeen()
ns.db.seenVersion = lastRelease(ns.version)
wipe(ns.db.seenModules)
markNew()
if page then
selected = firstNew()
refreshAll()
if selected then
selectModule(selected)
end
end
open(modulesCategory)
end
local function byTitle()
local names = {}
for _, name in ipairs(ns.order) do
if not ns.modules[name].unavailable then
names[#names + 1] = name
end
end
local function key(name)
return strlower(ns.modules[name].title or name)
end
sort(names, function(a, b) return key(a) < key(b) end)
return names
end
S.byTitle = byTitle
-- What the search box matches a module by. A module whose pack isn't loaded only gives its
-- title and description; the modules page loads every pack before it's first drawn, and
-- this runs again then with the options too.
function S.collectSearchText()
for _, name in ipairs(listed) do
local module = ns.modules[name]
local key = Groups.Of(name)
local rivalNames = {}
for i, rival in ipairs(Rivals.For(name)) do
rivalNames[i] = rival.title
end
local header = strlower(format("%s\n%s\n%s\n%s\n%s\n%s", module.title or name, name,
CATEGORY_NAMES[categoryOf(module)] or "", Groups.Name(key), Groups.Keywords(name) or "",
concat(rivalNames, " ")))
headerText[name] = header
local text = { header, strlower(module.description or "") }
if not ns.Packs.IsStub(module) then
for _, option in ipairs(module.options or {}) do
if not option.debug then
text[#text + 1] = optionText(option)
end
end
end
if name == "Debug" and S.DebugSearchText then
text[#text + 1] = S.DebugSearchText()
end
searchText[name] = concat(text, "\n")
end
end
function ns.RegisterSettings()
if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
return
end
ns.Chat.QuietRefusals()
local subpages = Settings.RegisterCanvasLayoutSubcategory ~= nil
local order = byTitle()
local grouped = {}
for _, group in ipairs(CATEGORIES) do
-- By sub-group, then by title within each.
local inGroup = {}
for index, name in ipairs(order) do
if categoryOf(ns.modules[name]) == group[1] then
inGroup[#inGroup + 1] = name
order[name] = index
end
end
sort(inGroup, function(a, b)
local _, ra = Groups.Of(a)
local _, rb = Groups.Of(b)
if ra ~= rb then
return ra < rb
end
return order[a] < order[b]
end)
for _, name in ipairs(inGroup) do
grouped[#grouped + 1] = name
end
end
for _, name in ipairs(grouped) do
if not ns.modules[name].alwaysOn then
listed[#listed + 1] = name
end
end
local category = Settings.RegisterCanvasLayoutCategory(canvasFrame(buildModules), ns.title)
modulesCategory = category
if not subpages then
Settings.RegisterAddOnCategory(category)
return
end
pagesBefore[1] = addCanvasPage(category, L.PROFILES, S.BuildProfiles)
for _, name in ipairs(grouped) do
local module = ns.modules[name]
if module.BuildPage then
pages[name] = addCanvasPage(category, module.pageTitle or module.title or name, function(frame)
module:BuildPage(frame)
end)
pageOrder[#pageOrder + 1] = name
end
end
for _, name in ipairs(pageOrder) do
updatePage(name)
end
aboutCategory = addCanvasPage(category, L.ABOUT, S.BuildAbout)
pagesAfter[1] = aboutCategory
Settings.RegisterAddOnCategory(category)
end
function ns.OpenSettings(name)
if name and pages[name] and pageShown(name) then
return open(pages[name])
end
if name and next(searchText) == nil then
S.collectSearchText()
end
if name and searchText[name] then
if page then
if not matches(name) and page.search then
page.search:SetText("")
end
selectModule(name)
else
selected = name
end
end
return open(modulesCategory)
end
function ns.OpenAbout()
return open(aboutCategory)
end
function ns.RefreshSetting(name)
refreshModule(name)
updatePage(name)
end
local waitingRefresh = {}
local refreshQueued = false
ns.OnModuleChanged(function(name)
waitingRefresh[name] = true
if refreshQueued or not C_Timer then
return
end
refreshQueued = true
C_Timer.After(0, function()
refreshQueued = false
local names = waitingRefresh
waitingRefresh = {}
for each in pairs(names) do
ns.RefreshSetting(each)
end
end)
end)
