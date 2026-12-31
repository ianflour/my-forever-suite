local _, ns = ...
local _G, ipairs, type, format, sort = _G, ipairs, type, string.format, table.sort
local CreateFrame = CreateFrame
local L = ns.L
-- Beside the Send Mail tab: your own characters of the side you're on, from the suite's list of
-- characters you've logged into. Click one to address the letter to them. On Forever characters
-- share first names, so the letter gets the full name ("Ford-Bronco"); a character shows up once
-- you've logged into it with the suite (that is when its full name and side are saved).
local module = ns.NewModule("MailCharacters", L.MAILCHARACTERS_DESC, {
enabled = false,
otherSide = false,
})
module.title = L.MAILCHARACTERS_TITLE
module.category = "items"
module.added = "1.30.0"
module.options = {
{ key = "otherSide", name = L.MAILCHARACTERS_OTHER_SIDE, description = L.MAILCHARACTERS_OTHER_SIDE_DESC },
}
module.internal = {}
local internal = module.internal
local ROW = 18

-- Your other characters you can mail, best first: same side (or side not known yet), highest level.
function internal.List(characters, faction, showOther)
local out = {}
for _, c in ipairs(characters or {}) do
local full = c.full
if not c.current and ns.IsText(full, true) then
local sameSide = not c.faction or not faction or c.faction == faction
if sameSide or showOther then
out[#out + 1] = { full = full, class = c.class, level = c.level, faction = c.faction, other = not sameSide }
end
end
end
sort(out, function(a, b)
if a.other ~= b.other then
return not a.other
end
local la, lb = a.level or 0, b.level or 0
if la ~= lb then
return la > lb
end
return a.full < b.full
end)
return out
end
-- How many characters are known only by a first name (logged in before full names were saved).
function internal.Unnamed(characters)
local n = 0
for _, c in ipairs(characters or {}) do
if not c.current and not ns.IsText(c.full, true) then
n = n + 1
end
end
return n
end
function internal.Address(full)
local box = _G.SendMailNameEditBox
if not (box and ns.IsText(full, true)) then
return false
end
box:SetText(full)
box:SetCursorPosition(#full)
local subject = _G.SendMailSubjectEditBox
if subject and subject.SetFocus then
subject:SetFocus()
end
return true
end

local panel, rows = nil, {}
local function classColor(class)
local c = class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[class]
return c and format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) or "|cffffffff"
end
local function newRow(i)
local row = CreateFrame("Button", nil, panel.content)
row:SetHeight(ROW)
row:SetPoint("TOPLEFT", 8, -28 - (i - 1) * ROW)
row:SetPoint("RIGHT", -8, 0)
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.text:SetPoint("LEFT")
row.text:SetPoint("RIGHT")
row.text:SetJustifyH("LEFT")
row.text:SetWordWrap(false)
row.hl = row:CreateTexture(nil, "HIGHLIGHT")
row.hl:SetAllPoints()
row.hl:SetColorTexture(1, 1, 1, 0.1)
row:SetScript("OnClick", function(self)
internal.Address(self.full)
end)
return row
end
local function draw()
if not panel then
return
end
local characters = ns.Profiles and ns.Profiles.Characters() or {}
local list = internal.List(characters, _G.UnitFactionGroup("player"), module.db.otherSide)
for i, c in ipairs(list) do
local row = rows[i] or newRow(i)
rows[i] = row
row.full = c.full
local level = c.level and format(" |cff9d9d9d%d|r", c.level) or ""
local side = c.other and " |cffff6060(" .. (c.faction or "?") .. ")|r" or ""
row.text:SetText(classColor(c.class) .. c.full .. "|r" .. level .. side)
row:Show()
end
for i = #list + 1, #rows do
rows[i]:Hide()
end
local unnamed = internal.Unnamed(characters)
local y = -28 - #list * ROW - 6
if #list == 0 then
panel.note:SetText(L.MAILCHARACTERS_NONE)
elseif unnamed > 0 then
panel.note:SetText(format(L.MAILCHARACTERS_UNNAMED, unnamed))
else
panel.note:SetText("")
end
panel.note:ClearAllPoints()
panel.note:SetPoint("TOPLEFT", 10, y)
panel.note:SetPoint("RIGHT", -10, 0)
panel:SetHeight(-y + 12 + (panel.note:GetText() ~= "" and panel.note:GetStringHeight() or 0))
end
internal.draw = draw
local function build(host)
panel = CreateFrame("Frame", "MyForeverSuiteMailCharacters", host)
panel:SetWidth(200)
panel:EnableMouse(true)
panel.box = ns.Frames.StyledBox(panel)
panel.box:SetAllPoints()
ns.Frames.StyleBox(panel.box, true, 92)
-- inside the box, so the box's background never draws over it when the game re-levels the frame
panel.content = CreateFrame("Frame", nil, panel.box)
panel.content:SetFrameLevel(panel.box:GetFrameLevel() + 10)
panel.content:SetAllPoints(panel)
panel.title = panel.content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
panel.title:SetPoint("TOPLEFT", 10, -10)
panel.title:SetText(L.MAILCHARACTERS_HEADING)
panel.note = panel.content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
panel.note:SetJustifyH("LEFT")
ns.Dock.Side(host, panel)
end
-- Shown with the Send Mail tab only.
local function update()
local host, send = _G.MailFrame, _G.SendMailFrame
if not (host and send) then
return
end
if not panel then
build(host)
module:HookScript(send, "OnShow", update)
module:HookScript(send, "OnHide", update)
end
local show = module.enabled and send:IsShown()
panel:SetShown(show and true or false)
if show then
draw()
end
end
internal.update = update
function module:OnEnable()
self:On("MAIL_SHOW", update)
self:On("MAIL_CLOSED", function()
if panel then
panel:Hide()
end
end)
update()
end
function module:OnDisable()
if panel then
panel:Hide()
end
end
function module:OnOptionChanged()
draw()
end
