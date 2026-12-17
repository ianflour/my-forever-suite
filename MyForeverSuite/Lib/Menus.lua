local _, ns = ...
local ipairs, type, setmetatable, rawget, unpack, max = ipairs, type, setmetatable, rawget, unpack, math.max
local CreateFrame, UIParent, GetCursorPosition, GameTooltip = CreateFrame, UIParent, GetCursorPosition, GameTooltip
local GetTime = GetTime
local _G = _G
local Gamepad = ns.Gamepad
local BUTTON = Gamepad.BUTTON
local Menus = {}
ns.Menus = Menus
local function nothing(self)
return self
end
local Element = {}
local elementMeta = {
__index = function(_, key)
return Element[key] or nothing
end,
}
local function add(parent, kind, text, fn, data, isSelected)
local entry = setmetatable({
kind = kind, text = text or "", fn = fn or false, data = data, isSelected = isSelected or false,
tooltip = false, enabled = true, items = {},
}, elementMeta)
parent.items[#parent.items + 1] = entry
return entry
end
function Element:CreateTitle(text)
return add(self, "title", text)
end
function Element:CreateDivider()
return add(self, "divider")
end
function Element:CreateButton(text, fn, data)
return add(self, "button", text, fn, data)
end
function Element:CreateCheckbox(text, isSelected, fn, data)
return add(self, "checkbox", text, fn, data, isSelected)
end
function Element:CreateRadio(text, isSelected, fn, data)
return add(self, "radio", text, fn, data, isSelected)
end
function Element:SetTooltip(fn)
self.tooltip = fn or false
end
function Element:SetEnabled(enabled)
self.enabled = enabled
end
function Menus.Describe(generator, owner)
local root = setmetatable({ kind = "root", items = {} }, elementMeta)
generator(owner, root)
return root
end
function Menus.IsEnabled(entry)
local enabled = entry.enabled
if type(enabled) == "function" then
enabled = enabled(entry)
end
return enabled and true or false
end
function Menus.IsSelected(entry)
local isSelected = entry.isSelected
return isSelected and isSelected(rawget(entry, "data")) and true or false
end
local ROW_HEIGHT, DIVIDER_HEIGHT = 20, 10
local PAD = 10
local MARK = 16
local MIN_WIDTH = 120
local TICK = { "common-dropdown-icon-checkmark-yellow", "checkmark-minimal", "common-icon-checkmark" }
local RADIO = { "common-dropdown-icon-radialtick-yellow", "common-dropdown-icon-checkmark-yellow", "checkmark-minimal" }
local ARROW = { "common-dropdown-icon-next", "common-icon-forwardarrow", "NPE_ArrowRight" }
local levels = {}
local owner
local afterPick
local radiosClose = false
local closedOwner, closedAt
local focus = { depth = 0, index = 0 }
local close, fill
local function atlas(texture, names)
local name = ns.Frames.FirstAtlas(unpack(names))
if name then
texture:SetAtlas(name, false)
end
return name ~= nil
end
local function pickable(entry)
local kind = entry.kind
return (kind == "button" or kind == "checkbox" or kind == "radio") and Menus.IsEnabled(entry)
end
local function paint(row)
local entry = row.entry
local kind = entry.kind
local enabled = Menus.IsEnabled(entry)
row.tick:SetShown((kind == "checkbox" or kind == "radio") and Menus.IsSelected(entry))
row.arrow:SetShown(#entry.items > 0)
if kind == "title" then
row.text:SetFontObject("GameFontNormalSmall")
else
row.text:SetFontObject(enabled and "GameFontHighlightSmall" or "GameFontDisableSmall")
end
row:SetEnabled(pickable(entry))
end
local function repaint()
for _, frame in ipairs(levels) do
if frame:IsShown() then
for i = 1, frame.count do
paint(frame.rows[i])
end
end
end
end
local function hideFrom(depth)
for i = depth, #levels do
levels[i]:Hide()
end
if GameTooltip:IsOwned(levels[1]) then
GameTooltip:Hide()
end
end
local function showTooltip(row)
local entry = row.entry
if entry.tooltip then
GameTooltip:SetOwner(levels[1], "ANCHOR_NONE")
GameTooltip:SetPoint("TOPLEFT", row, "TOPRIGHT", PAD, 0)
entry.tooltip(GameTooltip, entry)
GameTooltip:Show()
elseif GameTooltip:IsOwned(levels[1]) then
GameTooltip:Hide()
end
end
local function enter(row)
local frame = row:GetParent()
local entry = row.entry
if #entry.items > 0 and Menus.IsEnabled(entry) then
fill(frame.depth + 1, entry, row)
else
hideFrom(frame.depth + 1)
end
showTooltip(row)
end
local function pick(row)
local entry = row.entry
if not pickable(entry) then
return
end
local fn = entry.fn
if not fn then
return
end
local stays = entry.kind == "checkbox" or (entry.kind == "radio" and not radiosClose)
local after = afterPick
local response = fn(rawget(entry, "data"))
local refresh = _G.MenuResponse and _G.MenuResponse.Refresh
if response ~= nil then
stays = refresh ~= nil and response == refresh
end
if after then
after()
end
if not owner then
return
end
if stays then
repaint()
else
close()
end
end
local function newRow(frame)
local row = CreateFrame("Button", nil, frame)
row:SetHeight(ROW_HEIGHT)
row:SetHighlightTexture(ns.Frames.RowTexture(row, "HIGHLIGHT", "common-dropdown-highlight", 1, 1, 1, 0.12))
row.tick = row:CreateTexture(nil, "ARTWORK")
row.tick:SetSize(MARK - 4, MARK - 4)
row.tick:SetPoint("LEFT", 0, 0)
row.arrow = row:CreateTexture(nil, "ARTWORK")
row.arrow:SetSize(MARK - 6, MARK - 6)
row.arrow:SetPoint("RIGHT", 0, 0)
if not atlas(row.arrow, ARROW) then
row.arrow:SetColorTexture(1, 0.82, 0, 0.8)
end
row.line = row:CreateTexture(nil, "ARTWORK")
row.line:SetColorTexture(1, 1, 1, 0.15)
row.line:SetHeight(1)
row.line:SetPoint("LEFT", 0, 0)
row.line:SetPoint("RIGHT", 0, 0)
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.text:SetPoint("LEFT", MARK, 0)
row.text:SetJustifyH("LEFT")
row.text:SetWordWrap(false)
row:SetMotionScriptsWhileDisabled(true)
row:SetScript("OnEnter", enter)
row:SetScript("OnClick", pick)
return row
end
local function move(step)
local frame = levels[focus.depth]
if not (frame and frame:IsShown()) or frame.count == 0 then
return
end
local index = focus.index
for _ = 1, frame.count do
index = (index - 1 + step) % frame.count + 1
if pickable(frame.rows[index].entry) then
break
end
end
local old = frame.rows[focus.index]
if old then
old:UnlockHighlight()
end
focus.index = index
local row = frame.rows[index]
row:LockHighlight()
enter(row)
end
local function focusOn(depth)
local old = levels[focus.depth] and levels[focus.depth].rows[focus.index]
if old then
old:UnlockHighlight()
end
focus.depth, focus.index = depth, 0
move(1)
end
local function onPadButton(_, button)
local frame = levels[focus.depth]
local row = frame and frame.rows[focus.index]
if button == BUTTON.DPAD_UP then
move(-1)
elseif button == BUTTON.DPAD_DOWN then
move(1)
elseif button == BUTTON.DPAD_RIGHT or button == BUTTON.FACE_BOTTOM then
if row and #row.entry.items > 0 and levels[focus.depth + 1] and levels[focus.depth + 1]:IsShown() then
focusOn(focus.depth + 1)
elseif row and button == BUTTON.FACE_BOTTOM then
pick(row)
end
elseif button == BUTTON.DPAD_LEFT or button == BUTTON.FACE_RIGHT then
if focus.depth > 1 then
hideFrom(focus.depth)
focus.depth = focus.depth - 1
focus.index = levels[focus.depth].openIndex or 1
local back = levels[focus.depth].rows[focus.index]
if back then
back:LockHighlight()
end
elseif button == BUTTON.FACE_RIGHT then
close()
end
end
end
local function onMouseDown()
for _, frame in ipairs(levels) do
if frame:IsShown() and frame:IsMouseOver() then
return
end
end
closedOwner, closedAt = owner, GetTime()
close()
end
local function watchOwner()
if owner and owner ~= UIParent and owner.IsVisible and not ns.IsTrue(owner:IsVisible()) then
close()
end
end
local function level(depth)
local frame = levels[depth]
if frame then
return frame
end
local template = ns.Frames.HasTemplate("TooltipBackdropTemplate") and "TooltipBackdropTemplate" or nil
frame = CreateFrame("Frame", nil, UIParent, template)
frame:SetFrameStrata("FULLSCREEN_DIALOG")
frame:SetFrameLevel(100 + depth * 10)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
frame:Hide()
frame.depth, frame.rows, frame.count = depth, {}, 0
if not template then
local back = frame:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints()
back:SetColorTexture(0.05, 0.05, 0.05, 0.95)
end
if depth == 1 then
frame:SetScript("OnUpdate", watchOwner)
if frame.EnableGamePadButton then
frame:SetScript("OnGamePadButtonDown", onPadButton)
end
end
levels[depth] = frame
return frame
end
function fill(depth, parent, anchor)
local frame = level(depth)
if frame:IsShown() and frame.parent == parent then
return
end
hideFrom(depth)
frame.parent = parent
local width, y = MIN_WIDTH, -PAD
for i, entry in ipairs(parent.items) do
local row = frame.rows[i]
if not row then
row = newRow(frame)
frame.rows[i] = row
end
row.entry = entry
row:UnlockHighlight()
local divider = entry.kind == "divider"
row.line:SetShown(divider)
row.text:SetText(entry.text)
if entry.kind == "radio" then
atlas(row.tick, RADIO)
else
atlas(row.tick, TICK)
end
paint(row)
row:SetHeight(divider and DIVIDER_HEIGHT or ROW_HEIGHT)
row:ClearAllPoints()
row:SetPoint("TOPLEFT", PAD, y)
row:SetPoint("RIGHT", -PAD, 0)
row:Show()
y = y - row:GetHeight()
width = max(width, row.text:GetStringWidth() + MARK * 2)
end
for i = #parent.items + 1, #frame.rows do
frame.rows[i]:Hide()
end
frame.count = #parent.items
frame:SetSize(width + PAD * 2, -y + PAD)
frame:ClearAllPoints()
if anchor and anchor.entry then
local right = anchor:GetRight()
local room = right and UIParent:GetWidth() - right or 0
if room >= frame:GetWidth() then
frame:SetPoint("TOPLEFT", anchor, "TOPRIGHT", PAD, PAD)
else
frame:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -PAD, PAD)
end
local above = levels[depth - 1]
for i = 1, above.count do
if above.rows[i] == anchor then
above.openIndex = i
end
end
elseif anchor and anchor.SetPoint then
anchor:SetPoint(frame, true)
else
local scale = UIParent:GetEffectiveScale()
local x, cursorY = GetCursorPosition()
frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, cursorY / scale)
end
frame:Show()
end
function close()
if not owner then
return
end
owner, afterPick, radiosClose = nil, nil, false
ns.Off("GLOBAL_MOUSE_DOWN", onMouseDown)
hideFrom(1)
if levels[1].EnableGamePadButton then
levels[1]:EnableGamePadButton(false)
end
end
function Menus.Close()
close()
end
function Menus.Available()
return Gamepad.On() or (_G.MenuUtil and _G.MenuUtil.CreateContextMenu) and true or false
end
function Menus.Open(menuOwner, generator, anchor)
if not Gamepad.On() then
local util = _G.MenuUtil
if not (util and util.CreateContextMenu) then
return false
end
util.CreateContextMenu(menuOwner, generator)
return true
end
close()
local root = Menus.Describe(generator, menuOwner)
if #root.items == 0 then
return false
end
owner = menuOwner or UIParent
fill(1, root, anchor)
ns.On("GLOBAL_MOUSE_DOWN", onMouseDown)
local first = levels[1]
if first.EnableGamePadButton then
first:EnableGamePadButton(true)
focus.depth, focus.index = 1, 0
end
return true
end
function Menus.SetupDropdown(dropdown, generator)
dropdown:SetupMenu(generator)
local blizzardOpen = dropdown.OpenMenu
dropdown.OpenMenu = function(self)
if not Gamepad.On() then
return blizzardOpen(self)
end
if not self:IsEnabled() or (closedOwner == self and closedAt == GetTime()) then
return
end
local util = _G.AnchorUtil
Menus.Open(self, generator, util and util.CreateAnchor and util.CreateAnchor("TOPLEFT", self, "BOTTOMLEFT", 0, 0) or nil)
if owner == self then
radiosClose = true
afterPick = function()
self:GenerateMenu()
end
end
end
end
