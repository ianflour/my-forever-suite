local _, ns = ...
local format, ipairs, pairs, sort, tinsert, tremove, tonumber, wipe = string.format, ipairs, pairs, table.sort, tinsert, tremove, tonumber, wipe
local CreateFrame, UIParent, GameTooltip, UnitGUID, UnitName, UnitClass, UnitLevel = CreateFrame, UIParent, GameTooltip, UnitGUID, UnitName, UnitClass, UnitLevel
local C_Item, GetCursorInfo, ClearCursor = C_Item, GetCursorInfo, ClearCursor
local L = ns.L
local Frames, Colors = ns.Frames, ns.Colors
-- Wishlist: items each character wants, in one window with a tab for every character
-- that has logged in with the module on. Kept for the whole account, so any character's
-- list can be read and changed from any other. Shift-click or drag an item in to add it.
local module = ns.NewModule("Wishlist", L.WISHLIST_DESC, {
enabled = false,
tooltip = true,
drops = true,
characters = {},
layout = {},
})
module.title = L.WISHLIST_TITLE
module.category = "items"
module.added = "1.11.0"
module.options = {
{ key = "tooltip", name = L.WISHLIST_TOOLTIP, description = L.WISHLIST_TOOLTIP_DESC },
{ key = "drops", name = L.WISHLIST_DROPS, description = L.WISHLIST_DROPS_DESC, added = "1.12.0" },
}
local ROW_HEIGHT, TAB_GAP, TABS_LEFT, TABS_TOP = 24, 4, 60, -24
local window, selected
local refresh
-- our labels on GroupLootFrameN, kept here so no field is written on Blizzard's frames
local wishLabels = setmetatable({}, { __mode = "k" })
local function me()
return UnitGUID("player")
end
-- This character's entry, made or brought up to date.
local function remember()
local guid = me()
if not guid then
return
end
local entry = module.db.characters[guid] or { items = {} }
entry.name = UnitName("player") or entry.name
entry.class = select(2, UnitClass("player")) or entry.class
entry.level = UnitLevel("player") or entry.level
entry.items = type(entry.items) == "table" and entry.items or {}
module.db.characters[guid] = entry
return entry
end
-- Characters in tab order: this one first, then by name.
local function characters()
local list, mine = {}, me()
for guid, entry in pairs(module.db.characters) do
if type(entry) == "table" and entry.name then
list[#list + 1] = { guid = guid, entry = entry, mine = guid == mine }
end
end
sort(list, function(a, b)
if a.mine ~= b.mine then
return a.mine
end
return (a.entry.name or "") < (b.entry.name or "")
end)
return list
end
local function coloredName(entry)
local color = entry.class and Colors.ClassToken and Colors.ClassToken(entry.class)
if type(color) == "table" and color.WrapTextInColorCode then
return color:WrapTextInColorCode(entry.name)
end
local classColor = entry.class and C_ClassColor and C_ClassColor.GetClassColor(entry.class)
return classColor and classColor:WrapTextInColorCode(entry.name) or entry.name
end
-- Item names the game hasn't seen yet: atlas1000's data addon (loot items, loaded on demand) has
-- them; it's read once, into a lower-case name index, the first time a name isn't known.
local nameIndex
local function namesData()
if nameIndex then
return nameIndex
end
nameIndex = { exact = {}, list = {} }
local C = _G.C_AddOns
local data = rawget(_G, "Atlas1000Data")
if not (data and data.Items) and C and C.LoadAddOn then
pcall(C.LoadAddOn, "atlas1000_Data")
data = rawget(_G, "Atlas1000Data")
end
local items = type(data) == "table" and data.Items
if type(items) ~= "table" then
return nameIndex
end
for id, row in pairs(items) do
-- rows are "quality:itemLevel:reqLevel:name"
local quality, level, name
if type(row) == "string" then
quality, level, name = row:match("^(%d+):(%d+):%d+:(.+)$")
end
if name then
local key = name:lower()
local best = nameIndex.exact[key]
quality, level = tonumber(quality), tonumber(level)
-- same name twice: the better copy (the one players roll on)
if not best or quality > best.quality or (quality == best.quality and level > best.level) then
nameIndex.exact[key] = { id = id, quality = quality, level = level, name = name }
end
end
end
for key, entry in pairs(nameIndex.exact) do
nameIndex.list[#nameIndex.list + 1] = { key = key, entry = entry }
end
return nameIndex
end
module.internal = module.internal or {}
module.internal.ResetNames = function()
nameIndex = nil
end
-- An item ID from a name: an exact name (any case), else the only name that contains the text.
-- Returns nil plus up to MAX_MATCHES names when several match.
local MAX_MATCHES = 3
local function idByName(text)
local data = namesData()
local key = text:lower()
local exact = data.exact[key]
if exact then
return exact.id
end
local found = {}
for _, row in ipairs(data.list) do
if row.key:find(key, 1, true) then
found[#found + 1] = row.entry
end
end
if #found == 1 then
return found[1].id
end
sort(found, function(a, b)
return a.name < b.name
end)
local names = {}
for i = 1, math.min(MAX_MATCHES, #found) do
names[i] = found[i].name
end
return nil, #found, names
end
module.internal.IdByName = idByName
local function itemIDFrom(text)
if type(text) == "number" then
return text
end
text = strtrim(text or "")
if text == "" then
return
end
local id = tonumber(text:match("item:(%d+)") or text:match("^#?(%d+)$"))
if id then
return id
end
-- the game knows names of items it has seen; others come from atlas1000's names
id = C_Item.GetItemInfoInstant and C_Item.GetItemInfoInstant(text)
if id then
return id
end
return idByName(text:gsub("^%[(.-)%]$", "%1"))
end
module.internal.ItemIDFrom = itemIDFrom
-- Tells other addons (the API's WISHLIST_CHANGED) that a list changed.
local function changed()
if ns.API and ns.API.Fire then
ns.API.Fire("WISHLIST_CHANGED")
end
end
local function has(entry, id)
for i, item in ipairs(entry.items) do
if item.id == id then
return i
end
end
end
-- Adds an item (link, ID, name, or itemID) to a character's list. Returns true when added.
local function add(guid, what)
local entry = module.db.characters[guid]
local id, count, names = itemIDFrom(what)
if not (entry and id) then
if count and count > 1 then
Frames.ErrorMessage(format(L.WISHLIST_SEVERAL, count, table.concat(names, ", ")
.. (count > #names and ", ..." or "")))
else
Frames.ErrorMessage(L.WISHLIST_UNKNOWN)
end
return false
end
if has(entry, id) then
Frames.InfoMessage(format(L.WISHLIST_ALREADY, entry.name))
return false
end
entry.items[#entry.items + 1] = { id = id, added = time() }
if refresh then
refresh()
end
changed()
return true
end
module.Add = add
local function remove(guid, id)
local entry = module.db.characters[guid]
local i = entry and has(entry, id)
if i then
tremove(entry.items, i)
refresh()
changed()
return true
end
end
module.Remove = remove
-- Whether a character's list has an item.
function module.Has(guid, id)
local entry = module.db.characters[guid]
return entry and type(entry.items) == "table" and has(entry, id) ~= nil or false
end
local function move(guid, id, to)
local entry, target = module.db.characters[guid], module.db.characters[to]
local i = entry and target and has(entry, id)
if not i then
return
end
local item = tremove(entry.items, i)
if not has(target, id) then
target.items[#target.items + 1] = item
end
refresh()
changed()
end
local function shift(guid, id, step)
local entry = module.db.characters[guid]
local i = entry and has(entry, id)
local j = i and i + step
if j and j >= 1 and j <= #entry.items then
entry.items[i], entry.items[j] = entry.items[j], entry.items[i]
refresh()
end
end
local function itemText(id)
local name, _, quality = C_Item.GetItemInfo(id)
if not name then
if C_Item.RequestLoadItemDataByID then
C_Item.RequestLoadItemDataByID(id)
end
return format(L.WISHLIST_LOADING, id)
end
local r, g, b = C_Item.GetItemQualityColor(quality or 1)
return Colors.Code(r, g, b) .. name .. "|r"
end
local function linkOf(id)
local _, link = C_Item.GetItemInfo(id)
return link
end
---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local function rowMenu(row)
local data = row.data
ns.Menus.Open(row, function(_, root)
root:CreateTitle(itemText(data.id))
root:CreateButton(L.WISHLIST_NOTE, function()
ns.Prompt("MFS_WISHLIST_NOTE", L.WISHLIST_NOTE_PROMPT, data.item.note or "", function(text)
text = strtrim(text or "")
data.item.note = text ~= "" and text:sub(1, 120) or nil
refresh()
end)
end)
local others = {}
for _, c in ipairs(characters()) do
if c.guid ~= data.guid then
others[#others + 1] = c
end
end
if #others > 0 then
local sub = root:CreateButton(L.WISHLIST_MOVE)
for _, c in ipairs(others) do
sub:CreateButton(coloredName(c.entry), function()
move(data.guid, data.id, c.guid)
end)
end
end
if data.index > 1 then
root:CreateButton(L.WISHLIST_UP, function()
shift(data.guid, data.id, -1)
end)
end
if data.index < data.total then
root:CreateButton(L.WISHLIST_DOWN, function()
shift(data.guid, data.id, 1)
end)
end
root:CreateDivider()
root:CreateButton(L.WISHLIST_REMOVE, function()
remove(data.guid, data.id)
end)
end)
end
local function initRow(row, data)
if not row.icon then
row:SetHeight(ROW_HEIGHT)
row:EnableMouse(true)
row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
row.highlight:SetAllPoints()
row.highlight:SetColorTexture(1, 1, 1, 0.08)
row.stripe = row:CreateTexture(nil, "BACKGROUND")
row.stripe:SetAllPoints()
row.stripe:SetColorTexture(1, 1, 1, 0.03)
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(ROW_HEIGHT - 4, ROW_HEIGHT - 4)
row.icon:SetPoint("LEFT", 4, 0)
row.remove = CreateFrame("Button", nil, row)
row.remove:SetSize(14, 14)
row.remove:SetPoint("RIGHT", -6, 0)
row.remove:SetNormalTexture("Interface\\Buttons\\UI-StopButton")
row.remove:SetHighlightTexture("Interface\\Buttons\\UI-StopButton", "ADD")
row.remove:SetScript("OnClick", function(self)
local d = self:GetParent().data
remove(d.guid, d.id)
end)
row.remove:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.WISHLIST_REMOVE)
GameTooltip:Show()
end)
row.remove:SetScript("OnLeave", GameTooltip_Hide)
row.count = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
row.count:SetPoint("RIGHT", row.remove, "LEFT", -8, 0)
row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
row.name:SetPoint("RIGHT", row.count, "LEFT", -6, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetItemByID(self.data.id)
if self.data.item.note then
GameTooltip:AddLine(" ")
GameTooltip:AddLine(self.data.item.note, 1, 1, 1, true)
end
GameTooltip:Show()
end)
row:SetScript("OnLeave", GameTooltip_Hide)
row:SetScript("OnClick", function(self, button)
local link = linkOf(self.data.id)
if button == "LeftButton" and link and HandleModifiedItemClick and HandleModifiedItemClick(link) then
return
end
if button == "RightButton" or button == "LeftButton" then
rowMenu(self)
end
end)
row:SetScript("OnReceiveDrag", function()
window.receive()
end)
end
row.data = data
row.stripe:SetShown(data.index % 2 == 0)
row.icon:SetTexture(C_Item.GetItemIconByID(data.id) or 134400)
local note = data.item.note and ("  |cff999999" .. data.item.note .. "|r") or ""
row.name:SetText(itemText(data.id) .. note)
-- How many this character has (bags and bank), only on its own tab.
local count = data.mine and C_Item.GetItemCount and C_Item.GetItemCount(data.id, true) or 0
row.count:SetText(count > 0 and ("|cff20ff20" .. format(L.WISHLIST_HAVE, count) .. "|r") or "")
end
local function tabMenu(tab)
local c = tab.character
if not c or c.mine then
return
end
ns.Menus.Open(tab, function(_, root)
root:CreateTitle(coloredName(c.entry))
root:CreateButton(L.WISHLIST_FORGET, function()
ns.Confirm("MFS_WISHLIST_FORGET", L.WISHLIST_FORGET_CONFIRM, function()
module.db.characters[c.guid] = nil
if selected == c.guid then
selected = me()
end
refresh()
end, c.entry.name)
end)
end)
end
local function newTab(f, i)
local ok, tab = pcall(CreateFrame, "Button", "MyForeverSuiteWishlistTab" .. i, f, "PanelTopTabButtonTemplate")
if not (ok and tab) then
tab = CreateFrame("Button", "MyForeverSuiteWishlistTab" .. i, f, "UIPanelButtonTemplate")
tab:SetHeight(22)
end
tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
tab:SetScript("OnClick", function(self, button)
if button == "RightButton" then
tabMenu(self)
return
end
selected = self.character.guid
refresh()
end)
tab:SetScript("OnEnter", function(self)
local c = self.character
GameTooltip:SetOwner(self, "ANCHOR_TOP")
GameTooltip:SetText(coloredName(c.entry))
if c.entry.level then
GameTooltip:AddLine(format(L.WISHLIST_TAB_LEVEL, c.entry.level), 1, 1, 1)
end
GameTooltip:AddLine(format(L.WISHLIST_TAB_COUNT, #c.entry.items), 1, 1, 1)
if not c.mine then
GameTooltip:AddLine(L.WISHLIST_TAB_HINT, 0.6, 0.6, 0.6)
end
GameTooltip:Show()
end)
tab:SetScript("OnLeave", GameTooltip_Hide)
return tab
end
local function selectTab(tab, on)
if PanelTemplates_SelectTab and tab.Text then
if on then
PanelTemplates_SelectTab(tab)
else
PanelTemplates_DeselectTab(tab)
end
elseif on then
tab:LockHighlight()
else
tab:UnlockHighlight()
end
end
-- Lays the tabs out in rows across the top; returns how far down they reach.
local function layoutTabs(list)
local f = window
local width = f:GetWidth() - TABS_LEFT - 12
local x, y, rowHeight = 0, 0, 0
for i, c in ipairs(list) do
local tab = f.tabs[i] or newTab(f, i)
f.tabs[i] = tab
tab.character = c
tab:SetText(coloredName(c.entry) .. " |cff999999(" .. #c.entry.items .. ")|r")
if PanelTemplates_TabResize and tab.Text then
PanelTemplates_TabResize(tab, 12, nil, 60, 150)
else
tab:SetWidth(math.min(150, (tab:GetFontString() and tab:GetFontString():GetStringWidth() or 60) + 24))
end
local w, h = tab:GetWidth(), tab:GetHeight()
if h <= 0 then
h = 30
end
rowHeight = math.max(rowHeight, h - 4)
if x > 0 and x + w > width then
x, y = 0, y + rowHeight
end
tab:ClearAllPoints()
tab:SetPoint("TOPLEFT", f, "TOPLEFT", TABS_LEFT + x, TABS_TOP - y)
tab:Show()
selectTab(tab, c.guid == selected)
x = x + w + TAB_GAP
end
for i = #list + 1, #f.tabs do
f.tabs[i]:Hide()
end
return -TABS_TOP + y + rowHeight
end
refresh = function()
if not (window and window:IsShown()) then
return
end
remember()
local list = characters()
if not (selected and module.db.characters[selected]) then
selected = me()
end
local bottom = layoutTabs(list)
window.inset:SetPoint("TOPLEFT", window, "TOPLEFT", 4, -bottom + 2)
local entry = module.db.characters[selected]
local rows = {}
if entry then
for i, item in ipairs(entry.items) do
rows[i] = { guid = selected, id = item.id, item = item, index = i, total = #entry.items,
mine = selected == me() }
end
end
window.box:SetDataProvider(CreateDataProvider(rows), ScrollBoxConstants.RetainScrollPosition)
window.empty:SetShown(#rows == 0)
window.empty:SetText(entry and format(L.WISHLIST_EMPTY, coloredName(entry)) or "")
end
module.Refresh = function()
if refresh then
refresh()
end
end
local refreshSoon = Frames.Coalesce(function()
refresh()
end, 0.2, module)
local function newWindow()
local f = Frames.PortraitWindow("MyForeverSuiteWishlist", L.WISHLIST_TITLE, {
width = 400, height = 460, resize = { 340, 260, 900, 1000 }, strata = "HIGH",
layout = function()
return module.db.layout
end,
})
if f.Inset then
f.Inset:Hide()
end
f.tabs = {}
local inset = Frames.Inset(f)
inset:SetPoint("TOPLEFT", 4, -60)
inset:SetPoint("BOTTOMRIGHT", -6, 30)
f.inset = inset
local box = CreateFrame("Frame", nil, inset, "WowScrollBoxList")
box:SetPoint("TOPLEFT", 4, -4)
box:SetPoint("BOTTOMRIGHT", -22, 4)
local bar = CreateFrame("EventFrame", nil, inset, "MinimalScrollBar")
bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 6, 0)
bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 6, 0)
local view = CreateScrollBoxListLinearView()
view:SetElementExtent(ROW_HEIGHT)
view:SetElementInitializer("Button", initRow)
ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
if ScrollUtil.AddManagedScrollBarVisibilityBehavior then
ScrollUtil.AddManagedScrollBarVisibilityBehavior(box, bar)
end
f.box = box
local empty = inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
empty:SetPoint("LEFT", 20, 0)
empty:SetPoint("RIGHT", -20, 0)
empty:SetWordWrap(true)
f.empty = empty
-- Add box along the bottom: shift-click an item while it has focus, type a name or ID, or drag one in.
local addButton = Frames.Button(f, L.WISHLIST_ADD, 70)
addButton:SetPoint("BOTTOMRIGHT", -8, 5)
local edit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
edit:SetHeight(20)
edit:SetPoint("BOTTOMLEFT", 14, 6)
edit:SetPoint("RIGHT", addButton, "LEFT", -8, 0)
edit:SetAutoFocus(false)
edit:SetScript("OnEscapePressed", edit.ClearFocus)
local hint = edit:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
hint:SetPoint("LEFT", 2, 0)
hint:SetPoint("RIGHT", -2, 0)
hint:SetJustifyH("LEFT")
hint:SetText(L.WISHLIST_ADD_HINT)
local function updateHint()
hint:SetShown(edit:GetText() == "" and not edit:HasFocus())
end
edit:HookScript("OnEditFocusGained", updateHint)
edit:HookScript("OnEditFocusLost", updateHint)
edit:HookScript("OnTextChanged", updateHint)
local function submit()
if add(selected, edit:GetText()) then
edit:SetText("")
end
edit:ClearFocus()
end
edit:SetScript("OnEnterPressed", submit)
addButton:SetScript("OnClick", submit)
f.edit = edit
f.receive = function()
local kind, id = GetCursorInfo()
if kind == "item" and id then
ClearCursor()
add(selected, id)
end
end
for _, target in ipairs({ f, inset, box, edit }) do
target:SetScript("OnReceiveDrag", f.receive)
if target ~= edit then
target:HookScript("OnMouseUp", function()
if GetCursorInfo() == "item" then
f.receive()
end
end)
end
end
f:HookScript("OnShow", function()
module:On("GET_ITEM_INFO_RECEIVED", refreshSoon)
module:On("BAG_UPDATE_DELAYED", refreshSoon)
refresh()
end)
f:HookScript("OnHide", function()
module:Off("GET_ITEM_INFO_RECEIVED", refreshSoon)
module:Off("BAG_UPDATE_DELAYED", refreshSoon)
f.edit:ClearFocus()
end)
f:HookScript("OnSizeChanged", refreshSoon)
f:Hide()
return f
end
local function toggle()
if not module.enabled then
return
end
window = window or newWindow()
if window:IsShown() then
window:Hide()
return
end
selected = me()
window:Show()
end
module.Toggle = toggle
-- Shift-clicking an item while the add box has focus adds it straight away.
local function onInsertLink(link)
if window and window:IsShown() and window.edit:HasFocus() and type(link) == "string" and link:find("item:", 1, true) then
window.edit:SetText("")
add(selected, link)
end
end
-- The characters that want an item (ID or link): their colored names, or nil.
local function wantedBy(what)
local id = itemIDFrom(what)
if not id then
return nil
end
local names = {}
for _, c in ipairs(characters()) do
if has(c.entry, id) then
names[#names + 1] = coloredName(c.entry)
end
end
return #names > 0 and names or nil
end
module.WantedBy = wantedBy

-- Drops: a wished-for item up for a roll or in the loot window is called out in chat, with a
-- sound, and the roll frame gets a line saying who wants it. The Loot Log marks it too.
local announced = {}
local function callOut(link, names)
if announced[link] and GetTime() - announced[link] < 5 then
return
end
announced[link] = GetTime()
local text = format(L.WISHLIST_DROPPED, link, table.concat(names, ", "))
ns.Print(text)
if RaidNotice_AddMessage and RaidWarningFrame and ChatTypeInfo and ChatTypeInfo.RAID_WARNING then
RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo.RAID_WARNING)
end
if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
PlaySound(SOUNDKIT.RAID_WARNING, "Master")
end
end
local function markRolls()
for i = 1, (NUM_GROUP_LOOT_FRAMES or 4) do
local frame = _G["GroupLootFrame" .. i]
if frame then
local names = frame:IsShown() and frame.rollID and GetLootRollItemLink
and wantedBy(GetLootRollItemLink(frame.rollID))
local label = wishLabels[frame]
if names and not label then
label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
label:SetPoint("BOTTOM", frame, "TOP", 0, 2)
-- many names wrap to a second line instead of running past the roll frame
label:SetWidth(frame:GetWidth())
label:SetMaxLines(2)
label:SetTextColor(1, 0.5, 1)
wishLabels[frame] = label
end
if label then
label:SetText(names and format(L.WISHLIST_TOOLTIP_LINE, table.concat(names, ", ")) or "")
label:SetShown(names ~= nil)
end
end
end
end
local function onRoll(_, rollID)
local link = rollID and GetLootRollItemLink and GetLootRollItemLink(rollID)
local names = link and wantedBy(link)
if names then
callOut(link, names)
end
C_Timer.After(0, markRolls)
end
local function onLootOpened()
for slot = 1, (GetNumLootItems and GetNumLootItems() or 0) do
local link = GetLootSlotLink(slot)
local names = link and wantedBy(link)
if names then
callOut(link, names)
end
end
end
-- Item tooltips: which characters want this item.
local function addTooltip(tooltip, data)
if not (module.enabled and module.db.tooltip) then
return
end
local id = ns.ItemTooltip.ItemID(data)
if not id then
return
end
local names = {}
for _, c in ipairs(characters()) do
if has(c.entry, id) then
names[#names + 1] = coloredName(c.entry)
end
end
if #names > 0 then
local color = HIGHLIGHT_FONT_COLOR
tooltip:AddLine(format(L.WISHLIST_TOOLTIP_LINE, table.concat(names, ", ")), color.r, color.g, color.b, true)
end
end
function module:OnEnable()
remember()
self:On("PLAYER_ENTERING_WORLD", remember)
self:On("PLAYER_LEVEL_UP", remember)
self:Hook("ChatEdit_InsertLink", onInsertLink)
ns.ItemTooltip.OnInfo(addTooltip, module)
self:On("START_LOOT_ROLL", function(...) if module.db.drops then onRoll(...) end end)
self:On("LOOT_OPENED", function() if module.db.drops then onLootOpened() end end)
self:On("CANCEL_LOOT_ROLL", function() C_Timer.After(0, markRolls) end)
ns.Wishlist = module
ns.Slash.Add("MFSWISHLIST", "/wishlist", toggle, L.WISHLIST_SLASH_HELP)
end
function module:OnDisable()
if ns.Wishlist == module then
ns.Wishlist = nil
end
ns.Slash.Remove("MFSWISHLIST", "/wishlist")
if window then
window:Hide()
end
end
module.actions = {
{ name = L.WISHLIST_OPEN, button = L.WISHLIST_OPEN_BUTTON, description = L.WISHLIST_OPEN_DESC, fn = toggle },
{ name = L.WISHLIST_MACRO, button = L.SLASH_MACRO_BUTTON, description = L.WISHLIST_MACRO_DESC,
fn = function() ns.Slash.PickupMacro(L.WISHLIST_MACRO_NAME, "INV_Scroll_03", "/wishlist") end },
}
