local _, suite = ...
local ns = suite.BetterStats
local G = ns.FoofiGuard
local SIZES = {
normal  = { header = 40, row = 23, icon = 24 },
medium  = { header = 34, row = 19, icon = 18 },
compact = { header = 28, row = 16, icon = 14 },
}
local MARKERS = {
plus  = { open = "common-button-list-minus", closed = "common-button-list-plus" },
arrow = { open = "campaign_headericon_open", closed = "campaign_headericon_closed" },
}
local MARKER_MAX = 16
local pane
local holder, scrollBox, scrollBar, note
local refreshQueued = false
local failed = false
local lastError
local listedKeys = {}
local function BlizzardSectionKey(name)
for _, section in ipairs(ns.SECTIONS) do
if section.blizzardName and _G[section.blizzardName] == name then return section.key end
end
return "blizzard:" .. tostring(name)
end
local function CopyRow(row)
local copy = {}
for key, value in pairs(row) do copy[key] = value end
copy.shouldRemove = nil
return copy
end
local function ReadBlizzardSections()
local sections, order, current = {}, {}, nil
for _, data in ipairs(pane.elementData or {}) do
if data.isHeader then
local key = BlizzardSectionKey(data.name)
current = { name = data.name, rows = {} }
sections[key] = current
table.insert(order, key)
elseif current and not data.shouldRemove then
table.insert(current.rows, CopyRow(data))
end
end
return sections, order
end
local function BuildList()
local blizzard, blizzardOrder = ReadBlizzardSections()
local list, placed, keys = {}, {}, {}
local function AddSection(key, name, rows)
placed[key] = true
if not rows or #rows == 0 or not ns.IsSectionShown(key) then return end
table.insert(keys, key)
local collapsed = ns.db.collapsed[key] == true
table.insert(list, { isHeader = true, name = ns.HeaderText(name, collapsed, #rows), sectionKey = key,
collapsed = collapsed })
if collapsed then return end
for index, row in ipairs(rows) do
row.isHeader = false
row.statIndex = index
table.insert(list, row)
end
end
local function AddOurs(section)
local rows = ns.BuildSection(section.key)
for _, row in ipairs(rows or {}) do row.bcsAdded = true end
AddSection(section.key, ns.SectionLabel(section), rows)
end
local function AddUnplacedOfOurs()
for _, section in ipairs(ns.SECTIONS) do
if not section.blizzardName and not placed[section.key] then AddOurs(section) end
end
end
for _, key in ipairs(blizzardOrder) do
if key == "resistances" then AddUnplacedOfOurs() end
AddSection(key, blizzard[key].name, blizzard[key].rows)
for _, section in ipairs(ns.SECTIONS) do
if section.after == key then AddOurs(section) end
end
end
AddUnplacedOfOurs()
listedKeys = keys
return list
end
function ns.HeaderText(name, collapsed, count)
if collapsed and ns.db.foldedCount and count and count > 0 then
return string.format("%s %s(%d)%s", tostring(name), GRAY_FONT_COLOR_CODE or "|cff808080", count,
FONT_COLOR_CODE_CLOSE or "|r")
end
return name
end
function ns.Size()
return SIZES[ns.db.rowSize] or SIZES.normal
end
local function HasAtlas(name)
return not (C_Texture and C_Texture.GetAtlasInfo) or C_Texture.GetAtlasInfo(name) ~= nil
end
local function Header_OnMouseUp(self, button)
if button ~= "LeftButton" or not self.sectionKey then return end
if IsShiftKeyDown() then
ns.FocusSection(self.sectionKey)
else
ns.ToggleCollapsed(self.sectionKey)
end
end
local function Header_OnEnter(self)
self.collapseIcon:SetAlpha(1)
end
local function Header_OnLeave(self)
self.collapseIcon:SetAlpha(0.6)
end
Header_OnMouseUp = G.Wrap(Header_OnMouseUp, "header click")
Header_OnEnter = G.Wrap(Header_OnEnter, "header OnEnter")
Header_OnLeave = G.Wrap(Header_OnLeave, "header OnLeave")
local function SetMarker(icon, collapsed)
local style = MARKERS[ns.db.marker]
if not style then
icon:Hide()
return
end
local atlas = collapsed and style.closed or style.open
if not HasAtlas(atlas) then atlas = collapsed and MARKERS.plus.closed or MARKERS.plus.open end
icon:SetAtlas(atlas, true)
local width, height = icon:GetSize()
if height and height > MARKER_MAX then
icon:SetSize(width * MARKER_MAX / height, MARKER_MAX)
end
icon:ClearAllPoints()
if ns.db.markerSide == "right" then
icon:SetPoint("RIGHT", -14, 1)
else
icon:SetPoint("LEFT", 14, 1)
end
icon:SetAlpha(0.6)
icon:Show()
end
local function StyleHeader(frame)
if frame.Background then frame.Background:SetShown(ns.db.headerArt ~= "none") end
local title = frame.Title
if title then
title:SetFontObject(ns.db.textSize == "small" and GameFontHighlightSmall or GameFontHighlight)
title:SetTextColor(ns.ColorOf(ns.db.headerColor))
end
end
local function InitHeader(frame, data)
frame:Init(data)
if not frame.collapseIcon then
frame.collapseIcon = frame:CreateTexture(nil, "OVERLAY")
frame:EnableMouse(true)
frame:SetScript("OnMouseUp", Header_OnMouseUp)
frame:SetScript("OnEnter", Header_OnEnter)
frame:SetScript("OnLeave", Header_OnLeave)
end
frame.sectionKey = data.sectionKey
SetMarker(frame.collapseIcon, data.collapsed)
StyleHeader(frame)
end
ns.InitHeader = InitHeader
local function ApplySize(frame, data)
local size = ns.Size()
local normal = size == SIZES.normal
if frame.Background then
frame.defaultBackgroundHeight = frame.defaultBackgroundHeight or frame.Background:GetHeight()
frame.Background:SetHeight(normal and frame.defaultBackgroundHeight or size.row)
end
if frame.Icon and frame.Icon:IsShown() then
if data.texture or not normal then frame.Icon:SetSize(size.icon, size.icon) end
end
end
local function RowStyled(data)
local db = ns.db
return db.textSize == "small" or db.labelColor ~= "gold" or db.valueColor ~= "white"
or (db.markAdded and data.bcsAdded == true)
end
local function UnstyleRow(frame)
if not frame.bcsStyled then return end
frame.bcsStyled = nil
frame.Label:SetFontObject(GameFontNormal)
frame.Label:SetTextColor(1, 0.82, 0)
frame.Value:SetFontObject(GameFontHighlight)
frame.Value:SetTextColor(1, 1, 1)
end
local function StyleRow(frame, data)
local stripes = ns.db.stripes
if frame.Background and stripes ~= "alternate" then frame.Background:SetShown(stripes == "all") end
if not RowStyled(data) then return end
frame.bcsStyled = true
local small = ns.db.textSize == "small"
frame.Label:SetFontObject(small and GameFontNormalSmall or GameFontNormal)
frame.Value:SetFontObject(small and GameFontHighlightSmall or GameFontHighlight)
local labelColor = (ns.db.markAdded and data.bcsAdded == true) and "blue" or ns.db.labelColor
frame.Label:SetTextColor(ns.ColorOf(labelColor))
frame.Value:SetTextColor(ns.ColorOf(ns.db.valueColor))
end
local function InitRow(frame, data)
frame.bcsRow = nil
if frame.onEnterFunc == ns.ShowRowTooltip then frame.onEnterFunc = nil end
UnstyleRow(frame)
local ok = pcall(frame.Init, frame, data)
if ok and data.setup then ok = pcall(data.setup, frame) end
if not ok then frame.Value:SetText(ns.NONE) end
if data.tipTitle then
frame.bcsRow = data
frame.onEnterFunc = ns.ShowRowTooltip
end
ApplySize(frame, data)
StyleRow(frame, data)
end
ns.InitRow = InitRow
function ns.ShowRowTooltip(frame)
local row = frame.bcsRow
if not row then return end
local normal, highlight = NORMAL_FONT_COLOR, HIGHLIGHT_FONT_COLOR
GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
GameTooltip:SetText(row.tipTitle)
for _, line in ipairs(row.tipLines or {}) do
if type(line) == "table" then
GameTooltip:AddDoubleLine(line[1], line[2], normal.r, normal.g, normal.b, highlight.r, highlight.g, highlight.b)
else
GameTooltip:AddLine(line, normal.r, normal.g, normal.b, true)
end
end
GameTooltip:Show()
end
ns.ShowRowTooltip = G.Wrap(ns.ShowRowTooltip, "row tooltip")
local function Refresh()
if not holder then return end
if failed then
failed = false
ns.UpdateMode()
return
end
if not holder:IsVisible() then return end
if ns.StatsSecret() then
ns.UpdateMode()
return
end
local ok, list = pcall(BuildList)
if not ok then
lastError = tostring(list)
failed = true
ns.UpdateMode()
return
end
scrollBox:SetDataProvider(CreateDataProvider(list), ScrollBoxConstants.RetainScrollPosition)
end
function ns.RequestRefresh()
-- Nothing to redraw while the list isn't built or hidden (its OnShow asks again); a failed
-- list still goes through Refresh, which retries it.
if refreshQueued or not holder or not (failed or holder:IsVisible()) then return end
refreshQueued = true
G.After(0, function()
refreshQueued = false
Refresh()
end, "refresh")
end
function ns.ToggleCollapsed(key)
ns.db.collapsed[key] = not ns.db.collapsed[key] or nil
Refresh()
end
function ns.ExpandAll()
wipe(ns.db.collapsed)
ns.RequestRefresh()
end
function ns.FocusSection(keepKey)
local keys = listedKeys
if #keys == 0 then
keys = {}
for _, section in ipairs(ns.SECTIONS) do table.insert(keys, section.key) end
end
for _, key in ipairs(keys) do
ns.db.collapsed[key] = (key ~= keepKey) or nil
end
ns.RequestRefresh()
end
function ns.CollapseAll()
ns.FocusSection(nil)
end
local function GamepadUI()
return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() == true
end
local function NoteText()
if UnitAffectingCombat and UnitAffectingCombat("player") then
return "Expanded stats return after combat"
end
return "Expanded stats are paused here"
end
function ns.UpdateMode()
if not holder then return end
local secret = ns.StatsSecret()
local ours = ns.db.enabled and not secret and not GamepadUI() and not failed
holder:SetShown(ours)
local blizzardAlpha = ours and 0 or 1
pane.ScrollBox:SetAlpha(blizzardAlpha)
pane.ScrollBar:SetAlpha(blizzardAlpha)
note:SetShown(ns.db.enabled and secret and ns.db.combatNote)
if note:IsShown() then note.text:SetText(NoteText()) end
if ours then ns.RequestRefresh() end
end
function ns.StatusText()
local mode
if not holder then
mode = "Blizzard's list (this client has no Forever stats pane)"
elseif not ns.db.enabled then
mode = "Blizzard's list (Expanded Stats is off)"
elseif ns.StatsSecret() then
mode = "Blizzard's list (the game hides stats from addons right now)"
elseif GamepadUI() then
mode = "Blizzard's list (gamepad mode)"
elseif failed then
mode = "Blizzard's list (the expanded list hit an error and retries on the next update)"
else
mode = "expanded list"
end
local parts = {}
for _, section in ipairs(ns.SECTIONS) do
if not section.blizzardName then
local count = ns.IsSectionShown(section.key) and #ns.BuildSection(section.key) or 0
table.insert(parts, string.format("%s %s", ns.SectionLabel(section),
ns.IsSectionShown(section.key) and count or "off"))
end
end
local text = "v" .. ns.VERSION .. " — " .. mode .. ". Rows: " .. table.concat(parts, ", ") .. "."
if lastError then text = text .. " Last error: " .. lastError end
return text
end
local function CreateNote()
note = CreateFrame("Frame", nil, pane)
note:SetPoint("BOTTOMLEFT", 10, 6)
note:SetPoint("BOTTOMRIGHT", -30, 6)
note:SetHeight(18)
note:SetFrameLevel(holder:GetFrameLevel())
note.text = note:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note.text:SetAllPoints()
G.SetScript(note, "OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(suite.L.BETTERSTATS_TITLE)
GameTooltip:AddLine("The game hides character stats from addons right now (for example in combat), "
.. "so Blizzard's own list is shown.", 1, 1, 1, true)
GameTooltip:AddLine("The expanded list comes back by itself.", 0.5, 0.5, 0.5, true)
GameTooltip:Show()
end, "note OnEnter")
note:SetScript("OnLeave", GameTooltip_Hide)
note:Hide()
end
local function CreateList()
pane = CharacterStatsPaneScrollBox
holder = CreateFrame("Frame", nil, pane)
holder:SetAllPoints(pane)
holder:SetFrameLevel(math.max(pane.ScrollBox:GetFrameLevel(), pane.ScrollBar:GetFrameLevel()) + 50)
holder:EnableMouse(true)
scrollBox = CreateFrame("Frame", nil, holder, "WowScrollBoxList")
scrollBox:SetPoint("TOPLEFT", 10, -8)
scrollBox:SetPoint("BOTTOMRIGHT", -30, 30)
scrollBar = CreateFrame("EventFrame", nil, holder, "MinimalScrollBar")
scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 5, -12)
scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 0, 0)
local guardedHeader, guardedRow = G.Wrap(InitHeader, "InitHeader"), G.Wrap(InitRow, "InitRow")
local view = CreateScrollBoxListLinearView(0, 8, 0, 0, 0)
view:SetElementFactory(function(factory, data)
if data.isHeader then
factory("CharacterStatFrameCategoryScrollBoxElementTemplate", guardedHeader)
elseif data.texture or data.atlas then
factory("CharacterStatFrameScrollBoxIconElementTemplate", guardedRow)
else
factory("CharacterStatFrameScrollBoxLabelElementTemplate", guardedRow)
end
end)
view:SetElementExtentCalculator(function(_, data)
local size = ns.Size()
return data.isHeader and size.header or size.row
end)
ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)
if scrollBox.SetEdgeFadeLength then scrollBox:SetEdgeFadeLength(45) end
G.SetScript(holder, "OnShow", ns.RequestRefresh, "list OnShow")
CreateNote()
G.Hook(pane, "UpdateStats", Refresh, "UpdateStats")
ns.UpdateMode()
end
local function Setup()
if holder then return end
local blizzardPane = _G.CharacterStatsPaneScrollBox
if not (blizzardPane and blizzardPane.UpdateStats and blizzardPane.ScrollBox and blizzardPane.ScrollBar) then
return
end
if not (CreateScrollBoxListLinearView and ScrollUtil and CreateDataProvider and ScrollBoxConstants) then return end
local ok = pcall(CreateList)
if not ok and pane then
if holder then holder:Hide() end
pane.ScrollBox:SetAlpha(1)
pane.ScrollBar:SetAlpha(1)
end
end
ns.Setup = Setup
local function OnRestrictionChanged()
G.After(0, ns.UpdateMode, "UpdateMode")
end
ns.On("ADDON_RESTRICTION_STATE_CHANGED", OnRestrictionChanged)
ns.On("PLAYER_REGEN_DISABLED", OnRestrictionChanged)
ns.On("PLAYER_REGEN_ENABLED", OnRestrictionChanged)
ns.On("UPDATE_INVENTORY_DURABILITY", ns.RequestRefresh)
ns.On("SKILL_LINES_CHANGED", ns.RequestRefresh)
ns.On("PLAYER_EQUIPMENT_CHANGED", ns.RequestRefresh)
