local _, ns = ...
local CreateFrame, UIParent = CreateFrame, UIParent
local L = ns.L
local module = ns.NewModule("StickyNote", L.STICKYNOTE_DESC, {
enabled = false,
note = { text = "" },
place = {},
})
module.title = L.STICKYNOTE_TITLE
module.category = "system"
local WIDTH, HEIGHT = 320, 240
local window
local function newWindow()
local ok, f = pcall(CreateFrame, "Frame", "MyForeverSuiteStickyNote", UIParent, "BasicFrameTemplateWithInset")
if not ok or not f then
f = ns.Frames.StyledBox(UIParent)
end
f:SetSize(WIDTH, HEIGHT)
f:SetFrameStrata("MEDIUM")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(self)
self:StopMovingOrSizing()
local point, _, _, x, y = self:GetPoint()
module.db.place = { point = point, x = x, y = y }
end)
local title = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
if not f.TitleText then
title:SetPoint("TOP", 0, -5)
end
title:SetText(L.STICKYNOTE_TITLE)
local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 12, -30)
scroll:SetPoint("BOTTOMRIGHT", -30, 10)
local edit = CreateFrame("EditBox", nil, scroll)
edit:SetMultiLine(true)
edit:SetAutoFocus(false)
edit:SetFontObject(ChatFontNormal)
edit:SetWidth(WIDTH - 46)
edit:SetScript("OnEscapePressed", edit.ClearFocus)
edit:SetScript("OnTextChanged", function(self, user)
if user then
module.db.note.text = self:GetText()
end
scroll:UpdateScrollChildRect()
end)
edit:SetScript("OnCursorChanged", function(_, _, y, _, height)
local offset = scroll:GetVerticalScroll()
local view = scroll:GetHeight()
y = -y
if y < offset then
scroll:SetVerticalScroll(y)
elseif y + height > offset + view then
scroll:SetVerticalScroll(y + height - view)
end
end)
scroll:SetScrollChild(edit)
scroll:EnableMouse(true)
scroll:SetScript("OnMouseDown", function()
edit:SetFocus()
end)
f.edit = edit
f:Hide()
tinsert(UISpecialFrames, "MyForeverSuiteStickyNote")
return f
end
local function place()
local p = module.db.place
window:ClearAllPoints()
window:SetPoint(p.point or "CENTER", UIParent, p.point or "CENTER", p.x or 0, p.y or 0)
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
place()
window.edit:SetText(module.db.note.text or "")
window:Show()
end
function module:OnEnable()
ns.Slash.Add("MFSNOTE", "/note", toggle, L.STICKYNOTE_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSNOTE", "/note")
if window then
window:Hide()
end
end
module.actions = {
{ name = L.STICKYNOTE_OPEN, button = L.STICKYNOTE_OPEN_BUTTON, description = L.STICKYNOTE_OPEN_DESC,
fn = toggle },
{ name = L.STICKYNOTE_MACRO, button = L.SLASH_MACRO_BUTTON, description = L.STICKYNOTE_MACRO_DESC,
fn = function() ns.Slash.PickupMacro(L.STICKYNOTE_MACRO_NAME, "INV_Misc_Note_01", "/note") end },
}
