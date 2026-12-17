local _, ns = ...
local ipairs, pairs, next, type, sort = ipairs, pairs, next, type, table.sort
local format, tostring = string.format, tostring
local strlower, strfind, strtrim, tinsert = string.lower, string.find, strtrim, table.insert
local CreateFrame, InCombatLockdown, GetTime = CreateFrame, InCombatLockdown, GetTime
local C_CVar, C_Timer = C_CVar, C_Timer
local getAllCommands = ConsoleGetAllCommands or (C_Console and C_Console.GetAllCommands)
local L = ns.L
local module = ns.NewModule("ConsoleVariables", L.CONSOLEVARIABLES_DESC, {
enabled = false,
chat = true,
favorites = {},
locks = {},
snapshot = {},
})
module.perCharacter = { snapshot = true }
module.title = L.CONSOLEVARIABLES_TITLE
module.category = "system"
module.internal = {}
local internal = module.internal
local chatOption = ns.ChatOption(L.CONSOLEVARIABLES_CHAT_DESC)
chatOption.added = "1.4.0"
module.options = { chatOption }
module.notice = {
text = L.CONSOLEVARIABLES_LOCKS_OFF,
description = L.CONSOLEVARIABLES_LOCKS_OFF_DESC,
shown = function()
return not module.db.enabled and next(module.db.locks) ~= nil
end,
}
local LIST_WIDTH = 160
local ROW_HEIGHT = 40
local HEADER_HEIGHT = 26
local RESET_WIDTH, VALUE_WIDTH, GAP = 78, 112, 10
local STAR_SIZE = 16
local LOCK_SIZE = 16
local TEXT_LEFT = 6 + STAR_SIZE + 4 + LOCK_SIZE + 6
local FLASH_SECONDS = 1.5
local STAR_ON, STAR_OFF = "auctionhouse-icon-favorite", "auctionhouse-icon-favorite-off"
local LOCK_ATLAS = ns.Frames.FirstAtlas("LFG-lock", "groupfinder-icon-lock", "QuestSharing-Padlock")
local LOCK_FILE = "Interface\\LFGFrame\\UI-LFG-ICON-LOCK"
local LOCK_OFF_ALPHA = 0.4
local CATEGORY_NAMES = {
Debug = L.CONSOLEVARIABLES_CATEGORY_DEBUG,
Graphics = L.CONSOLEVARIABLES_CATEGORY_GRAPHICS,
Console = L.CONSOLEVARIABLES_CATEGORY_CONSOLE,
Combat = L.CONSOLEVARIABLES_CATEGORY_COMBAT,
Game = L.CONSOLEVARIABLES_CATEGORY_GAME,
Default = L.CONSOLEVARIABLES_CATEGORY_DEFAULT,
Net = L.CONSOLEVARIABLES_CATEGORY_NET,
Sound = L.CONSOLEVARIABLES_CATEGORY_SOUND,
Gm = L.CONSOLEVARIABLES_CATEGORY_GM,
Reveal = L.CONSOLEVARIABLES_CATEGORY_REVEAL,
None = L.CONSOLEVARIABLES_CATEGORY_NONE,
}
local all
local byKey = {}
local popularCount = 0
local groups
local function isFavorite(entry)
return module.db.favorites[entry.key] == true
end
local function isLocked(entry)
return internal.IsLocked(entry.key)
end
local search, selected = "", nil
local ui
local function read(name)
if C_CVar.GetCVarInfo then
local value, default, account, character, locked, secure, readOnly = C_CVar.GetCVarInfo(name)
return value, default, {
account = account,
character = character,
readOnly = locked or readOnly,
secure = secure,
}
end
return C_CVar.GetCVar(name), C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(name), {}
end
local function isReadOnly(name)
local _, _, flags = read(name)
return flags.readOnly
end
local function isChanged(name)
local value, default = read(name)
return default ~= nil and value ~= default
end
internal.Read = read
function internal.Entries()
return all or {}
end
local NAMEPLATE_WORD = "nameplate"
local function isNameplate(entry)
return strfind(entry.key, NAMEPLATE_WORD, 1, true) ~= nil
end
local function loadGroups(present)
local keys = {}
for key, value in pairs(Enum.ConsoleCategory or {}) do
keys[value] = key
end
local categories = {}
for value in pairs(present) do
local key = keys[value]
local label = key and (CATEGORY_NAMES[key] or key) or tostring(value)
categories[#categories + 1] = {
key = value,
label = label,
has = function(entry) return entry.category == value end,
}
end
for _, entry in ipairs(all) do
if isNameplate(entry) then
categories[#categories + 1] = {
key = "nameplates",
label = L.CONSOLEVARIABLES_CATEGORY_NAMEPLATES,
has = isNameplate,
}
break
end
end
sort(categories, function(a, b) return a.label < b.label end)
groups = {}
if popularCount > 0 then
groups[1] = {
key = "popular",
label = L.CONSOLEVARIABLES_POPULAR,
has = function(entry) return entry.popular ~= nil end,
popular = true,
}
end
local fixed = {
{ key = "favorites", label = L.CONSOLEVARIABLES_FAVORITES, has = isFavorite },
{ key = "locked", label = L.CONSOLEVARIABLES_LOCKED, has = isLocked },
{
key = "changed",
label = L.CONSOLEVARIABLES_CHANGED,
has = function(_, changed) return changed end,
},
{
key = "since",
label = L.CONSOLEVARIABLES_SINCE_SAVED,
has = function(entry) return internal.ChangedSinceSaved(entry.name) end,
shown = function() return internal.HasSnapshot() end,
},
{ key = "all",label = L.CONSOLEVARIABLES_ALL, has = function() return true end },
}
for _, group in ipairs(fixed) do
groups[#groups + 1] = group
end
for _, group in ipairs(categories) do
groups[#groups + 1] = group
end
end
local function setText(entry)
entry.text = entry.key .. " " .. strlower(entry.title or "") .. " " .. strlower(entry.help)
end
local function addHidden(name)
local key = strlower(name)
if byKey[key] then
return byKey[key]
end
if C_CVar.GetCVar(name) == nil or isReadOnly(name) then
return
end
local entry = { name = name, key = key, help = "" }
byKey[key] = entry
all[#all + 1] = entry
return entry
end
local function words(name)
local text = name:gsub("_", " ")
text = text:gsub("(%l)(%u)", "%1 %2")
text = text:gsub("(%u)(%u%l)", "%1 %2")
text = text:gsub("(%a)(%d)", "%1 %2")
return strlower(text)
end
local NUMBER = "(%-?%d+%.?%d*)"
local RANGES = {
"between%s+" .. NUMBER .. "%s+and%s+" .. NUMBER,
NUMBER .. "%s*%.%.%s*" .. NUMBER,
"[%(%[]%s*" .. NUMBER .. "%s*[%-,]%s*" .. NUMBER .. "%s*[%)%]]",
NUMBER .. "%s+to%s+" .. NUMBER,
"(%d+%.?%d*)%s*%-%s*" .. NUMBER,
}
local function rangeIn(help)
help = strlower(help)
for _, pattern in ipairs(RANGES) do
local low, high = help:match(pattern)
low, high = tonumber(low), tonumber(high)
if low and high and low < high then
return low, high
end
end
end
local categoryKeys
local function categoryName(value)
if not categoryKeys then
categoryKeys = {}
for key, number in pairs(Enum.ConsoleCategory or {}) do
categoryKeys[number] = key
end
end
local key = value ~= nil and categoryKeys[value]
return key and (CATEGORY_NAMES[key] or key) or nil
end
local function bit(text)
local number = text ~= nil and tonumber(text)
return number == 0 or number == 1
end
local function describe(entry)
local value, default = read(entry.name)
if entry.bool == nil and default ~= nil and bit(default) and (value == nil or bit(value)) then
entry.bool = true
end
if entry.min == nil and not entry.bool and entry.help ~= "" then
entry.min, entry.max = rangeIn(entry.help)
end
if entry.help == "" then
local what = words(entry.name)
local text = entry.bool and format(L.CONSOLEVARIABLES_AUTO_TOGGLE, what)
or format(L.CONSOLEVARIABLES_AUTO_VALUE, what)
local category = categoryName(entry.category)
if category then
text = text .. " " .. format(L.CONSOLEVARIABLES_AUTO_CATEGORY, category)
end
if default ~= nil and default ~= "" then
text = text .. " " .. format(L.CONSOLEVARIABLES_AUTO_DEFAULT, default)
end
entry.help = text
end
end
local function loadAll()
all = {}
local present = {}
if getAllCommands then
local cvarType = Enum.ConsoleCommandType and Enum.ConsoleCommandType.Cvar or 0
for _, info in ipairs(getAllCommands() or {}) do
local name = info.command
if info.commandType == cvarType and type(name) == "string" and name ~= ""
and not isReadOnly(name) then
local key = strlower(name)
if not byKey[key] then
local entry = {
name = name,
key = key,
help = info.help or "",
category = info.category,
}
byKey[key] = entry
all[#all + 1] = entry
if info.category ~= nil then
present[info.category] = true
end
end
end
end
end
popularCount = 0
for _, section in ipairs(internal.POPULAR or {}) do
for _, item in ipairs(section) do
local name, title, help = item[1], item[2], item[3]
local entry = addHidden(name)
if entry and not entry.popular then
popularCount = popularCount + 1
entry.title, entry.section, entry.popular = title, section.header, popularCount
entry.help = help or entry.help or ""
entry.min, entry.max, entry.bool = item.min, item.max, item.bool or false
end
end
end
for _, lock in pairs(module.db.locks) do
addHidden(lock.name)
end
for _, entry in ipairs(all) do
describe(entry)
setText(entry)
end
sort(all, function(a, b) return a.key < b.key end)
loadGroups(present)
end
local function groupOf(key)
for _, group in ipairs(groups) do
if group.key == key then
return group
end
end
end
local function refresh(top)
if not (ui and ui.scrollBox) then
return
end
local query = strlower(search)
local group = groupOf(selected) or groups[1]
local counts, rows = {}, {}
local function add(entry, changed)
for _, other in ipairs(groups) do
if other.has(entry, changed) then
counts[other.key] = (counts[other.key] or 0) + 1
end
end
if group.has(entry, changed) then
rows[#rows + 1] = entry
end
end
for _, entry in ipairs(all) do
if query == "" or strfind(entry.text, query, 1, true) then
add(entry, isChanged(entry.name))
end
end
if query ~= "" and not byKey[query] and C_CVar.GetCVar(search) ~= nil
and not isReadOnly(search) then
local before = #rows
add({ name = search, key = query, help = "", text = query }, isChanged(search))
if #rows > before then
tinsert(rows, 1, rows[#rows])
rows[#rows] = nil
end
end
local found = #rows
if group.popular then
sort(rows, function(a, b) return a.popular < b.popular end)
local listed, section = {}, nil
for _, entry in ipairs(rows) do
if entry.section ~= section then
section = entry.section
listed[#listed + 1] = { header = section }
end
listed[#listed + 1] = entry
end
rows = listed
end
ui.scrollBox:SetDataProvider(CreateDataProvider(rows), top
and ScrollBoxConstants.DiscardScrollPosition or ScrollBoxConstants.RetainScrollPosition)
for _, row in ipairs(ui.groupRows) do
local count = counts[row.group.key] or 0
row.count:SetText(count)
row.text:SetFontObject(row.group.key == "changed" and count > 0 and "GameFontNormal"
or "GameFontHighlight")
end
local empty
if found == 0 then
if query ~= "" then
empty = format(L.CONSOLEVARIABLES_NO_MATCH, search)
elseif #all == 0 then
empty = L.CONSOLEVARIABLES_NO_LIST
elseif group.key == "favorites" then
empty = L.CONSOLEVARIABLES_NO_FAVORITES
elseif group.key == "locked" then
empty = L.CONSOLEVARIABLES_NO_LOCKS
elseif group.key == "since" then
empty = L.CONSOLEVARIABLES_NONE_SINCE_SAVED
else
empty = L.CONSOLEVARIABLES_NONE_CHANGED
end
end
ui.empty:SetText(empty or "")
ui.empty:SetShown(empty ~= nil)
local age = internal.SnapshotAge()
ui.savedText:SetText(age and format(L.CONSOLEVARIABLES_SAVED_AGO, ns.Text.Ago(age))
or L.CONSOLEVARIABLES_NOT_SAVED)
ui.restore:SetEnabled(age ~= nil)
end
function internal.Refresh()
if ui and ui.list then
ns.SettingsKit.Layout(ui.list)
refresh()
end
end
local flashUntil = {}
local function number(value)
return format("%g", value)
end
local function clamp(entry, text)
local typed = tonumber(text)
if not (typed and entry.min ~= nil and entry.max ~= nil) then
return text
end
local held = math.max(entry.min, math.min(entry.max, typed))
if held == typed then
return text
end
ns.Print(format(L.CONSOLEVARIABLES_CLAMPED, entry.title or entry.name, text, number(entry.min),
number(entry.max), number(held)))
return number(held)
end
local function apply(name, value)
if InCombatLockdown() then
ns.Print(format(L.CONSOLEVARIABLES_AFTER_COMBAT, name))
end
local key = strlower(name)
local locked = internal.IsLocked(key)
if locked then
internal.PauseLock(key)
end
ns.CVars.Apply(name, value, function(ok)
local held = read(name)
if locked and internal.IsLocked(key) and held ~= nil then
internal.Lock(name, held)
end
if not ok then
ns.Print(format(L.CONSOLEVARIABLES_REFUSED, name))
else
if held ~= nil and not ns.CVars.Same(held, value) then
ns.Print(format(L.CONSOLEVARIABLES_KEPT, name, tostring(held), value))
flashUntil[key] = GetTime() + FLASH_SECONDS
C_Timer.After(FLASH_SECONDS, function() refresh() end)
end
end
refresh()
end)
end
local function choose(key)
selected = key
for _, row in ipairs(ui.groupRows) do
ns.SettingsKit.Paint(row)
end
refresh(true)
end
local function newGroupRow(list, group)
local row = ns.SettingsKit.NewListButton(list, function() return selected == group.key end)
row.group = group
row.count = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
row.count:SetPoint("RIGHT", -6, 0)
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
row.text:SetPoint("LEFT", 8, 0)
row.text:SetPoint("RIGHT", row.count, "LEFT", -4, 0)
row.text:SetJustifyH("LEFT")
row.text:SetWordWrap(false)
row.text:SetText(group.label)
row:SetScript("OnClick", function()
if selected ~= group.key then
choose(group.key)
end
end)
return row
end
local function showTooltip(row, onLock)
local entry = row.entry
local value, default, flags = read(entry.name)
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
GameTooltip:SetText(entry.title or entry.name, 1, 1, 1)
if entry.title then
GameTooltip:AddLine(entry.name, unpack(ns.Colors.GRAY))
end
if entry.help ~= "" then
GameTooltip:AddLine(entry.help, nil, nil, nil, true)
end
GameTooltip:AddLine(format(L.CONSOLEVARIABLES_VALUE_IS, tostring(value)), unpack(ns.Colors.GRAY))
if default ~= nil then
GameTooltip:AddLine(format(L.CONSOLEVARIABLES_DEFAULT_IS, default), unpack(ns.Colors.GRAY))
end
if entry.min ~= nil and entry.max ~= nil then
GameTooltip:AddLine(format(L.CONSOLEVARIABLES_RANGE_IS, number(entry.min), number(entry.max)),
unpack(ns.Colors.GRAY))
end
if internal.ChangedSinceSaved(entry.name) then
GameTooltip:AddLine(format(L.CONSOLEVARIABLES_SAVED_VALUE, tostring(internal.SavedValue(entry.name))),
unpack(ns.Colors.GRAY))
end
if value == "0" or value == "1" or default == "0" or default == "1" then
GameTooltip:AddLine(L.CONSOLEVARIABLES_ON_OFF_HINT, unpack(ns.Colors.GRAY))
end
if flags.account then
GameTooltip:AddLine(L.CONSOLEVARIABLES_ACCOUNT, unpack(ns.Colors.GRAY))
elseif flags.character then
GameTooltip:AddLine(L.CONSOLEVARIABLES_CHARACTER, unpack(ns.Colors.GRAY))
end
if flags.readOnly then
GameTooltip:AddLine(L.CONSOLEVARIABLES_READ_ONLY, unpack(ns.Colors.RED))
elseif flags.secure then
GameTooltip:AddLine(L.CONSOLEVARIABLES_SECURE, unpack(ns.Colors.GRAY))
end
local locked = internal.LockedValue(entry.key)
if locked then
GameTooltip:AddLine(format(L.CONSOLEVARIABLES_LOCKED_AT, locked), unpack(ns.Colors.GRAY))
if internal.IsStuck(entry.key) then
GameTooltip:AddLine(L.CONSOLEVARIABLES_LOCK_STOPPED, unpack(ns.Colors.RED))
end
end
if onLock then
GameTooltip:AddLine(locked and L.CONSOLEVARIABLES_UNLOCK_HINT or L.CONSOLEVARIABLES_LOCK_HINT,
GREEN_FONT_COLOR:GetRGB())
end
GameTooltip:Show()
end
local function enterRow(row, onLock)
if row.entry then
row.highlight:Show()
showTooltip(row, onLock)
end
end
local function leaveRow(row)
row.highlight:Hide()
GameTooltip:Hide()
end
local function paintStar(row)
row.star:SetNormalAtlas(isFavorite(row.entry) and STAR_ON or STAR_OFF)
end
local function paintLock(row)
local locked = isLocked(row.entry)
local art = row.lock:GetNormalTexture()
if art then
art:SetDesaturated(not locked)
art:SetAlpha(locked and 1 or LOCK_OFF_ALPHA)
end
end
local function setLockArt(button)
if LOCK_ATLAS then
button:SetNormalAtlas(LOCK_ATLAS)
button:SetHighlightAtlas(LOCK_ATLAS, "ADD")
else
button:SetNormalTexture(LOCK_FILE)
button:SetHighlightTexture(LOCK_FILE, "ADD")
end
end
local function toggleLock(row)
local entry = row.entry
if isLocked(entry) then
internal.Unlock(entry.key)
else
local value = read(entry.name)
if value == nil then
return
end
internal.Lock(entry.name, value)
if not byKey[entry.key] then
local listed = addHidden(entry.name)
if listed then
setText(listed)
sort(all, function(a, b) return a.key < b.key end)
end
end
end
paintLock(row)
refresh()
if row.entry and row:IsVisible() and row.lock:IsMouseOver() then
showTooltip(row, true)
end
end
local function buildRow(row)
row:EnableMouse(true)
row.highlight = row:CreateTexture(nil, "BACKGROUND")
row.highlight:SetAllPoints()
row.highlight:SetColorTexture(1, 1, 1, 0.08)
row.highlight:Hide()
row.header = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
row.header:SetPoint("BOTTOMLEFT", 6, 5)
row.header:Hide()
row.star = CreateFrame("Button", nil, row)
row.star:SetSize(STAR_SIZE, STAR_SIZE)
row.star:SetPoint("LEFT", 6, 0)
row.star:SetHighlightAtlas(STAR_ON, "ADD")
row.star:SetScript("OnClick", function()
local favorites = module.db.favorites
favorites[row.entry.key] = (not isFavorite(row.entry)) or nil
paintStar(row)
refresh()
end)
row.star:HookScript("OnEnter", function() enterRow(row) end)
row.star:HookScript("OnLeave", function() leaveRow(row) end)
row.lock = CreateFrame("Button", nil, row)
row.lock:SetSize(LOCK_SIZE, LOCK_SIZE)
row.lock:SetPoint("LEFT", row.star, "RIGHT", 4, 0)
setLockArt(row.lock)
row.lock:SetScript("OnClick", function() toggleLock(row) end)
row.lock:HookScript("OnEnter", function() enterRow(row, true) end)
row.lock:HookScript("OnLeave", function() leaveRow(row) end)
row.reset = ns.Frames.Button(row, L.CONSOLEVARIABLES_DEFAULT, RESET_WIDTH, function()
local _, default = read(row.entry.name)
if default ~= nil then
if isLocked(row.entry) then
internal.Unlock(row.entry.key)
end
apply(row.entry.name, default)
end
end)
row.reset:SetPoint("RIGHT", -4, 0)
row.reset:SetMotionScriptsWhileDisabled(true)
row.reset:HookScript("OnEnter", function() enterRow(row) end)
row.reset:HookScript("OnLeave", function() leaveRow(row) end)
row.value = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
row.value:SetSize(VALUE_WIDTH, 20)
row.value:SetPoint("RIGHT", row.reset, "LEFT", -GAP, 0)
row.value:SetAutoFocus(false)
row.value:SetScript("OnEnterPressed", function(self)
local text = clamp(row.entry, strtrim(self:GetText() or ""))
local value = read(row.entry.name)
self:ClearFocus()
if text ~= value then
apply(row.entry.name, text)
end
end)
row.value:HookScript("OnEditFocusLost", function(self)
self:SetText(tostring(read(row.entry.name) or ""))
self:SetCursorPosition(0)
end)
row.value:HookScript("OnEnter", function() enterRow(row) end)
row.value:HookScript("OnLeave", function() leaveRow(row) end)
row.range = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
row.range:SetPoint("RIGHT", row.value, "LEFT", -GAP, 0)
row.range:SetJustifyH("RIGHT")
row.range:Hide()
local ok, check = pcall(CreateFrame, "CheckButton", nil, row, "UICheckButtonTemplate")
if not ok then
check = CreateFrame("CheckButton", nil, row)
check:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
check:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
check:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
check:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")
check:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
end
check:SetSize(26, 26)
check:SetPoint("CENTER", row.value, "CENTER", 0, 0)
check:SetScript("OnClick", function(self)
local on = self:GetChecked() and true or false
PlaySound(on and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
apply(row.entry.name, on and "1" or "0")
end)
check:HookScript("OnEnter", function() enterRow(row) end)
check:HookScript("OnLeave", function() leaveRow(row) end)
check:Hide()
row.check = check
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
row.name:SetPoint("TOPLEFT", TEXT_LEFT, -6)
row.name:SetPoint("RIGHT", row.value, "LEFT", -GAP - 6, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.help = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
row.help:SetPoint("TOPLEFT", TEXT_LEFT, -23)
row.help:SetPoint("RIGHT", row.value, "LEFT", -GAP - 6, 0)
row.help:SetJustifyH("LEFT")
row.help:SetWordWrap(false)
row:SetScript("OnEnter", enterRow)
row:SetScript("OnLeave", leaveRow)
end
local function showParts(row, shown)
row.star:SetShown(shown)
row.lock:SetShown(shown)
row.value:SetShown(shown)
if not shown then
row.check:Hide()
end
if not shown then
row.range:Hide()
end
row.reset:SetShown(shown)
row.name:SetShown(shown)
row.help:SetShown(shown)
row.header:SetShown(not shown)
end
local function paintBox(row)
local flash = (flashUntil[row.entry.key] or 0) > GetTime()
local r, g, b = 1, 1, 1
if flash then
r, g, b = 1, 0.3, 0.3
end
row.value:SetTextColor(r, g, b)
for _, key in ipairs({ "Left", "Middle", "Right" }) do
local part = row.value[key]
if part and part.SetVertexColor then
part:SetVertexColor(r, g, b)
end
end
end
local function isBit(text)
local number = text ~= nil and tonumber(text)
return number == 0 or number == 1
end
local function isToggle(value, default)
return isBit(value) and (default == nil or isBit(default))
end
local function initRow(row, entry)
if not row.value then
buildRow(row)
end
if entry.header then
row.entry = nil
showParts(row, false)
row.header:SetText(entry.header)
return
end
showParts(row, true)
row.entry = entry
paintStar(row)
paintLock(row)
paintBox(row)
local value, default, flags = read(entry.name)
local changed = default ~= nil and value ~= default
if entry.title then
row.name:SetText(format("%s  |cff808080%s|r", entry.title, entry.name))
else
row.name:SetText(entry.name)
end
if flags.readOnly then
row.name:SetTextColor(0.5, 0.5, 0.5)
elseif changed then
row.name:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
else
row.name:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
end
row.help:SetText(entry.help)
if not row.value:HasFocus() then
row.value:SetText(tostring(value or ""))
row.value:SetCursorPosition(0)
end
if row.value.SetEnabled then
row.value:SetEnabled(not flags.readOnly)
end
local toggle = entry.bool
if toggle == nil then
toggle = isToggle(value, default)
end
row.value:SetShown(not toggle)
row.check:SetShown(toggle)
local ranged = not toggle and entry.min ~= nil and entry.max ~= nil
row.range:SetShown(ranged)
local edge = ranged and row.range or row.value
if ranged then
row.range:SetText(format(L.CONSOLEVARIABLES_RANGE, number(entry.min), number(entry.max)))
end
row.name:SetPoint("RIGHT", edge, "LEFT", -GAP - 6, 0)
row.help:SetPoint("RIGHT", edge, "LEFT", -GAP - 6, 0)
if toggle then
row.check:SetChecked((tonumber(value) or 0) ~= 0)
row.check:SetEnabled(not flags.readOnly)
end
row.reset:SetEnabled(changed and not flags.readOnly)
end
local SNAPSHOT_GAP = 14
local BUTTON_GAP = 4
local function buildSnapshot(list)
local width = list:GetWidth()
local box = CreateFrame("Frame", nil, list)
box:SetSize(width, 22 + BUTTON_GAP + 22 + 20)
local saveButton = ns.Frames.Button(box, L.CONSOLEVARIABLES_SAVE, width, internal.Save)
saveButton:SetPoint("TOPLEFT", 0, 0)
ns.SettingsKit.AddTooltip(saveButton, L.CONSOLEVARIABLES_SAVE, L.CONSOLEVARIABLES_SAVE_DESC)
ui.restore = ns.Frames.Button(box, L.CONSOLEVARIABLES_RESTORE, width, internal.Restore)
ui.restore:SetPoint("TOPLEFT", saveButton, "BOTTOMLEFT", 0, -BUTTON_GAP)
ui.restore:SetMotionScriptsWhileDisabled(true)
ns.SettingsKit.AddTooltip(ui.restore, L.CONSOLEVARIABLES_RESTORE, L.CONSOLEVARIABLES_RESTORE_DESC)
ui.savedText = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ui.savedText:SetPoint("TOPLEFT", ui.restore, "BOTTOMLEFT", 2, -6)
ui.savedText:SetPoint("RIGHT", -2, 0)
ui.savedText:SetJustifyH("LEFT")
ui.savedText:SetWordWrap(false)
ns.SettingsKit.AddEntry(list, box, nil, SNAPSHOT_GAP)
end
local onCVarUpdate = ns.Frames.Coalesce(refresh, nil, module)
function module:BuildPage(frame)
loadAll()
ui = { groupRows = {} }
local title = ns.SettingsKit.AddPageTitle(frame, module.title)
local split = ns.SettingsKit.NewSplit(frame, LIST_WIDTH, true)
ui.search = ns.SettingsKit.AddSearchBox(frame, nil, L.CONSOLEVARIABLES_SEARCH, function(text)
local starting = search == "" and text ~= ""
search = text
if starting and selected ~= "all" then
choose("all")
else
refresh()
end
end)
if ui.search then
ui.search:SetText(search)
end
local note = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
note:SetPoint("LEFT", title, "RIGHT", 14, -1)
if ui.search then
note:SetPoint("RIGHT", ui.search, "LEFT", -14, 0)
end
note:SetJustifyH("LEFT")
note:SetWordWrap(false)
note:SetText(L.CONSOLEVARIABLES_ON_OFF)
for _, group in ipairs(groups) do
local row = newGroupRow(split.list, group)
ui.groupRows[#ui.groupRows + 1] = row
ns.SettingsKit.AddEntry(split.list, row, group.shown)
end
ui.list = split.list
buildSnapshot(split.list)
ns.SettingsKit.Layout(split.list)
local scrollBox = split.pane
ui.scrollBox = scrollBox
ui.empty = scrollBox:CreateFontString(nil, "OVERLAY", "GameFontDisable")
ui.empty:SetPoint("TOPLEFT", 6, -6)
ui.empty:SetPoint("RIGHT", -6, 0)
ui.empty:SetJustifyH("LEFT")
ui.empty:Hide()
local view = CreateScrollBoxListLinearView()
view:SetElementExtentCalculator(function(_, entry)
return entry.header and HEADER_HEIGHT or ROW_HEIGHT
end)
view:SetElementInitializer("Frame", initRow)
ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, split.scrollBar, view)
if not selected then
selected = next(module.db.favorites) and "favorites" or (popularCount > 0 and "popular")
or "all"
end
self:HookScript(frame, "OnShow", function()
self:On("CVAR_UPDATE", onCVarUpdate)
refresh()
end)
frame:HookScript("OnHide", function() self:Off("CVAR_UPDATE", onCVarUpdate) end)
if frame:IsShown() then
self:On("CVAR_UPDATE", onCVarUpdate)
end
choose(selected)
end
local function openWith(text)
search = text
if text ~= "" then
selected = "all"
end
if ui then
if ui.search then
ui.search:SetText(text)
end
choose(selected)
end
if not ns.OpenSettings(module.name) then
ns.Print(L.CONSOLEVARIABLES_NO_PAGE)
end
end
ns.AddCommand("cvar", "[search]", L.CONSOLEVARIABLES_COMMAND, function(rest)
openWith(strtrim(rest))
end, module.name)
module.actions = module.actions or {}
module.actions[#module.actions + 1] = ns.Slash.MacroAction(L.CONSOLEVARIABLES_MACRO_WHAT, "CVars - MFS", "INV_Gizmo_01",
"/mfs cvar")
