local _, ns = ...
-- Suite Hotbar: a small bar with a button for each suite window or tool that has a macro
-- (Attunements, Reputation Planner, Bugs, Transport...), so none of them takes an action bar slot.
-- It fills itself from the modules you have on, and moves in Edit Mode.
local _G, type, ipairs, floor, max, min, ceil, format = _G, type, ipairs, math.floor, math.max, math.min, math.ceil, string.format
local CreateFrame, UIParent, C_Timer = CreateFrame, UIParent, C_Timer
local L = ns.L
local module = ns.NewModule("SuiteBar", L.SUITEBAR_DESC, {
enabled = false,
columns = 12,
size = 30,
spacing = 4,
mouseover = false,
scale = 100,
hidden = {},
})
module.title = L.SUITEBAR_TITLE
module.category = "interface"
module.added = "1.12.0"
module.perProfile = { hidden = true }
module.options = {
{ key = "columns", name = L.SUITEBAR_COLUMNS, description = L.SUITEBAR_COLUMNS_DESC, min = 1, max = 20, step = 1,
format = "%d", added = "1.12.0" },
{ key = "size", name = L.SUITEBAR_SIZE, description = L.SUITEBAR_SIZE_DESC, min = 20, max = 48, step = 2,
format = L.ICONMARK_PIXELS, added = "1.12.0" },
{ key = "spacing", name = L.SUITEBAR_SPACING, description = L.SUITEBAR_SPACING_DESC, min = 0, max = 12, step = 1,
format = L.ICONMARK_PIXELS, added = "1.12.0" },
{ key = "mouseover", name = L.SUITEBAR_MOUSEOVER, description = L.SUITEBAR_MOUSEOVER_DESC, added = "1.12.0" },
}
module.internal = {}
local internal = module.internal
local holder
local buttons = {}
local editing = false

