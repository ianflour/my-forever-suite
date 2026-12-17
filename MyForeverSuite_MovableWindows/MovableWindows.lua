local _, ns = ...
local ipairs, pairs, type, setmetatable = ipairs, pairs, type, setmetatable
local InCombatLockdown, UIParent, GetMouseFoci = InCombatLockdown, UIParent, GetMouseFoci
local GetCursorPosition, CreateFrame = GetCursorPosition, CreateFrame
local GetPhysicalScreenSize, GameTooltip = GetPhysicalScreenSize, GameTooltip
local TooltipDataProcessor, C_Timer, IsShiftKeyDown = TooltipDataProcessor, C_Timer, IsShiftKeyDown
local tostring = tostring
local _G = _G
local L = ns.L
local Keys = ns.Keys
local module = ns.NewModule("MovableWindows", L.MOVABLEWINDOWS_DESC, {
enabled = false,
moveKey = "shift",
area = "anywhere",
remember = "always",
resetKey = "ctrl",
resetClick = "right",
positions = {},
scaleKey = "ctrl",
scales = {},
})
module.title = L.MOVABLEWINDOWS_TITLE
module.category = "interface"
module.presets = { developer = { enabled = true } }
module.added = "1.0.0"
module.perProfile = { positions = true, scales = true }
module.options = {
Keys.Option("moveKey", L.MOVABLEWINDOWS_KEY, L.MOVABLEWINDOWS_KEY_DESC),
{
key = "area", name = L.MOVABLEWINDOWS_AREA, description = L.MOVABLEWINDOWS_AREA_DESC,
choices = {
{ "anywhere", L.MOVABLEWINDOWS_AREA_ANYWHERE },
{ "title", L.MOVABLEWINDOWS_AREA_TITLE },
},
added = "1.6.0",
},
{
key = "remember", name = L.MOVABLEWINDOWS_REMEMBER, description = L.MOVABLEWINDOWS_REMEMBER_DESC,
choices = {
{ "always", L.MOVABLEWINDOWS_REMEMBER_ALWAYS },
{ "session", L.MOVABLEWINDOWS_REMEMBER_SESSION },
{ "never", L.MOVABLEWINDOWS_REMEMBER_NEVER },
},
},
{
key = "resetClick", name = L.MOVABLEWINDOWS_RESET_CLICK, description = L.MOVABLEWINDOWS_RESET_CLICK_DESC,
choices = {
{ "right", L.MOVABLEWINDOWS_CLICK_RIGHT },
{ "middle", L.MOVABLEWINDOWS_CLICK_MIDDLE },
{ "left", L.MOVABLEWINDOWS_CLICK_LEFT },
{ "off", L.MOVABLEWINDOWS_CLICK_OFF },
},
},
Keys.Option("resetKey", L.MOVABLEWINDOWS_RESET_KEY, L.MOVABLEWINDOWS_RESET_KEY_DESC),
{
key = "scaleKey", name = L.MOVABLEWINDOWS_SCALE_KEY, description = L.MOVABLEWINDOWS_SCALE_KEY_DESC,
choices = {
{ "shift", L.KEY_SHIFT },
{ "ctrl", L.KEY_CTRL },
{ "alt", L.KEY_ALT },
{ "off", L.MOVABLEWINDOWS_CLICK_OFF },
},
added = "1.6.0",
},
}
local resetKeyOption = module.options[#module.options - 1]
resetKeyOption.shown = function(db) return db.resetClick ~= "off" end
resetKeyOption.conflicts = {
{
key = "moveKey",
when = function(db) return db.resetClick == "left" and db.resetKey == db.moveKey end,
text = L.MOVABLEWINDOWS_RESET_IS_MOVE,
},
}
local RESET_BUTTONS = { right = "RightButton", middle = "MiddleButton", left = "LeftButton" }
module.notice = {
{ text = L.MOVABLEWINDOWS_NOTICE, description = L.MOVABLEWINDOWS_NOTICE_DESC },
ns.Gamepad.LimitedNotice(),
{
text = L.MOVABLEWINDOWS_OPENMAP, description = L.MOVABLEWINDOWS_OPENMAP_DESC,
shown = function() return ns.WorldMap.OpenMap() ~= nil end,
},
}
local NAMES = {
"CharacterFrame", "PlayerSpellsFrame", "ProfessionsBookFrame", "ProfessionsFrame",
"FriendsFrame", "CommunitiesFrame", "PVEFrame", "PVPUIFrame", "AchievementFrame",
"CollectionsJournal", "EncounterJournal", "MacroFrame", "ClassTrainerFrame", "InspectFrame",
"DressUpFrame", "MailFrame", "OpenMailFrame", "MerchantFrame", "BankFrame", "GuildBankFrame",
"AuctionHouseFrame", "GossipFrame", "QuestFrame", "TradeFrame", "TabardFrame",
"PetitionFrame", "GuildRegistrarFrame", "ItemTextFrame", "ItemSocketingFrame",
"TimeManagerFrame", "CalendarFrame", "AddonList", "LootFrame", "ContainerFrameCombinedBags",
"SettingsPanel",
"TokenFrame", "LFGParentFrame", "TaxiFrame", "FlightMapFrame", "ChannelFrame",
"ChatConfigFrame", "GuildControlUI", "QuestLogPopupDetailFrame", "HelpFrame",
"WorldMapFrame",
"SocialUIFrame",
"GameMenuFrame",
"LegacySystemFrame",
"BattlefieldMapTab",
}
local FULL_SCREEN = {
WorldMapFrame = function(frame) return frame.IsMaximized and frame:IsMaximized() end,
}
local OWNED = {
WorldMapFrame = function() return ns.WorldMap.OpenMap() ~= nil end,
}
local function owned(name)
local other = OWNED[name]
return other and other() or false
end
local SHARED = { QuestFrame = "GossipFrame" }
local SHARING = {}
for _, into in pairs(SHARED) do
SHARING[into] = true
end
ns.Migrate(8, function(db)
for _, root in ipairs(ns.Store.Roots(db)) do
local data = type(root.data) == "table" and root.data.MovableWindows
if type(data) == "table" then
for _, key in ipairs({ "positions", "scales" }) do
local saved = data[key]
if type(saved) == "table" then
for name, into in pairs(SHARED) do
if saved[into] == nil then
saved[into] = saved[name]
end
saved[name] = nil
end
end
end
end
end
end)
local MAX_BAGS = 13
for i = 1, MAX_BAGS do
NAMES[#NAMES + 1] = "ContainerFrame" .. i
end
local weak = { __mode = "k" }
local nameOf = setmetatable({}, weak)
local original = setmetatable({}, weak)
local wasMovable = setmetatable({}, weak)
local wasClamped = setmetatable({}, weak)
local wasUserPlaced = setmetatable({}, weak)
local baseScale = setmetatable({}, weak)
local session = {}
local sessionScales = {}
local dragging
local placing = false
local NO_SCALE = { WorldMapFrame = true, BattlefieldMapTab = true }
local SCALE_MIN, SCALE_MAX, SCALE_STEP = 50, 200, 5
local function keyOf(frame)
local name = nameOf[frame]
return SHARED[name] or name
end
local function positionOf(name)
if module.db.remember == "always" then
return module.db.positions[name]
end
return session[name]
end
local function scaleOf(name)
if module.db.remember == "always" then
return module.db.scales[name]
end
return sessionScales[name]
end
local function canMove(frame)
if InCombatLockdown() and frame:IsProtected() or owned(nameOf[frame]) then
return false
end
local fullScreen = FULL_SCREEN[nameOf[frame]]
return not (fullScreen and fullScreen(frame))
end
local function place(frame)
if placing or frame == dragging or not module.enabled then
return
end
local name = keyOf(frame)
local p, percent = positionOf(name), scaleOf(name)
if not ((p or percent) and canMove(frame)) then
return
end
placing = true
if percent then
if baseScale[frame] == nil then
local scale = frame:GetScale()
baseScale[frame] = ns.IsNumber(scale) and scale > 0 and scale or 1
end
frame:SetScale(baseScale[frame] * percent / 100)
end
if p then
if original[frame] == nil then
original[frame] = ns.Frames.GetPoints(frame)
end
frame:ClearAllPoints()
frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end
placing = false
end
local function placeAll()
for frame in pairs(nameOf) do
place(frame)
end
end
local function putBack(frame)
if not ((original[frame] or baseScale[frame]) and canMove(frame)) then
return
end
placing = true
if baseScale[frame] then
frame:SetScale(baseScale[frame])
baseScale[frame] = nil
end
if original[frame] then
ns.Frames.SetPoints(frame, original[frame])
end
placing = false
end
local function putAllBack()
for frame in pairs(nameOf) do
putBack(frame)
end
end
local function putBackSharing(key)
for frame in pairs(nameOf) do
if keyOf(frame) == key then
putBack(frame)
end
end
end
local function held(key)
return key == "none" or Keys.IsDown(key)
end
local function resetWindow(frame)
local name = keyOf(frame)
session[name] = nil
module.db.positions[name] = nil
sessionScales[name] = nil
module.db.scales[name] = nil
putBackSharing(name)
end
local TITLE_HEIGHT = 28
local function onTitle(frame)
local top, scale = frame:GetTop(), frame:GetEffectiveScale()
if not (ns.IsNumber(top) and ns.IsNumber(scale)) or scale <= 0 then
return true
end
local _, y = GetCursorPosition()
y = y / scale
return y <= top and y >= top - TITLE_HEIGHT
end
local function startDrag(frame, button)
if dragging or not canMove(frame) then
return
end
local db = module.db
if button == RESET_BUTTONS[db.resetClick] and held(db.resetKey)
and not (button == "LeftButton" and db.resetKey == db.moveKey) then
resetWindow(frame)
return
end
if button ~= "LeftButton" or not held(db.moveKey) then
return
end
if db.area == "title" and not onTitle(frame) then
return
end
if original[frame] == nil then
original[frame] = ns.Frames.GetPoints(frame)
end
if wasMovable[frame] == nil then
wasMovable[frame] = frame:IsMovable() and true or false
end
if wasClamped[frame] == nil then
wasClamped[frame] = frame:IsClampedToScreen() and true or false
end
wasUserPlaced[frame] = frame:IsUserPlaced() and true or false
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:StartMoving()
dragging = frame
end
local function stopDrag(frame)
if dragging ~= frame then
return
end
dragging = nil
frame:StopMovingOrSizing()
frame:SetUserPlaced(wasUserPlaced[frame] or false)
local point, _, relativePoint, x, y = frame:GetPoint(1)
if not point then
return
end
local p = { point, relativePoint, x, y }
local name = keyOf(frame)
session[name] = p
if module.db.remember == "always" then
module.db.positions[name] = p
end
end
local function sharingShown(key)
for frame in pairs(nameOf) do
if keyOf(frame) == key and ns.IsTrue(frame:IsShown()) then
return true
end
end
return false
end
local NEVER_DELAY = 0.5
local function forgetClosed(name)
if not module.enabled or module.db.remember ~= "never" or sharingShown(name) then
return
end
session[name], sessionScales[name] = nil, nil
putBackSharing(name)
end
local function onHide(frame)
stopDrag(frame)
local name = keyOf(frame)
if module.db.remember == "never" and (session[name] or sessionScales[name]) then
if SHARING[name] then
C_Timer.After(NEVER_DELAY, function() forgetClosed(name) end)
else
forgetClosed(name)
end
end
end
local function onSetPoint(frame)
if placing or frame == dragging then
return
end
original[frame] = ns.Frames.GetPoints(frame)
place(frame)
end
local function onSetScale(frame)
if placing or baseScale[frame] == nil then
return
end
local scale = frame:GetScale()
if ns.IsNumber(scale) and scale > 0 then
baseScale[frame] = scale
place(frame)
end
end
local function hook(name)
local frame = _G[name]
if type(frame) ~= "table" or nameOf[frame] or not frame.HookScript or owned(name) then
return
end
nameOf[frame] = name
module:HookScript(frame, "OnMouseDown", startDrag)
module:HookScript(frame, "OnMouseUp", stopDrag)
module:HookScript(frame, "OnShow", place)
module:HookScript(frame, "OnHide", onHide)
module:Hook(frame, "SetPoint", onSetPoint)
module:Hook(frame, "SetScale", onSetScale)
local title = frame.TitleContainer
if type(title) == "table" and title.HookScript then
module:HookScript(title, "OnMouseDown", function(_, button)
startDrag(frame, button)
end)
module:HookScript(title, "OnMouseUp", function()
stopDrag(frame)
end)
end
end
local USED = { Button = true, CheckButton = true, EditBox = true, Slider = true, ScrollFrame = true,
Model = true, PlayerModel = true, DressUpModel = true, TabardModel = true, CinematicModel = true,
ModelScene = true }
local MAX_DEPTH = 20
local function windowAt()
local focus = GetMouseFoci and GetMouseFoci()[1]
if type(focus) ~= "table" or not focus.GetParent then
return nil
end
if focus.IsForbidden and focus:IsForbidden() or focus.GetObjectType and USED[focus:GetObjectType()] then
return nil
end
local frame = focus
for _ = 1, MAX_DEPTH do
if nameOf[frame] then
return frame
end
frame = frame:GetParent()
if not frame or frame.IsForbidden and frame:IsForbidden() then
return nil
end
end
return nil
end
local function onGlobalMouseDown(_, button)
local db = module.db
local resetting = button == RESET_BUTTONS[db.resetClick] and held(db.resetKey)
if dragging or not (resetting or button == "LeftButton" and held(db.moveKey)) then
return
end
local frame = windowAt()
if frame then
startDrag(frame, button)
end
end
local function onGlobalMouseUp()
if dragging then
stopDrag(dragging)
end
end
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6,
FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local catcher
local hovered
local function windowUnderMouse()
local x, y = GetCursorPosition()
local best, bestRank
for frame, name in pairs(nameOf) do
if not NO_SCALE[name] and ns.IsTrue(frame:IsVisible()) then
local scale = frame:GetEffectiveScale()
local left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
if ns.IsNumber(scale) and scale > 0 and ns.IsNumber(left) and ns.IsNumber(right)
and ns.IsNumber(top) and ns.IsNumber(bottom)
and x >= left * scale and x <= right * scale and y >= bottom * scale and y <= top * scale then
local rank = (STRATA[frame:GetFrameStrata()] or 0) * 10000 + frame:GetFrameLevel()
if not best or rank > bestRank then
best, bestRank = frame, rank
end
end
end
end
return best
end
local function onWheel(_, delta)
local frame = hovered
if dragging or not (frame and canMove(frame)) then
return
end
local name = keyOf(frame)
local old = scaleOf(name) or 100
local new = old + (delta > 0 and SCALE_STEP or -SCALE_STEP)
new = new < SCALE_MIN and SCALE_MIN or new > SCALE_MAX and SCALE_MAX or new
if new == old then
return
end
local p = positionOf(name)
if p then
p[3], p[4] = p[3] * old / new, p[4] * old / new
end
sessionScales[name] = new
if module.db.remember == "always" then
module.db.scales[name] = new
end
place(frame)
end
local function watch(self)
if not (module.enabled and Keys.IsDown(module.db.scaleKey)) then
hovered = nil
self:Hide()
return
end
hovered = not dragging and windowUnderMouse() or nil
self:EnableMouseWheel(hovered ~= nil)
end
local function onModifier()
local want = Keys.IsDown(module.db.scaleKey)
if want and not catcher then
catcher = CreateFrame("Frame", nil, UIParent)
catcher:SetAllPoints(UIParent)
catcher:SetFrameStrata("TOOLTIP")
catcher:EnableMouse(false)
catcher:EnableMouseWheel(false)
catcher:SetScript("OnUpdate", watch)
catcher:SetScript("OnMouseWheel", onWheel)
catcher:Hide()
end
if catcher then
catcher:SetShown(want)
end
end
local function hookAll()
for _, name in ipairs(NAMES) do
hook(name)
end
placeAll()
end
module.actions = {
{
name = L.MOVABLEWINDOWS_RESET, button = L.MOVABLEWINDOWS_RESET_BUTTON,
description = L.MOVABLEWINDOWS_RESET_DESC,
fn = function()
module.db.positions = {}
module.db.scales = {}
for name in pairs(session) do
session[name] = nil
end
for name in pairs(sessionScales) do
sessionScales[name] = nil
end
putAllBack()
ns.Print(L.MOVABLEWINDOWS_RESET_DONE)
end,
},
}
local pinned = setmetatable({}, weak)
local seen = setmetatable({}, weak)
local natural = setmetatable({}, weak)
local border
local function identity(data)
local kind, id, guid = data.type, data.id, data.guid
if not (ns.IsReadable(kind) and ns.IsReadable(id) and ns.IsReadable(guid)) then
return nil
end
return tostring(kind) .. ":" .. tostring(id) .. ":" .. tostring(guid) .. (IsShiftKeyDown() and ":s" or "")
end
local function pin(tooltip)
local width, scale, minimum = natural[tooltip], tooltip:GetEffectiveScale(), tooltip:GetMinimumWidth()
local _, height = GetPhysicalScreenSize()
if not (width and ns.IsNumber(scale) and scale > 0 and ns.IsNumber(minimum)
and ns.IsNumber(height) and height > 0) then
return false
end
local wanted = width - (border or 0) + 768 / height / scale / 2
if wanted <= minimum then
return false
end
tooltip:SetMinimumWidth(wanted)
pinned[tooltip] = tooltip:GetMinimumWidth()
return true
end
local function unpin(tooltip)
local ours = pinned[tooltip]
if ours then
pinned[tooltip] = nil
local minimum = tooltip:GetMinimumWidth()
if ns.IsNumber(minimum) and minimum == ours then
tooltip:SetMinimumWidth(0)
end
end
end
local function forget(tooltip)
unpin(tooltip)
seen[tooltip], natural[tooltip] = nil, nil
end
local function steady(tooltip, data)
if tooltip ~= GameTooltip then
return
end
local id = type(data) == "table" and identity(data)
if not id then
seen[tooltip], natural[tooltip] = nil, nil
return
end
if seen[tooltip] == id then
pin(tooltip)
return
end
seen[tooltip], natural[tooltip] = id, nil
unpin(tooltip)
C_Timer.After(0, function()
if seen[tooltip] ~= id or pinned[tooltip] or not module.enabled then
return
end
local width = tooltip:GetWidth()
if ns.IsTrue(tooltip:IsShown()) and ns.IsNumber(width) and width > 0 then
natural[tooltip] = width
if not pin(tooltip) then
return
end
tooltip:Show()
if border then
return
end
local asked = pinned[tooltip]
C_Timer.After(0, function()
if border or seen[tooltip] ~= id or pinned[tooltip] ~= asked then
return
end
local now = tooltip:GetWidth()
if ns.IsNumber(now) then
border = now > asked and now - asked or 0
unpin(tooltip)
if pin(tooltip) then
tooltip:Show()
end
end
end)
end
end)
end
function module:OnEnable()
if TooltipDataProcessor and TooltipDataProcessor.AllTypes then
self:TooltipPostCall(TooltipDataProcessor.AllTypes, steady)
self:HookScript(GameTooltip, "OnHide", forget)
self:HookScript(GameTooltip, "OnTooltipCleared", unpin)
self:Hook(GameTooltip, "SetOwner", unpin)
end
hookAll()
self:On("ADDON_LOADED", hookAll)
self:On("GLOBAL_MOUSE_DOWN", onGlobalMouseDown)
self:On("GLOBAL_MOUSE_UP", onGlobalMouseUp)
self:On("MODIFIER_STATE_CHANGED", onModifier)
self:On("PLAYER_REGEN_ENABLED", placeAll)
end
function module:OnDisable()
if dragging then
stopDrag(dragging)
end
if catcher then
catcher:Hide()
end
hovered = nil
forget(GameTooltip)
putAllBack()
for frame, movable in pairs(wasMovable) do
if canMove(frame) then
frame:SetMovable(movable)
end
wasMovable[frame] = nil
end
for frame, clamped in pairs(wasClamped) do
if canMove(frame) then
frame:SetClampedToScreen(clamped)
end
wasClamped[frame] = nil
end
end
function module:OnOptionChanged(key)
if key == "remember" then
if module.db.remember == "always" then
for name, p in pairs(session) do
module.db.positions[name] = p
end
for name, percent in pairs(sessionScales) do
module.db.scales[name] = percent
end
end
end
end
