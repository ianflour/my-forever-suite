local _, ns = ...
local _G, ipairs, pairs, type, format, tostring = _G, ipairs, pairs, type, string.format, tostring
local CreateFrame, GameTooltip, InCombatLockdown = CreateFrame, GameTooltip, InCombatLockdown
local L = ns.L
-- Keys for every stance and form, in one window: each stance's bar side by side (drag spells and
-- macros onto any of them without switching), the key for each column (one key fires that slot in
-- whatever stance you're in), the keys that switch stance, and keys straight onto macros. With
-- "Keys per Spec", each spec keeps its own key bindings, swapped when you change spec. Keys are set
-- with the game's own SetBinding and saved to this character's bindings.
local module = ns.NewModule("StanceKeybinds", L.STANCEKEYBINDS_DESC, {
enabled = false,
perSpec = false,
specs = {},
lastSpec = 0,
window = {},
})
module.perCharacter = { specs = true, lastSpec = true }
module.title = L.STANCEKEYBINDS_TITLE
module.category = "interface"
module.added = "1.12.0"
module.options = {
{ key = "perSpec", name = L.STANCEKEYBINDS_PER_SPEC, description = L.STANCEKEYBINDS_PER_SPEC_DESC },
}
module.internal = {}
local internal = module.internal
-- The action bar page a stance or form swaps the main bar to (bonus bar offset), by its spell.
local PAGE = {
[2457] = 1, [71] = 2, [2458] = 3, -- warrior stances
[768] = 1, [5487] = 3, [9634] = 3, [24858] = 4, -- druid cat, bear, dire bear, moonkin
[1784] = 1, -- rogue stealth
}
local SLOTS = 12
-- The bars a stance's main page lives on: { name, icon, first action slot }.
function internal.Stances()
local list = { { name = L.STANCEKEYBINDS_NO_STANCE, icon = 136243, first = 1 } }
local count = _G.GetNumShapeshiftForms and _G.GetNumShapeshiftForms() or 0
for i = 1, count do
local icon, _, _, spellID = _G.GetShapeshiftFormInfo(i)
local page = spellID and PAGE[spellID]
if page then
local S = _G.C_Spell
local name = S and S.GetSpellName and S.GetSpellName(spellID) or tostring(spellID)
list[#list + 1] = { name = name, icon = icon, first = 72 + (page - 1) * SLOTS + 1, form = i }
end
end
return list
end
-- The key name to show for a binding.
local function keyText(command)
local key = _G.GetBindingKey(command)
if not key then
return "|cff808080" .. L.STANCEKEYBINDS_NONE .. "|r"
end
local short = _G.GetBindingText and _G.GetBindingText(key, "KEY_", true)
return short or key
end
local function save()
local set = _G.GetCurrentBindingSet and _G.GetCurrentBindingSet() or 2
_G.SaveBindings(set)
end
-- Binds key to a command (nil key: clears the command's keys).
function internal.Bind(command, key, macro)
if InCombatLockdown() then
ns.Frames.ErrorMessage(L.STANCEKEYBINDS_COMBAT)
return false
end
if not key then
local k1, k2 = _G.GetBindingKey(command)
for _, k in pairs({ k1, k2 }) do
if k then
_G.SetBinding(k)
end
end
elseif macro then
_G.SetBindingMacro(key, macro)
else
_G.SetBinding(key, command)
end
save()
return true
end

-- Keys per spec: a snapshot of every binding, kept per spec, put back when you change.
local function bindingCount()
local count = _G.GetNumBindings and _G.GetNumBindings()
return ns.IsNumber(count) and count or 0
end
local function activeSpec()
local get = _G.C_SpecializationInfo and _G.C_SpecializationInfo.GetActiveSpecGroup
local spec = get and get()
return ns.IsNumber(spec) and spec or 1
end
function internal.Snapshot()
local snap = {}
for i = 1, bindingCount() do
local command, _, k1, k2 = _G.GetBinding(i)
if ns.IsText(command, true) and (k1 or k2) then
snap[command] = { k1, k2 }
end
end
return snap
end
function internal.Restore(snap)
for i = 1, bindingCount() do
local command, _, k1, k2 = _G.GetBinding(i)
if ns.IsText(command, true) and not snap[command] then
for _, k in pairs({ k1, k2 }) do
if k then
_G.SetBinding(k)
end
end
end
end
for command, keys in pairs(snap) do
for _, k in pairs(keys) do
if k then
_G.SetBinding(k, command)
end
end
end
save()
end
local function onSpec()
local db = module.db
local spec = activeSpec()
if not db.perSpec then
db.lastSpec = spec
return
end
if db.lastSpec == spec then
return
end
ns.AfterCombat(function()
if db.lastSpec ~= 0 then
db.specs[db.lastSpec] = internal.Snapshot()
end
local mine = db.specs[spec]
if mine then
internal.Restore(mine)
module:Print(format(L.STANCEKEYBINDS_SWAPPED, spec))
end
db.lastSpec = spec
end)
end

-- Catching a key: our own frame takes the next key or mouse button.
local catcher
local function combo(key)
if key == "LSHIFT" or key == "RSHIFT" or key == "LCTRL" or key == "RCTRL" or key == "LALT" or key == "RALT" then
return nil
end
local prefix = ""
if _G.IsAltKeyDown() then prefix = prefix .. "ALT-" end
if _G.IsControlKeyDown() then prefix = prefix .. "CTRL-" end
if _G.IsShiftKeyDown() then prefix = prefix .. "SHIFT-" end
return prefix .. key
end
internal.combo = combo
local MOUSE = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3", Button4 = "BUTTON4",
Button5 = "BUTTON5" }
local redraw
local function catchKey(command, macro, label)
if InCombatLockdown() then
ns.Frames.ErrorMessage(L.STANCEKEYBINDS_COMBAT)
return
end
if not catcher then
catcher = CreateFrame("Button", nil, UIParent)
catcher:SetAllPoints()
catcher:SetFrameStrata("FULLSCREEN_DIALOG")
catcher:EnableKeyboard(true)
catcher:RegisterForClicks("AnyUp")
catcher.text = catcher:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
catcher.text:SetPoint("CENTER")
local function done(key)
catcher:Hide()
if key == "ESCAPE" then
internal.Bind(catcher.command, nil)
elseif key then
internal.Bind(catcher.command, key, catcher.macro)
end
redraw()
end
catcher:SetScript("OnKeyDown", function(_, key)
local full = combo(key)
if full then
done(full == "ESCAPE" and "ESCAPE" or full)
end
end)
catcher:SetScript("OnClick", function(_, button)
local mouse = MOUSE[button]
if mouse and mouse ~= "BUTTON1" and mouse ~= "BUTTON2" then
done(combo(mouse))
else
done(nil)
end
end)
catcher:SetScript("OnMouseWheel", function(_, delta)
done(combo(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN"))
end)
end
catcher.command, catcher.macro = command, macro
catcher.text:SetText(format(L.STANCEKEYBINDS_PRESS, label))
catcher:Show()
end

-- The window.
local window
local ICON, GAP = 30, 3
local function slotButton(parent)
local b = CreateFrame("Button", nil, parent)
b:SetSize(ICON, ICON)
b.icon = b:CreateTexture(nil, "ARTWORK")
b.icon:SetAllPoints()
b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
b.border = b:CreateTexture(nil, "BACKGROUND")
b.border:SetPoint("TOPLEFT", -1, 1)
b.border:SetPoint("BOTTOMRIGHT", 1, -1)
b.border:SetColorTexture(0, 0, 0, 0.6)
b:RegisterForDrag("LeftButton")
b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
b:SetScript("OnReceiveDrag", function(self)
if not InCombatLockdown() and self.slot then
_G.PlaceAction(self.slot)
redraw()
end
end)
b:SetScript("OnDragStart", function(self)
if not InCombatLockdown() and self.slot then
_G.PickupAction(self.slot)
redraw()
end
end)
b:SetScript("OnClick", function(self, button)
if InCombatLockdown() or not self.slot then
return
end
if _G.GetCursorInfo() then
_G.PlaceAction(self.slot)
elseif button == "RightButton" then
_G.PickupAction(self.slot)
_G.ClearCursor()
end
redraw()
end)
b:SetScript("OnEnter", function(self)
if self.slot and _G.HasAction(self.slot) then
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetAction(self.slot)
GameTooltip:Show()
end
end)
b:SetScript("OnLeave", function() GameTooltip:Hide() end)
return b
end
local function keyButton(parent, width)
local b = ns.Frames.Button(parent, "", width)
b:SetHeight(20)
-- Key names ("c-NUMPAD1") are wider than the narrow column buttons: a small font, and the text
-- bounded to the button so a long one ends in "..." instead of spilling onto its neighbour.
if width < 40 and b.SetNormalFontObject then
b:SetNormalFontObject("GameFontNormalSmall")
b:SetHighlightFontObject("GameFontHighlightSmall")
b:SetDisabledFontObject("GameFontDisableSmall")
end
local fs = b.GetFontString and b:GetFontString()
if fs then
fs:SetWidth(width - 6)
fs:SetWordWrap(false)
end
b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
b:SetScript("OnClick", function(self, button)
if button == "RightButton" then
internal.Bind(self.command, nil)
redraw()
else
catchKey(self.command, self.macro, self.label or "")
end
end)
return b
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteStanceKeybinds", L.STANCEKEYBINDS_TITLE, {
width = 30 + 13 * (ICON + GAP) + 60, height = 470, layout = function() return module.db.window end,
})
window.keys, window.rows, window.macros = {}, {}, {}
local x0, y0 = 72, -64
for i = 1, SLOTS do
local k = keyButton(window, ICON + GAP - 1)
k:SetPoint("TOPLEFT", x0 + (i - 1) * (ICON + GAP), y0)
k.command, k.label = "ACTIONBUTTON" .. i, format(L.STANCEKEYBINDS_COLUMN, i)
window.keys[i] = k
end
window.hint = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
window.hint:SetPoint("BOTTOMLEFT", 16, 12)
window.hint:SetPoint("RIGHT", -16, 0)
window.hint:SetJustifyH("LEFT")
window.hint:SetText(L.STANCEKEYBINDS_HINT)
window.macroTitle = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
window:SetScript("OnShow", function() redraw() end)
window:Hide()
end
function redraw()
if not (window and window:IsShown()) then
return
end
for i, k in ipairs(window.keys) do
k:SetText(keyText(k.command))
end
local stances = internal.Stances()
local y = -90
for r, stance in ipairs(stances) do
local row = window.rows[r]
if not row then
row = { icon = window:CreateTexture(nil, "ARTWORK"), slots = {} }
row.icon:SetSize(ICON, ICON)
row.key = keyButton(window, 44)
for i = 1, SLOTS do
row.slots[i] = slotButton(window)
end
window.rows[r] = row
end
row.icon:SetPoint("TOPLEFT", 16, y)
row.icon:SetTexture(stance.icon)
row.icon:Show()
for i = 1, SLOTS do
local b = row.slots[i]
b.slot = stance.first + i - 1
b:SetPoint("TOPLEFT", 72 + (i - 1) * (ICON + GAP), y)
b.icon:SetTexture(_G.GetActionTexture(b.slot))
b:Show()
end
if stance.form then
row.key.command, row.key.label = "SHAPESHIFTBUTTON" .. stance.form, stance.name
row.key:SetPoint("TOPLEFT", 72 + SLOTS * (ICON + GAP) + 4, y - 5)
row.key:SetText(keyText(row.key.command))
row.key:Show()
else
row.key:Hide()
end
y = y - ICON - GAP - 2
end
for r = #stances + 1, #window.rows do
local row = window.rows[r]
row.icon:Hide()
row.key:Hide()
for _, b in ipairs(row.slots) do
b:Hide()
end
end
-- Macros: a key straight onto each.
window.macroTitle:SetPoint("TOPLEFT", 16, y - 8)
window.macroTitle:SetText(L.STANCEKEYBINDS_MACROS)
y = y - 30
local general, character = _G.GetNumMacros()
local list = {}
for i = 1, (general or 0) do list[#list + 1] = i end
for i = 1, (character or 0) do list[#list + 1] = (_G.MAX_ACCOUNT_MACROS or 120) + i end
local perRow, width = 3, 150
for n, index in ipairs(list) do
local name, icon = _G.GetMacroInfo(index)
local m = window.macros[n]
if not m then
m = { icon = window:CreateTexture(nil, "ARTWORK"), key = keyButton(window, 64) }
m.icon:SetSize(20, 20)
m.text = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
m.text:SetWidth(60)
m.text:SetJustifyH("LEFT")
m.text:SetWordWrap(false)
window.macros[n] = m
end
local col, line = (n - 1) % perRow, math.floor((n - 1) / perRow)
local mx, my = 16 + col * width, y - line * 24
m.icon:SetPoint("TOPLEFT", mx, my)
m.icon:SetTexture(icon)
m.text:SetPoint("LEFT", m.icon, "RIGHT", 3, 0)
m.text:SetText(name)
m.key:SetPoint("LEFT", m.text, "RIGHT", 2, 0)
m.key.command, m.key.macro, m.key.label = "MACRO " .. tostring(name), name, name
m.key:SetText(keyText("MACRO " .. tostring(name)))
m.icon:Show()
m.text:Show()
m.key:Show()
end
for n = #list + 1, #window.macros do
local m = window.macros[n]
m.icon:Hide()
m.text:Hide()
m.key:Hide()
end
end
function module.Toggle()
if not window then
makeWindow()
end
window:SetShown(not window:IsShown())
end
module.actions = {
{ name = L.STANCEKEYBINDS_OPEN, button = L.STANCEKEYBINDS_OPEN_BUTTON, description = L.STANCEKEYBINDS_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.STANCEKEYBINDS_MACRO_WHAT, "Keybinds - MFS", "INV_Misc_Key_03", "/stancekeys"),
}
local queue = ns.Frames.Coalesce(function() redraw() end, 0.2, module)
function module:OnEnable()
self:On("UPDATE_BINDINGS", queue)
self:On("ACTIONBAR_SLOT_CHANGED", queue)
self:On("UPDATE_SHAPESHIFT_FORMS", queue)
self:On("UPDATE_MACROS", queue)
for _, event in ipairs({ "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED", "PLAYER_TALENT_UPDATE" }) do
if ns.HasEvent(event) then
self:On(event, onSpec)
end
end
self:On("PLAYER_ENTERING_WORLD", onSpec)
ns.Slash.Add("MFSSTANCEKEYS", "/stancekeys", function() module.Toggle() end, L.STANCEKEYBINDS_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSSTANCEKEYS", "/stancekeys")
if window then
window:Hide()
end
if catcher then
catcher:Hide()
end
end
function module:OnOptionChanged(key)
if key == "perSpec" and self.db.perSpec then
self.db.lastSpec = activeSpec()
self.db.specs[self.db.lastSpec] = internal.Snapshot()
end
end