-- The buttons to show: every working suite macro you haven't hidden.
function internal.Shown()
local list = {}
for _, entry in ipairs(ns.Slash.Available()) do
if not module.db.hidden[entry.name] then
list[#list + 1] = entry
end
end
return list
end
local function fade()
if not holder then
return
end
local show = not module.db.mouseover or editing or holder:IsMouseOver()
holder:SetAlpha(show and 1 or 0)
end
local function fadeSoon()
C_Timer.After(0.15, fade)
end
-- Ticking a button doesn't close the menu.
local function stayOpen()
return _G.MenuResponse and _G.MenuResponse.Refresh
end
-- Show or hide every button at once.
function internal.SetAll(shown)
for _, entry in ipairs(ns.Slash.Available()) do
module.db.hidden[entry.name] = (not shown) or nil
end
internal.Layout()
end
local function addChoices(root)
for _, entry in ipairs(ns.Slash.Available()) do
root:CreateCheckbox(format("|T%s:16:16:0:0:64:64:5:59:5:59|t  %s", entry.iconPath, entry.label),
function() return not module.db.hidden[entry.name] end, function()
module.db.hidden[entry.name] = (not module.db.hidden[entry.name]) or nil
internal.Layout()
return stayOpen()
end)
end
root:CreateDivider()
root:CreateButton(L.SUITEBAR_SHOW_ALL, function() internal.SetAll(true) return stayOpen() end)
root:CreateButton(L.SUITEBAR_HIDE_ALL, function() internal.SetAll(false) return stayOpen() end)
end
local function choose(owner)
owner = type(owner) == "table" and owner.GetObjectType and owner
or (_G.GetMouseFoci and _G.GetMouseFoci()[1]) or UIParent
ns.Menus.Open(owner, function(_, root)
root:CreateTitle(L.SUITEBAR_BUTTONS)
addChoices(root)
end)
end
module.actions = {
{ name = L.SUITEBAR_BUTTONS, button = L.SUITEBAR_BUTTONS_BUTTON, description = L.SUITEBAR_BUTTONS_DESC, fn = choose },
}
local function menu(owner)
ns.Menus.Open(owner, function(_, root)
root:CreateTitle(L.SUITEBAR_TITLE)
addChoices(root)
root:CreateDivider()
root:CreateCheckbox(L.SUITEBAR_MOUSEOVER, function() return module.db.mouseover end,
function() ns.SetOption(module.name, "mouseover", not module.db.mouseover) end)
root:CreateButton(L.SUITEBAR_SETTINGS, function() ns.OpenSettings(module.name) end)
end)
end
local function onClick(self, mouse)
if mouse == "RightButton" then
menu(self)
elseif self.entry then
ns.Slash.Run(self.entry.body)
end
end
local function onEnter(self)
fade()
if not self.entry then
return
end
GameTooltip:SetOwner(self, "ANCHOR_TOP")
GameTooltip:SetText(self.entry.label, 1, 1, 1)
GameTooltip:AddLine(self.entry.body, 0.25, 1, 0.25)
GameTooltip:AddLine(L.SUITEBAR_HINT, 0.6, 0.6, 0.6)
GameTooltip:Show()
end
local function onLeave()
GameTooltip:Hide()
fadeSoon()
end
local function newButton()
local b = CreateFrame("Button", nil, holder)
b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
b.icon = b:CreateTexture(nil, "ARTWORK")
b.icon:SetAllPoints()
b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
local border = b:CreateTexture(nil, "OVERLAY")
border:SetPoint("TOPLEFT", -1, 1)
border:SetPoint("BOTTOMRIGHT", 1, -1)
border:SetColorTexture(0, 0, 0, 0)
b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
b:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
b:SetScript("OnClick", onClick)
b:SetScript("OnEnter", onEnter)
b:SetScript("OnLeave", onLeave)
return b
end
-- Lays the buttons out in rows of `columns`.
function internal.Layout()
if not holder then
return
end
local db = module.db
local list = internal.Shown()
local size, gap = db.size, db.spacing
local columns = max(1, min(db.columns, max(#list, 1)))
for i, entry in ipairs(list) do
local b = buttons[i] or newButton()
buttons[i] = b
b.entry = entry
b.icon:SetTexture(entry.iconPath)
b:SetSize(size, size)
b:ClearAllPoints()
local col, row = (i - 1) % columns, floor((i - 1) / columns)
b:SetPoint("TOPLEFT", col * (size + gap), -row * (size + gap))
b:Show()
end
for i = #list + 1, #buttons do
buttons[i]:Hide()
buttons[i].entry = nil
end
local rows = max(1, ceil(#list / columns))
holder:SetSize(columns * size + (columns - 1) * gap, rows * size + (rows - 1) * gap)
holder:SetScale((db.scale or 100) / 100)
holder:SetShown(module.enabled and (#list > 0 or editing))
fade()
return #list
end
local layoutSoon = ns.Frames.Coalesce(function() internal.Layout() end, 0.2, module)
local function place()
local db = module.db
holder:ClearAllPoints()
if db.x and db.y then
ns.EditMode.Place(holder, db.x, db.y)
else
holder:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 180)
end
end
local function setup()
if holder then
return
end
holder = CreateFrame("Frame", "MyForeverSuiteSuiteBar", UIParent)
holder:SetFrameStrata("MEDIUM")
holder:SetClampedToScreen(true)
holder:SetScript("OnEnter", fade)
holder:SetScript("OnLeave", fadeSoon)
holder:EnableMouse(false)
ns.Slash.OnChange(function()
if module.enabled then
layoutSoon()
end
end)
end
local editOptions = {
onChange = function(active)
editing = active and true or false
internal.Layout()
end,
reset = function()
module.db.x, module.db.y = nil, nil
place()
end,
scale = {
min = 50, max = 200, step = 10, format = "%d%%",
get = function() return module.db.scale or 100 end,
set = function(value)
module.db.scale = value
internal.Layout()
end,
},
}
function module:OnEnable()
setup()
place()
internal.Layout()
ns.EditMode.Register(holder, L.SUITEBAR_TITLE, function(x, y)
module.db.x, module.db.y = x, y
end, editOptions)
-- Modules load one after another at login: lay out again once they have.
self:On("PLAYER_ENTERING_WORLD", layoutSoon)
end
function module:OnDisable()
if holder then
ns.EditMode.Unregister(holder)
holder:Hide()
end
end
function module:OnOptionChanged()
if self.enabled then
internal.Layout()
end
end
function internal.Frame()
return holder, buttons
end
