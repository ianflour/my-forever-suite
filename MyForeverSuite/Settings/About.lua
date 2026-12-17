local _, ns = ...
local ipairs, format = ipairs, string.format
local max = math.max
local CreateFrame, GetBuildInfo, GetLocale, ReloadUI = CreateFrame, GetBuildInfo, GetLocale, ReloadUI
local L = ns.L
local S = ns.SettingsUI
local LEFT = 16
local EDGE = 32
local LEFT_WIDTH = 222
local GUTTER = 28
local RIGHT = LEFT + LEFT_WIDTH + GUTTER
local COLUMNS_TOP = -152
local HEADING = 30
local LANGUAGE_WIDTH = 170
local LANGUAGE_LABEL = 80
local metadata = ns.Metadata
local WORKS_WITH = {
{ "Auctionator", format(L.HOME_SUPPORT, L.AUCTIONPRICES_TITLE) },
}
local function addLine(frame, point, x, y, width)
local line = frame:CreateTexture(nil, "ARTWORK")
line:SetColorTexture(1, 1, 1, 0.15)
line:SetSize(width, 1)
line:SetPoint(point, x, y)
return line
end
local function addHeading(frame, x, y, text, width)
local heading = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
heading:SetPoint("TOPLEFT", x, y)
heading:SetText(text)
addLine(frame, "TOPLEFT", x, y - 21, width)
return heading
end
local function addEntry(frame, y, name, text)
local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOPLEFT", LEFT, y)
title:SetText(name)
local line = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
line:SetWidth(LEFT_WIDTH)
line:SetJustifyH("LEFT")
line:SetText(text)
return title:GetStringHeight() + 2 + line:GetStringHeight()
end
local function countModules()
local on, total = 0, 0
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
if not (module.unavailable or module.alwaysOn) then
total = total + 1
if module.enabled then
on = on + 1
end
end
end
return on, total
end
local function buildHeader(frame, pageWidth)
local icon = frame:CreateTexture(nil, "ARTWORK")
icon:SetSize(64, 64)
icon:SetPoint("TOPLEFT", LEFT, -66)
icon:SetTexture(ns.icon)
local name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 14, -2)
name:SetText(ns.title)
local version = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
version:SetPoint("TOPRIGHT", -EDGE, -70)
version:SetText(ns.version)
local gameVersion, build = GetBuildInfo()
local game = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
game:SetPoint("TOPRIGHT", version, "BOTTOMRIGHT", 0, -5)
game:SetText(format(L.HOME_GAME_BUILD, gameVersion, build))
local tagline = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
tagline:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -6)
tagline:SetJustifyH("LEFT")
tagline:SetText(metadata("Notes") ~= "" and metadata("Notes") or L.HOME_TAGLINE)
local right = max(game:GetStringWidth(), LANGUAGE_WIDTH + LANGUAGE_LABEL)
local room = pageWidth - (LEFT + 64 + 14) - EDGE - right - 16
if tagline:GetStringWidth() > room then
tagline:SetWidth(room)
end
local status = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
status:SetPoint("TOPLEFT", tagline, "BOTTOMLEFT", 0, -6)
local function update()
status:SetText(format(L.HOME_MODULES_ON, countModules()))
end
update()
frame:HookScript("OnShow", update)
local chosen = ns.ChosenLanguage()
local names = {}
local function choices()
local list = { { "client", format(L.LANGUAGE_CLIENT, names[GetLocale()] or GetLocale()) } }
for _, entry in ipairs(ns.Languages()) do
list[#list + 1] = entry
end
return list
end
for _, entry in ipairs(ns.Languages()) do
names[entry[1]] = entry[2]
end
local dropdown
dropdown = ns.SettingsKit.NewDropdown(frame, LANGUAGE_WIDTH, choices, function()
return chosen or "client"
end, function(value)
local code = value ~= "client" and value or nil
if code == ns.ChosenLanguage() then
return
end
local name = code and names[code] or format(L.LANGUAGE_CLIENT, names[GetLocale()] or GetLocale())
ns.Confirm("ABOUT_LANGUAGE", L.LANGUAGE_RELOAD, function()
ns.SetLanguage(code)
ReloadUI()
end, name)
end)
if dropdown then
dropdown:SetPoint("TOPRIGHT", game, "BOTTOMRIGHT", 0, -8)
local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
label:SetPoint("RIGHT", dropdown, "LEFT", -8, 0)
label:SetText(L.LANGUAGE)
ns.SettingsKit.AddTooltip(dropdown, L.LANGUAGE, L.LANGUAGE_DESC .. "\n\n" .. L.LANGUAGE_WARNING)
end
end
local function buildLeft(frame)
local y = COLUMNS_TOP
addHeading(frame, LEFT, y, L.HOME_WORKS_WITH, LEFT_WIDTH)
y = y - HEADING
for _, addon in ipairs(WORKS_WITH) do
y = y - addEntry(frame, y, addon[1], addon[2]) - 8
end
end
local function plain(text)
return (text:gsub("|", "||"))
end
local function buildCommands(frame, pageWidth)
local width = pageWidth - RIGHT - EDGE
addHeading(frame, RIGHT, COLUMNS_TOP, L.HOME_COMMANDS, width)
local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hint:SetPoint("BOTTOMLEFT", RIGHT, 10)
hint:SetText(ns.Gamepad.Hint(L.HOME_COMMANDS_HINT))
hint:SetTextColor(GREEN_FONT_COLOR:GetRGB())
addLine(frame, "BOTTOMLEFT", RIGHT, 28, width)
local scroll = ns.SettingsKit.NewScroll(frame)
scroll:SetPoint("TOPLEFT", RIGHT, COLUMNS_TOP - HEADING)
scroll:SetPoint("BOTTOMRIGHT", -EDGE, 34)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(width, 1)
scroll:SetScrollChild(content)
local rows, headers = {}, {}
local query = ""
local function newRow()
local row = CreateFrame("Button", nil, content)
row:SetWidth(width)
local over = row:CreateTexture(nil, "HIGHLIGHT")
over:SetAllPoints()
over:SetColorTexture(1, 1, 1, 0.08)
row.command = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.command:SetPoint("TOPLEFT", 8, -3)
row.description = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
row.description:SetPoint("TOPLEFT", row.command, "BOTTOMLEFT", 0, -1)
for _, text in ipairs({ row.command, row.description }) do
text:SetWidth(width - 16)
text:SetJustifyH("LEFT")
end
row:SetScript("OnClick", function(self)
local open = ChatFrameUtil and ChatFrameUtil.OpenChat or ChatFrame_OpenChat
local line = self.line
if open and line then
open(line.usage ~= "" and line.command .. " " or line.command)
end
end)
return row
end
local function matches(line)
return query == "" or (line[1] .. " " .. line[2]):lower():find(query, 1, true)
end
local function draw()
local groups, byOwner = {}, {}
for _, line in ipairs(ns.Commands()) do
if matches(line) then
local key = line.owner or ""
local group = byOwner[key]
if not group then
local module = line.owner and ns.modules[line.owner]
group = { title = module and module.title or L.HOME_COMMANDS_GENERAL }
byOwner[key] = group
groups[#groups + 1] = group
end
group[#group + 1] = line
end
end
local y, used = 0, 0
for i, group in ipairs(groups) do
local header = headers[i]
if not header then
header = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headers[i] = header
end
y = y - (i > 1 and 10 or 0)
header:SetPoint("TOPLEFT", 0, y)
header:SetText(group.title)
header:Show()
y = y - 14
for _, line in ipairs(group) do
used = used + 1
local row = rows[used]
if not row then
row = newRow()
rows[used] = row
end
row.line = line
if line.usage ~= "" then
row.command:SetText(plain(line.command) .. " "
.. GRAY_FONT_COLOR:WrapTextInColorCode(plain(line.usage)))
else
row.command:SetText(plain(line[1]))
end
row.description:SetText(line[2])
local height = row.command:GetStringHeight() + row.description:GetStringHeight() + 7
row:SetHeight(height)
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 0, y)
row:Show()
y = y - height
end
end
for i = #groups + 1, #headers do
headers[i]:Hide()
end
for i = used + 1, #rows do
rows[i]:Hide()
end
content:SetHeight(-y > 1 and -y or 1)
end
local box = ns.SettingsKit.AddSearchBox(frame, nil, L.HOME_COMMANDS_SEARCH, function(text)
query = text:lower()
draw()
end)
if box then
box:ClearAllPoints()
box:SetSize(150, 20)
box:SetPoint("TOPRIGHT", -EDGE, COLUMNS_TOP + 3)
end
draw()
frame:HookScript("OnShow", draw)
end
function S.BuildAbout(frame)
ns.SettingsKit.AddPageTitle(frame, L.ABOUT)
ns.SetWelcome(false)
frame:HookScript("OnShow", function() ns.SetWelcome(false) end)
S.addPageDefaults(frame)
local pageWidth = frame:GetWidth()
pageWidth = pageWidth > 0 and pageWidth or 615
buildHeader(frame, pageWidth)
local divider = frame:CreateTexture(nil, "ARTWORK")
divider:SetColorTexture(1, 1, 1, 0.15)
divider:SetWidth(1)
divider:SetPoint("TOPLEFT", RIGHT - GUTTER / 2, COLUMNS_TOP)
divider:SetPoint("BOTTOMLEFT", RIGHT - GUTTER / 2, 10)
buildLeft(frame)
buildCommands(frame, pageWidth)
end
