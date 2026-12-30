local _, ns = ...
local format, type, tremove, sort = string.format, type, table.remove, table.sort
local cos, sin, rad, floor = math.cos, math.sin, math.rad, math.floor
local abs, max = math.abs, math.max
local ipairs, pairs, next, wipe = ipairs, pairs, next, wipe
local CreateFrame, GetCursorPosition = CreateFrame, GetCursorPosition
local L = ns.L
local Errors = ns.Errors
local Keys = ns.Keys
local Colors = ns.Colors
local RED = RED_FONT_COLOR and { RED_FONT_COLOR:GetRGB() } or { 1, 0.1, 0.1 }
local GOLD = NORMAL_FONT_COLOR and { NORMAL_FONT_COLOR:GetRGB() } or { 1, 0.82, 0 }
local GREEN = GREEN_FONT_COLOR and { GREEN_FONT_COLOR:GetRGB() } or { 0.1, 1, 0.1 }
local WHITE = { 1, 1, 1 }
local GRAY = Colors.GRAY
local GOLD_CODE = Colors.Code(GOLD[1], GOLD[2], GOLD[3])
local module = ns.NewModule("MinimapButton", L.MINIMAPBUTTON_DESC, {
enabled = false,
where = "minimap",
shared = true,
swapClicks = true,
keysLeftClick = true,
menuSide = "auto",
menuShows = "windows",
menuOrder = "groups",
menuCustomize = true,
menuProfiles = true,
errorsKey = "shift",
clearModifier = "ctrl",
clearAllKey = "alt",
saved = {
angle = 200,
},
quickToggles = {},
gameToggles = {},
})
module.title = L.MINIMAPBUTTON_TITLE
module.category = "system"
module.presets = { developer = { options = { menuSide = "left", menuCustomize = false, menuProfiles = false } } }
module.added = "0.8.0"
module.perProfile = { quickToggles = true, gameToggles = true }
ns.Migrate(1, function(db)
local saved = db.modules or {}
local old = saved.ErrorCatcher
if not (old and (old.minimap ~= nil or old.clearModifier ~= nil)) then
return
end
local db = saved.MinimapButton or {}
saved.MinimapButton = db
ns.MoveSettings(old, db, { "clearModifier" })
if old.minimap == false then
db.where = "compartment"
end
if type(old.saved) == "table" and old.saved.angle then
db.saved = db.saved or {}
db.saved.angle = old.saved.angle
old.saved.angle = nil
end
old.minimap, old.clearModifier = nil, nil
end)
local button
local compartment
local shared
local KEY_ACTIONS = {
{ setting = "errorsKey", hint = L.MINIMAPBUTTON_HINT_ERRORS,
run = function() Errors.Toggle() end },
{ setting = "clearModifier", hint = L.MINIMAPBUTTON_HINT_CLEAR,
run = function() Errors.ClearSession() end },
{ setting = "clearAllKey", hint = L.MINIMAPBUTTON_HINT_CLEAR_ALL,
run = function() Errors.ClearAll() end },
}
local KEY_NAMES = {}
for _, choice in ipairs(Keys.CHOICES) do
KEY_NAMES[choice[1]] = choice[2]
end
local QUICK_GROUPS = {
{ L.MINIMAPBUTTON_GROUP_LOOT, key = "loot" },
{ L.MINIMAPBUTTON_GROUP_NPCS, key = "npcs" },
{ L.MINIMAPBUTTON_GROUP_WORLD, key = "world" },
{ L.MINIMAPBUTTON_GROUP_NAMEPLATES, key = "nameplates" },
{ L.MINIMAPBUTTON_GROUP_GATHERING, key = "gathering", kinds = true },
{ L.MINIMAPBUTTON_GROUP_OTHER, key = "other" },
}
local QUICK_KEYS = {}
for _, group in ipairs(QUICK_GROUPS) do
QUICK_KEYS[group.key] = true
end
local Kit = ns.SettingsKit
-- Picking something doesn't close the menu: click outside it or press Escape.
local function stayOpen()
return MenuResponse and MenuResponse.Refresh
end
local GROUP_COLOR = Colors.Code(GRAY[1], GRAY[2], GRAY[3])
local MAX_ROWS, ROW_HEIGHT = 18, 20
local function byTitle(a, b)
return a.title < b.title
end
local function offerable(other)
return other and not other.alwaysOn and not other.unavailable and not other.locked
end
local function defaultGroup(other)
return QUICK_KEYS[other.quickToggle] and other.quickToggle or nil
end
local function isQuick(name, other)
local picked = module.db.quickToggles[name]
if picked ~= nil then
return picked and true or false
end
return defaultGroup(other) ~= nil
end
local function setQuick(name, other, on)
local picked = nil
if on ~= (defaultGroup(other) ~= nil) then
picked = on
end
module.db.quickToggles[name] = picked
end
local function quickLists()
local groups, added = {}, {}
for _, name in ipairs(ns.order) do
local other = ns.modules[name]
if offerable(other) and isQuick(name, other) then
local key, lists = defaultGroup(other), groups
if not key then
key = Kit.CategoryOf(other)
lists = key == "other" and groups or added
end
local list = lists[key] or {}
lists[key] = list
list[#list + 1] = { name = name, module = other, title = other.title or name }
end
end
for _, lists in ipairs({ groups, added }) do
for _, list in pairs(lists) do
sort(list, byTitle)
end
end
return groups, added
end
local function addGroup(root, label, entries)
if not (entries and #entries > 0) then
return false
end
if label then
root:CreateTitle(GROUP_COLOR .. label .. "|r")
end
for _, entry in ipairs(entries) do
local name, other = entry.name, entry.module
root:CreateCheckbox(entry.title,
function() return ns.ModuleOn(other) end,
function()
ns.SetEnabled(name, not ns.ModuleOn(other))
end)
end
return true
end
local function addKinds(root)
local gathering = ns.Providers.Get("gatheringNodes")
local kinds = gathering and gathering.Kinds and gathering.Kinds() or {}
if #kinds > 0 then
root:CreateTitle(GROUP_COLOR .. L.MINIMAPBUTTON_GATHERING_SHOWS .. "|r")
for _, kind in ipairs(kinds) do
root:CreateCheckbox(kind.name, kind.IsShown, function()
kind.Toggle()
ns.RefreshSetting("GatheringMap")
end)
end
end
end
local function isGameQuick(toggle)
return module.db.gameToggles[toggle.key] ~= false
end
local function gameSettingToggles()
local list = {}
for _, toggle in ipairs(ns.GameToggles.List()) do
if toggle.game ~= false then
list[#list + 1] = toggle
end
end
return list
end
local function addGameToggles(root)
local shown = {}
for _, toggle in ipairs(gameSettingToggles()) do
if isGameQuick(toggle) then
shown[#shown + 1] = toggle
end
end
if #shown == 0 then
return
end
root:CreateTitle(GROUP_COLOR .. L.MINIMAPBUTTON_GROUP_GAME .. "|r")
for _, toggle in ipairs(shown) do
local box = root:CreateCheckbox(toggle.text,
function() return toggle.IsOn() end,
function() toggle:Click() end)
if box.SetEnabled then
box:SetEnabled(function() return toggle:Usable() end)
end
if box.SetTooltip and toggle.Tooltip then
box:SetTooltip(toggle.Tooltip)
end
end
end
local function moduleTooltip(entry)
local other = entry.module
return function(tooltip)
tooltip:SetText(entry.title, 1, 1, 1)
if type(other.description) == "string" and other.description ~= "" then
tooltip:AddLine(other.description, GOLD[1], GOLD[2], GOLD[3], true)
end
end
end
local function customizeItems(_, root)
root:CreateTitle(L.MINIMAPBUTTON_CUSTOMIZE_NAME)
local byCategory = {}
for _, name in ipairs(ns.order) do
local other = ns.modules[name]
if offerable(other) then
local key = Kit.CategoryOf(other)
local list = byCategory[key] or {}
byCategory[key] = list
list[#list + 1] = { name = name, module = other, title = other.title or name }
end
end
for _, category in ipairs(Kit.CATEGORIES) do
local entries = byCategory[category[1]]
if entries then
sort(entries, byTitle)
local sub = root:CreateButton(category[2])
if #entries > MAX_ROWS and sub.SetScrollMode then
sub:SetScrollMode(MAX_ROWS * ROW_HEIGHT)
end
for _, entry in ipairs(entries) do
local name, other = entry.name, entry.module
local box = sub:CreateCheckbox(entry.title,
function() return isQuick(name, other) end,
function() setQuick(name, other, not isQuick(name, other)) end)
if box.SetTooltip then
box:SetTooltip(moduleTooltip(entry))
end
end
end
end
local toggles = gameSettingToggles()
if #toggles > 0 then
local sub = root:CreateButton(L.MINIMAPBUTTON_GROUP_GAME)
for _, toggle in ipairs(toggles) do
local box = sub:CreateCheckbox(toggle.text,
function() return isGameQuick(toggle) end,
function()
if isGameQuick(toggle) then
module.db.gameToggles[toggle.key] = false
else
module.db.gameToggles[toggle.key] = nil
end
end)
if box.SetTooltip and toggle.Tooltip then
box:SetTooltip(toggle.Tooltip)
end
end
end
root:CreateDivider()
local reset = root:CreateButton(L.MINIMAPBUTTON_CUSTOMIZE_RESET, function()
wipe(module.db.quickToggles)
wipe(module.db.gameToggles)
return MenuResponse and MenuResponse.Refresh
end)
if reset.SetEnabled then
reset:SetEnabled(function()
return next(module.db.quickToggles) ~= nil or next(module.db.gameToggles) ~= nil
end)
end
end
local function offeredLists(byCategory)
local lists = {}
for _, name in ipairs(ns.order) do
local other = ns.modules[name]
if offerable(other) and isQuick(name, other) then
local key = byCategory and Kit.CategoryOf(other) or "all"
local list = lists[key] or {}
lists[key] = list
list[#list + 1] = { name = name, module = other, title = other.title or name }
end
end
for _, list in pairs(lists) do
sort(list, byTitle)
end
return lists
end
local function addProfiles(root)
local Profiles = ns.Profiles
if not module.db.menuProfiles or Profiles.Count() < 2 then
return
end
root:CreateDivider()
local sub = root:CreateButton(format(L.MINIMAPBUTTON_PROFILE, Profiles.Name(Profiles.Current())))
for _, id in ipairs(Profiles.List()) do
sub:CreateRadio(Profiles.Name(id), function(value)
return Profiles.Current() == value
end, function(value)
Profiles.SwitchAndSay(value)
return stayOpen()
end, id)
end
end
-- The suite's windows and tools that have a macro, and slash commands without one, grouped by
-- their module's category: one short entry per module.
module.internal = module.internal or {}
local internal = module.internal
local NOTE_ICON = "Interface\\Icons\\INV_Misc_Note_01"
function internal.WindowEntries()
local entries, seen = {}, {}
local function add(owner, label, icon, run)
local key = owner or label
if seen[key] then
return
end
seen[key] = true
local other = owner and ns.modules[owner]
entries[#entries + 1] = {
label = label, icon = icon, run = run,
category = other and Kit.CategoryOf(other) or "system",
}
end
local covered = {}
for _, entry in ipairs(ns.Slash.Available()) do
covered[(entry.body:match("^(%S+)") or ""):lower()] = true
add(entry.owner, entry.label, entry.iconPath, entry.body)
end
for _, command in ipairs(ns.Slash.Commands and ns.Slash.Commands() or {}) do
local slash = command.slash:lower()
if not covered[slash] and slash ~= "/mfs" then
local other = command.owner and ns.modules[command.owner]
add(command.owner, other and other.title or command.slash, NOTE_ICON, command.slash)
end
end
return entries
end
local function addWindows(root)
root:CreateTitle(GROUP_COLOR .. L.MINIMAPBUTTON_GROUP_WINDOWS .. "|r")
local byCategory, any = {}, false
for _, entry in ipairs(internal.WindowEntries()) do
local list = byCategory[entry.category] or {}
byCategory[entry.category] = list
list[#list + 1] = entry
any = true
end
if not any then
root:CreateTitle(GROUP_COLOR .. L.MINIMAPBUTTON_NO_WINDOWS .. "|r")
return
end
for _, category in ipairs(Kit.CATEGORIES) do
local list = byCategory[category[1]]
if list then
sort(list, function(a, b) return a.label < b.label end)
local sub = root:CreateButton(category[2])
for _, entry in ipairs(list) do
sub:CreateButton(format("|T%s:16:16:0:0:64:64:5:59:5:59|t  %s", entry.icon, entry.label), function()
ns.Slash.Run(entry.run)
return stayOpen()
end)
end
end
end
end
-- Every module, by category, to turn on and off: nothing missing from the menu.
local function addAllModules(root)
local byCategory = {}
for _, name in ipairs(ns.order) do
local other = ns.modules[name]
if offerable(other) then
local key = Kit.CategoryOf(other)
local list = byCategory[key] or {}
byCategory[key] = list
list[#list + 1] = { name = name, module = other, title = other.title or name }
end
end
root:CreateDivider()
local all = root:CreateButton(L.MINIMAPBUTTON_ALL_MODULES)
for _, category in ipairs(Kit.CATEGORIES) do
local entries = byCategory[category[1]]
if entries then
sort(entries, byTitle)
local sub = all:CreateButton(category[2])
if #entries > MAX_ROWS and sub.SetScrollMode then
sub:SetScrollMode(MAX_ROWS * ROW_HEIGHT)
end
for _, entry in ipairs(entries) do
local name, other = entry.name, entry.module
local box = sub:CreateCheckbox(entry.title,
function() return ns.ModuleOn(other) end,
function() ns.SetEnabled(name, not ns.ModuleOn(other)) end)
if box.SetTooltip then
box:SetTooltip(moduleTooltip(entry))
end
end
end
end
end
local function quickMenuItems(_, root)
root:CreateTitle(ns.title)
local shows = module.db.menuShows
if shows ~= "toggles" then
addWindows(root)
end
if shows == "windows" then
addAllModules(root)
addProfiles(root)
return
end
if shows == "both" then
root:CreateDivider()
end
local order = module.db.menuOrder
if order == "category" then
local lists = offeredLists(true)
for _, category in ipairs(Kit.CATEGORIES) do
addGroup(root, category[2], lists[category[1]])
end
addKinds(root)
elseif order == "title" then
addGroup(root, nil, offeredLists(false).all)
addKinds(root)
else
local groups, added = quickLists()
for _, group in ipairs(QUICK_GROUPS) do
if group.key == "other" then
for _, category in ipairs(Kit.CATEGORIES) do
addGroup(root, category[2], added[category[1]])
end
end
if addGroup(root, group[1], groups[group.key]) and group.kinds then
addKinds(root)
end
end
end
addGameToggles(root)
addAllModules(root)
addProfiles(root)
if not module.db.menuCustomize then
return
end
root:CreateDivider()
local customize = root:CreateButton(L.MINIMAPBUTTON_CUSTOMIZE_OPEN, function()
ns.OpenSettings(module.name)
return stayOpen()
end)
if customize.SetTooltip then
customize:SetTooltip(function(tooltip)
tooltip:SetText(L.MINIMAPBUTTON_CUSTOMIZE_NAME, 1, 1, 1)
tooltip:AddLine(L.MINIMAPBUTTON_CUSTOMIZE_OPEN_DESC, GOLD[1], GOLD[2], GOLD[3], true)
end)
end
end
local function openCustomize()
local owner = GetMouseFoci and GetMouseFoci()[1]
ns.Menus.Open(owner or UIParent, customizeItems)
end
local function menuAnchor(side)
local parent = GetAppropriateTopLevelParent()
local x, y = InputUtil.GetCursorPosition(parent)
local _, _, _, left = parent:GetPointByName("TOPLEFT")
if left then
x = x - left
end
local corner = (y < parent:GetHeight() / 2 and "BOTTOM" or "TOP")
.. (side == "left" and "RIGHT" or "LEFT")
return AnchorUtil.CreateAnchor(corner, parent, "BOTTOMLEFT", x, y)
end
local function quickMenu(owner)
local side = module.db.menuSide
if ns.Gamepad.On() then
ns.Menus.Open(owner, quickMenuItems, side ~= "auto" and AnchorUtil and menuAnchor(side) or nil)
return
end
if not (MenuUtil and MenuUtil.CreateContextMenu) then
return
end
if side ~= "auto" and Menu and Menu.GetManager and Menu.PopulateDescription
and MenuUtil.CreateRootMenuDescription and MenuVariants and AnchorUtil and InputUtil
and GetAppropriateTopLevelParent then
local root = MenuUtil.CreateRootMenuDescription(MenuVariants.GetDefaultContextMenuMixin())
Menu.PopulateDescription(quickMenuItems, owner, root)
if Menu.GetManager():OpenMenu(owner, root, menuAnchor(side)) then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
end
return
end
MenuUtil.CreateContextMenu(owner, quickMenuItems)
end
local function menuButton()
return module.db.swapClicks and "LeftButton" or "RightButton"
end
local function keyButton()
local db = module.db
return (db.swapClicks and not db.keysLeftClick) and "RightButton" or "LeftButton"
end
local function onClick(owner, mouse)
if mouse == keyButton() and Errors.IsOn() then
for _, action in ipairs(KEY_ACTIONS) do
if Keys.IsDown(module.db[action.setting]) then
action.run()
return
end
end
end
if mouse == menuButton() then
quickMenu(owner)
return
end
if not (ns.WelcomePending() and ns.OpenAbout()) then
ns.OpenSettings()
end
end
local function addCount(label, count, color)
if count > 0 then
GameTooltip:AddDoubleLine(label, count, 1, 1, 1, color[1], color[2], color[3])
else
GameTooltip:AddDoubleLine(label, L.MINIMAPBUTTON_TIP_NONE, 1, 1, 1, GRAY[1], GRAY[2], GRAY[3])
end
end
local function addHint(action, click, minor)
local color = minor and GRAY or WHITE
GameTooltip:AddDoubleLine(action, click, color[1], color[2], color[3], GREEN[1], GREEN[2],
GREEN[3])
end
local function showTooltip(owner, drag)
GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
GameTooltip:AddDoubleLine(ns.title, ns.version, GOLD[1], GOLD[2], GOLD[3], GRAY[1], GRAY[2],
GRAY[3])
local errors = Errors.IsOn()
if errors then
addCount(L.MINIMAPBUTTON_TIP_SESSION, Errors.SessionCount(), RED)
addCount(L.MINIMAPBUTTON_TIP_SAVED, Errors.SavedCount(), GOLD)
GameTooltip:AddLine(" ")
end
local swapped = module.db.swapClicks
local settingsClick = swapped and L.MINIMAPBUTTON_RIGHT_CLICK or L.MINIMAPBUTTON_LEFT_CLICK
local keyClick = keyButton() == "RightButton" and L.MINIMAPBUTTON_KEY_RIGHT_CLICK
or L.MINIMAPBUTTON_KEY_LEFT_CLICK
addHint(ns.WelcomePending() and L.MINIMAPBUTTON_HINT_WELCOME or L.MINIMAPBUTTON_HINT_SETTINGS,
settingsClick)
addHint(module.db.menuShows == "windows" and L.MINIMAPBUTTON_HINT_WINDOWS or L.MINIMAPBUTTON_HINT_TOGGLES, swapped and L.MINIMAPBUTTON_LEFT_CLICK or L.MINIMAPBUTTON_RIGHT_CLICK)
if errors then
for _, action in ipairs(KEY_ACTIONS) do
local key = module.db[action.setting]
if key ~= "none" and KEY_NAMES[key] then
addHint(action.hint, format(keyClick, GOLD_CODE .. KEY_NAMES[key] .. "|r"), true)
end
end
end
if drag then
addHint(L.MINIMAPBUTTON_HINT_MOVE, L.MINIMAPBUTTON_LEFT_DRAG, true)
end
GameTooltip:Show()
end
local function refresh()
local count = Errors.SessionCount()
if compartment then
compartment.text = count > 0 and format(L.MINIMAPBUTTON_COMPARTMENT_COUNT, ns.title, count)
or ns.title
end
for _, b in ipairs({ button or false, shared or false }) do
if b then
if not b.count then
b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
b.count:SetPoint("BOTTOMRIGHT", 2, 1)
end
b.count:SetText(count > 0 and count or "")
end
end
end
local REACH = 40
local function place()
local saved = module.db.saved
local x, y
if saved.x and saved.y then
x, y = saved.x, saved.y
else
local angle = rad(saved.angle or 200)
local radius = Minimap:GetWidth() / 2 + 10
x, y = cos(angle), sin(angle)
if ns.MinimapPins.Square() then
local far = max(abs(x), abs(y))
x, y = x / far, y / far
end
x, y = x * radius, y * radius
end
button:ClearAllPoints()
button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end
local function cursorOnMap()
local x, y = Minimap:GetCenter()
local scale = Minimap:GetEffectiveScale()
local cx, cy = GetCursorPosition()
return cx / scale - x, cy / scale - y
end
local grabX, grabY
local function clamp(v, limit)
return v < -limit and -limit or v > limit and limit or v
end
local function follow()
local x, y = cursorOnMap()
local limit = Minimap:GetWidth() / 2 + REACH
local saved = module.db.saved
saved.x = floor(clamp(x - grabX, limit) + 0.5)
saved.y = floor(clamp(y - grabY, limit) + 0.5)
place()
end
local function startDrag(self)
GameTooltip_Hide()
local x, y = cursorOnMap()
local bx, by = self:GetCenter()
local mx, my = Minimap:GetCenter()
local ratio = self:GetEffectiveScale() / Minimap:GetEffectiveScale()
grabX, grabY = x - (bx * ratio - mx), y - (by * ratio - my)
self:SetScript("OnUpdate", follow)
end
local refreshShared
local function resetPlace()
local saved = module.db.saved
saved.x, saved.y, saved.angle = nil, nil, nil
if button and button:IsShown() then
place()
end
if type(saved.dbicon) == "table" then
saved.dbicon.minimapPos = 200
refreshShared()
end
end
local function onEnter(self)
showTooltip(self, true)
end
local function newMinimapButton()
local b = CreateFrame("Button", nil, Minimap)
-- Compact Minimap's button collector takes it into its drawer.
b.mfsCollect = true
b:SetSize(31, 31)
b:SetFrameStrata("MEDIUM")
b:SetFrameLevel(Minimap:GetFrameLevel() + 8)
b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
b:RegisterForDrag("LeftButton")
b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local background = b:CreateTexture(nil, "BACKGROUND")
background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
background:SetSize(24, 24)
background:SetPoint("CENTER")
local icon = b:CreateTexture(nil, "ARTWORK")
icon:SetTexture(ns.icon)
icon:SetSize(18, 18)
icon:SetPoint("CENTER")
icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
local border = b:CreateTexture(nil, "OVERLAY")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
border:SetSize(50, 50)
border:SetPoint("TOPLEFT")
b:SetScript("OnClick", onClick)
b:SetScript("OnDragStart", startDrag)
b:SetScript("OnDragStop", function(self)
self:SetScript("OnUpdate", nil)
end)
b:SetScript("OnEnter", onEnter)
b:SetScript("OnLeave", GameTooltip_Hide)
return b
end
local function compartmentFrame()
local frame = AddonCompartmentFrame
if frame and frame.RegisterAddon then
return frame
end
end
local function addCompartment()
local frame = compartmentFrame()
if compartment or not frame then
return
end
compartment = {
text = ns.title,
icon = ns.icon,
notCheckable = true,
registerForAnyClick = true,
func = function(_, input)
onClick(frame, type(input) == "table" and input.buttonName or input)
end,
funcOnEnter = function(owner)
showTooltip(type(owner) == "table" and owner.IsObjectType and owner or frame, false)
end,
funcOnLeave = GameTooltip_Hide,
}
refresh()
frame:RegisterAddon(compartment)
end
local function removeCompartment()
local frame = compartmentFrame()
local entries = frame and frame.registeredAddons
if compartment and entries then
for i = #entries, 1, -1 do
if entries[i] == compartment then
tremove(entries, i)
end
end
if frame.UpdateDisplay then
frame:UpdateDisplay()
end
end
compartment = nil
end
local SHARED_NAME = ns.name
local function iconLibs()
local LibStub = _G.LibStub
if type(LibStub) ~= "table" then
return
end
local ldb = LibStub("LibDataBroker-1.1", true)
local icons = LibStub("LibDBIcon-1.0", true)
if ldb and icons then
return ldb, icons
end
end
local function sharedButton()
local ldb, icons = iconLibs()
if not icons then
return
end
if not icons:IsRegistered(SHARED_NAME) then
local saved = module.db.saved
if type(saved.dbicon) ~= "table" then
saved.dbicon = { minimapPos = saved.angle or 200 }
end
local object = ldb:GetDataObjectByName(SHARED_NAME) or ldb:NewDataObject(SHARED_NAME, {
type = "launcher",
label = ns.title,
icon = ns.icon,
OnClick = function(owner, mouse) onClick(owner, mouse) end,
OnEnter = function(owner) showTooltip(owner, true) end,
OnLeave = GameTooltip_Hide,
})
saved.dbicon.hide = nil
icons:Register(SHARED_NAME, object, saved.dbicon)
end
return icons:GetMinimapButton(SHARED_NAME), icons
end
refreshShared = function()
local _, icons = iconLibs()
if shared and icons and icons.Refresh then
icons:Refresh(SHARED_NAME, module.db.saved.dbicon)
end
end
local function hideShared()
local _, icons = iconLibs()
if shared and icons then
icons:Hide(SHARED_NAME)
end
end
local function update()
local where = module.enabled and module.db.where or "none"
local onMap = (where == "minimap" or where == "both") and Minimap
local b, icons
if onMap and module.db.shared then
b, icons = sharedButton()
end
if b then
shared = b
icons:Show(SHARED_NAME)
ns.Providers.Set("minimapButton", { frame = b })
else
hideShared()
end
if onMap and not b then
button = button or newMinimapButton()
place()
button:Show()
ns.Providers.Set("minimapButton", { frame = button })
elseif button then
button:SetScript("OnUpdate", nil)
button:Hide()
end
if not onMap then
ns.Providers.Set("minimapButton", nil)
end
if where == "compartment" or where == "both" then
addCompartment()
else
removeCompartment()
end
refresh()
end
module.options = {
{
key = "where",
name = L.MINIMAPBUTTON_WHERE,
description = L.MINIMAPBUTTON_WHERE_DESC,
choices = {
{ "minimap", L.MINIMAPBUTTON_WHERE_MINIMAP },
{ "compartment", L.MINIMAPBUTTON_WHERE_COMPARTMENT },
{ "both", L.MINIMAPBUTTON_WHERE_BOTH },
},
},
{
key = "shared",
name = L.MINIMAPBUTTON_SHARED,
description = L.MINIMAPBUTTON_SHARED_DESC,
added = "1.11.0",
},
{
key = "swapClicks",
name = L.MINIMAPBUTTON_SWAP,
description = L.MINIMAPBUTTON_SWAP_DESC,
added = "1.0.0-beta.1",
},
{
key = "keysLeftClick",
name = L.MINIMAPBUTTON_KEYS_LEFT,
description = L.MINIMAPBUTTON_KEYS_LEFT_DESC,
requires = "swapClicks",
added = "1.0.0-beta.1",
},
{
key = "menuSide",
name = L.MINIMAPBUTTON_MENU_SIDE,
description = L.MINIMAPBUTTON_MENU_SIDE_DESC,
choices = {
{ "auto", L.MINIMAPBUTTON_MENU_SIDE_AUTO },
{ "left", L.MINIMAPBUTTON_MENU_SIDE_LEFT },
{ "right", L.MINIMAPBUTTON_MENU_SIDE_RIGHT },
},
added = "1.0.0-beta.1",
},
{
key = "menuShows",
name = L.MINIMAPBUTTON_MENU_SHOWS,
description = L.MINIMAPBUTTON_MENU_SHOWS_DESC,
choices = {
{ "windows", L.MINIMAPBUTTON_MENU_SHOWS_WINDOWS },
{ "toggles", L.MINIMAPBUTTON_MENU_SHOWS_TOGGLES },
{ "both", L.MINIMAPBUTTON_MENU_SHOWS_BOTH },
},
added = "1.12.0",
},
{
key = "menuOrder",
name = L.MINIMAPBUTTON_MENU_ORDER,
description = L.MINIMAPBUTTON_MENU_ORDER_DESC,
choices = {
{ "groups", L.MINIMAPBUTTON_MENU_ORDER_GROUPS },
{ "category", L.MINIMAPBUTTON_MENU_ORDER_CATEGORY },
{ "title", L.MINIMAPBUTTON_MENU_ORDER_TITLE },
},
added = "1.4.0",
},
{
key = "menuCustomize",
name = L.MINIMAPBUTTON_MENU_CUSTOMIZE,
description = L.MINIMAPBUTTON_MENU_CUSTOMIZE_DESC,
added = "1.5.0",
},
{
key = "menuProfiles",
name = L.MINIMAPBUTTON_MENU_PROFILES,
description = L.MINIMAPBUTTON_MENU_PROFILES_DESC,
added = "1.7.0",
},
Keys.Option("errorsKey", L.MINIMAPBUTTON_ERRORS_KEY, L.MINIMAPBUTTON_ERRORS_KEY_DESC),
Keys.Option("clearModifier", L.MINIMAPBUTTON_CLEAR_KEY, L.MINIMAPBUTTON_CLEAR_KEY_DESC, nil,
"0.9.0"),
Keys.Option("clearAllKey", L.MINIMAPBUTTON_CLEAR_ALL_KEY, L.MINIMAPBUTTON_CLEAR_ALL_KEY_DESC),
}
module.actions = {
{
name = L.MINIMAPBUTTON_CUSTOMIZE_NAME,
button = L.MINIMAPBUTTON_CUSTOMIZE,
description = L.MINIMAPBUTTON_CUSTOMIZE_DESC,
fn = openCustomize,
},
{
name = L.MINIMAPBUTTON_PLACE_NAME,
button = L.MINIMAPBUTTON_PLACE_RESET,
description = L.MINIMAPBUTTON_PLACE_RESET_DESC,
fn = resetPlace,
},
}
local SECTIONS = {
where = L.MINIMAPBUTTON_SECTION_BUTTON, shared = L.MINIMAPBUTTON_SECTION_BUTTON,
swapClicks = L.MINIMAPBUTTON_SECTION_BUTTON,
keysLeftClick = L.MINIMAPBUTTON_SECTION_BUTTON,
menuSide = L.MINIMAPBUTTON_SECTION_TOGGLES, menuShows = L.MINIMAPBUTTON_SECTION_TOGGLES, menuOrder = L.MINIMAPBUTTON_SECTION_TOGGLES,
menuCustomize = L.MINIMAPBUTTON_SECTION_TOGGLES, menuProfiles = L.MINIMAPBUTTON_SECTION_TOGGLES,
errorsKey = L.MINIMAPBUTTON_SECTION_ERRORS, clearModifier = L.MINIMAPBUTTON_SECTION_ERRORS,
clearAllKey = L.MINIMAPBUTTON_SECTION_ERRORS,
}
local ERROR_OPTIONS = { keysLeftClick = true, errorsKey = true, clearModifier = true, clearAllKey = true }
for _, option in ipairs(module.options) do
if option.key == "errorsKey" or option.key == "clearAllKey" then
option.added = "0.9.0"
end
option.section = SECTIONS[option.key]
if ERROR_OPTIONS[option.key] then
option.available = Errors.IsOn
option.needs = L.SETTINGS_NEEDS_MODULE:format(L.ERRORCATCHER_TITLE)
end
end
module.actions[1].section = L.MINIMAPBUTTON_SECTION_TOGGLES
module.actions[2].section = L.MINIMAPBUTTON_SECTION_BUTTON
local function onChanged()
if module.enabled then
refresh()
end
end
Errors.OnChanged(onChanged)
ns.OnWelcomed(onChanged)
local function onShapeChanged()
if button and button:IsShown() then
place()
end
end
function module:OnEnable()
ns.MinimapPins.OnShapeChanged(onShapeChanged, true)
update()
end
function module:OnDisable()
ns.MinimapPins.OnShapeChanged(onShapeChanged, false)
update()
end
function module:OnOptionChanged(key)
if key == "where" or key == "shared" then
update()
end
end
module.screenshot = {
id = "minimap",
name = L.SCREENSHOTS_SCENE_MINIMAP,
modules = { MinimapButton = { where = "minimap" } },
open = function()
local shown = (shared and shared:IsShown() and shared) or (button and button:IsShown() and button)
if not (module.enabled and shown) then
return L.SCREENSHOTS_NO_BUTTON
end
showTooltip(shown, true)
end,
isShown = function() return GameTooltip:IsVisible() and true or false end,
close = function() GameTooltip:Hide() end,
}
