local _, ns = ...
local _G, ipairs, pairs, type, CreateFrame = _G, ipairs, pairs, type, CreateFrame
local format, UnitLevel, UnitName, UnitPVPName = string.format, UnitLevel, UnitName, UnitPVPName
local HasPetUI, SetPortraitTexture = HasPetUI, SetPortraitTexture
local L = ns.L
local Colors = ns.Colors
local module = ns.NewModule("CharacterWindow", L.CHARACTERWINDOW_DESC, {
enabled = false,
sideTabs = true,
colorTitle = true,
durability = "always",
weaponSkills = true,
itemLevel = false,
itemLevelSize = 14,
itemLevelOutline = "default",
itemLevelSmooth = false,
enchants = false,
inspect = true,
})
module.title = L.CHARACTERWINDOW_TITLE
module.presets = { developer = { options = { enchants = true } } }
module.category = "character"
module.internal = {}
local internal = module.internal
internal.SIDES = {
RIGHT = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist" },
LEFT = { "Hands", "Waist", "Legs", "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1" },
BOTTOM = { "MainHand", "SecondaryHand", "Ranged" },
}
ns.Migrate(1, function(db)
local saved = db.modules or {}
local old = saved.DurabilityBars
if not old then
return
end
local db = saved.CharacterFrame or {}
saved.CharacterFrame = db
db.durability = old.enabled == false and "off" or old.show
saved.DurabilityBars = nil
end)
module.options = {
{
key = "sideTabs", name = L.CHARACTERWINDOW_SIDETABS, description = L.CHARACTERWINDOW_SIDETABS_DESC,
changed = "0.8.0",
},
{ key = "colorTitle", name = L.CHARACTERWINDOW_COLORTITLE, description = L.CHARACTERWINDOW_COLORTITLE_DESC },
{
key = "weaponSkills", name = L.CHARACTERWINDOW_WEAPONSKILLS,
description = L.CHARACTERWINDOW_WEAPONSKILLS_DESC, added = "0.8.2",
},
{
key = "durability", name = L.CHARACTERWINDOW_DURABILITY,
description = L.CHARACTERWINDOW_DURABILITY_DESC, added = "0.8.0",
section = L.CHARACTERWINDOW_SECTION_ITEMS,
choices = {
{ "always", L.CHARACTERWINDOW_DURABILITY_ALWAYS },
{ "worn", L.CHARACTERWINDOW_DURABILITY_WORN },
{ "half", L.CHARACTERWINDOW_DURABILITY_HALF },
{ "quarter", L.CHARACTERWINDOW_DURABILITY_QUARTER },
{ "off", L.CHARACTERWINDOW_DURABILITY_OFF },
},
},
{
key = "itemLevel", name = L.CHARACTERWINDOW_ITEMLEVEL, description = L.CHARACTERWINDOW_ITEMLEVEL_DESC,
section = L.CHARACTERWINDOW_SECTION_ITEMS, added = "1.10.0",
},
{
key = "itemLevelSize", name = L.CHARACTERWINDOW_ITEMLEVEL_SIZE,
description = L.CHARACTERWINDOW_ITEMLEVEL_SIZE_DESC,
section = L.CHARACTERWINDOW_SECTION_ITEMS, added = "1.10.0", requires = "itemLevel",
min = 8, max = 32, step = 2, format = L.ICONMARK_PIXELS,
},
ns.Fonts.OutlineOption("itemLevelOutline", L.CHARACTERWINDOW_SECTION_ITEMS,
{ added = "1.10.0", requires = "itemLevel" }),
ns.Fonts.SmoothOption("itemLevelSmooth", L.CHARACTERWINDOW_SECTION_ITEMS,
{ added = "1.10.0", requires = "itemLevel" }),
{
key = "enchants", name = L.CHARACTERWINDOW_ENCHANTS, description = L.CHARACTERWINDOW_ENCHANTS_DESC,
section = L.CHARACTERWINDOW_SECTION_ITEMS, added = "1.10.0",
},
{
key = "inspect", name = L.CHARACTERWINDOW_INSPECT, description = L.CHARACTERWINDOW_INSPECT_DESC,
section = L.CHARACTERWINDOW_SECTION_ITEMS, added = "1.10.0",
shown = function(db)
return db.itemLevel or db.enchants
end,
},
}
local ADDON = "Blizzard_UIPanels_Game"
local STATS = 1
local SPACING = 2
local BOTTOM = 6
local MODEL_RAISE = 20
local started
local tabs = {}
local numSidebars = 0
local panes
local petPane
local function frameOf(index)
return _G.GetPaperDollSideBarFrame and _G.GetPaperDollSideBarFrame(index)
end
local function isPet(index)
return frameOf(index) == petPane
end
local function updateTitle()
local frame = _G.CharacterFrame
if not (module.db.colorTitle and (frame.activeSubframe or "PaperDollFrame") == "PaperDollFrame") then
return
end
local text = frame:GetTitleText()
local level = Colors.Text(NORMAL_FONT_COLOR, UnitLevel("player"))
local name = UnitPVPName("player") or UnitName("player")
local color = Colors.Class("player")
text:SetText(format(L.CHARACTERWINDOW_TITLE_FORMAT, level, color and Colors.Text(color, name) or name))
text:SetTextColor(1, 1, 1)
end
local function restoreTitle()
_G.CharacterFrame:UpdateTitle()
end
local function updateLevelLine()
local hide = module.enabled and module.db.colorTitle
local line, paperDoll = _G.PaperDollLevelInfo, _G.PaperDollFrame
if line then
line:SetAlpha(hide and 0 or 1)
end
local host, scene = paperDoll.TopBackgroundStripHost, paperDoll.CharacterModelScene
if not (host and host.TopBackgroundStrip and scene) then
return
end
host:SetAlpha(hide and 0 or 1)
local controls, pane = scene.ControlFrame, _G.CharacterFrameLeftPaneHost
if controls and pane then
controls:SetPoint("TOP", pane, "TOP", 0, hide and -6 or -40)
end
if scene.SetViewTranslation then
scene:SetViewTranslation(0, hide and MODEL_RAISE or 0)
end
if hide then
scene:SetPoint("TOPLEFT", host, "TOPLEFT")
scene:SetPoint("TOPRIGHT", host, "TOPRIGHT")
else
scene:SetPoint("TOPLEFT", host.TopBackgroundStrip, "BOTTOMLEFT")
scene:SetPoint("TOPRIGHT", host.TopBackgroundStrip, "BOTTOMRIGHT")
end
end
local function sideTabsOn()
return module.db.sideTabs and not ns.Gamepad.On()
end
local function collapsed()
return _G.CharacterFrame:IsRightPaneCollapsed()
end
local function updateHeader()
if sideTabsOn() then
_G.PaperDollSidebarTabs:Hide()
end
end
local function anchorPanes(up)
local host = _G.CharacterFrame.RightPaneHost
for pane, stats in pairs(panes) do
if up then
pane:SetPoint("TOPLEFT", host, "TOPLEFT")
else
pane:SetPoint("TOPLEFT", host.StoneBg, "BOTTOMLEFT")
end
if stats then
pane.ScrollBox:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -30, up and 4 or 30)
pane.ScrollBar:SetPoint("BOTTOMLEFT", pane.ScrollBox, "BOTTOMRIGHT", 0, up and 10 or 0)
end
end
host.StoneBg:SetAlpha(up and 0 or 1)
end
local function showHeader()
anchorPanes(false)
_G.PaperDollSidebarTabs:SetShown(_G.PaperDollFrame:IsShown() and not collapsed())
end
local function applyHeader()
if sideTabsOn() then
anchorPanes(true)
updateHeader()
else
showHeader()
end
end
local function petPortrait(tab)
SetPortraitTexture(tab.Icon, "pet")
if tab.UpdateIconInterior then
tab:UpdateIconInterior()
end
end
local function tooltipFor(info, tab)
return function(tooltip)
_G.GameTooltip_SetTitle(tooltip, info.name)
local reason = info.disabledTooltip
if type(reason) == "function" then
reason = reason()
end
if not tab.active and reason then
_G.GameTooltip_AddErrorLine(tooltip, reason, true)
end
return true
end
end
local function fit(frame, last, count, height)
local bottom, lastBottom = frame:GetBottom(), last and last:GetBottom()
if count == 0 or height <= 0 or not (bottom and lastBottom) then
return 1
end
local scale = (lastBottom - bottom - BOTTOM - count * SPACING) / (count * height)
return scale < 1 and scale > 0 and scale or 1
end
local function refreshTabs()
local frame = _G.CharacterFrame
local show = sideTabsOn() and frame:IsShown()
local onPaperDoll = _G.PaperDollFrame:IsShown() and not collapsed()
local last
for _, tab in ipairs(frame.ModeTabs.Tabs) do
if tab:IsShown() then
last = tab
end
end
local count, height = 0, 0
for index = STATS + 1, numSidebars do
local tab = tabs[index]
local visible = show and last and (not isPet(index) or HasPetUI()) and true or false
tab:SetShown(visible)
if visible then
count, height = count + 1, tab:GetHeight()
end
end
local scale = fit(frame, last, count, height)
local above = last
local ownSelected
for index = STATS + 1, numSidebars do
local tab = tabs[index]
if tab:IsShown() then
local pet = isPet(index)
tab:SetScale(scale)
tab:ClearAllPoints()
tab:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -SPACING / scale)
above = tab
local bar = frameOf(index)
local checked = onPaperDoll and bar and bar:IsShown() or false
ownSelected = ownSelected or checked
tab:SetChecked(checked)
tab.active = _G.PAPERDOLL_SIDEBARS[index].IsActive()
tab:SetAlpha(tab.active and 1 or 0.5)
tab.Icon:SetDesaturated(not tab.active)
if pet then
petPortrait(tab)
end
end
end
if show then
frame.ModeTabs.CharacterTab:SetChecked(_G.PaperDollFrame:IsShown() and not ownSelected)
end
updateHeader()
end
local function toggle(index)
local frame = _G.CharacterFrame
if frame:IsRightPaneCollapsed() then
frame:SetRightPaneCollapsed(false)
end
if not _G.PaperDollFrame:IsShown() then
_G.ToggleCharacter("PaperDollFrame", true)
end
_G.PaperDollFrame_SetSidebar(_G.PaperDollSidebarTabs, index)
refreshTabs()
end
local function onModeTabClicked(_, tab)
if sideTabsOn() and tab.frameName == "PaperDollFrame" then
_G.PaperDollFrame_SetSidebar(_G.PaperDollSidebarTabs, STATS)
end
end
local function copyIcon(icon, source)
local atlas = source.GetAtlas and source:GetAtlas()
if atlas then
icon:SetAtlas(atlas)
else
icon:SetTexture(source:GetTexture())
icon:SetTexCoord(source:GetTexCoord())
end
local width, height = source:GetSize()
icon:SetSize(36, width > 0 and 36 * height / width or 36)
end
local function makeTab(index)
local info = _G.PAPERDOLL_SIDEBARS[index]
local tab = CreateFrame("Frame", nil, _G.CharacterFrame, "LargeSideTabButtonTemplate")
tab:EnableMouse(true)
tab.tooltipText = info.name
local setup = tooltipFor(info, tab)
function tab:GetTooltipTextSetupFunction()
return setup
end
tab:Hide()
local source = _G["PaperDollSidebarTab" .. index]
if isPet(index) then
tab:SetFillToInterior(true)
elseif source then
copyIcon(tab.Icon, source.Icon)
end
tab:SetCustomOnMouseUpHandler(function(self, button, upInside)
if button == "LeftButton" and upInside and self.active then
toggle(index)
end
end)
return tab
end
local function start()
if started or not (_G.CharacterFrame and _G.PaperDollSidebarTabs and _G.PaperDollFrame
and _G.PAPERDOLL_SIDEBARS and _G.PaperDollFrame_SetSidebar) then
return
end
started = true
petPane = _G.CharacterStatsPanePetScrollBox
panes = {
[_G.CharacterStatsPaneScrollBox] = true,
[petPane] = true,
[_G.CharacterStatsPane] = false,
[_G.PaperDollFrame.EquipmentManagerPane] = false,
}
if _G.PaperDollFrame.TitleManagerPane then
panes[_G.PaperDollFrame.TitleManagerPane] = true
end
numSidebars = #_G.PAPERDOLL_SIDEBARS
for index = STATS + 1, numSidebars do
tabs[index] = makeTab(index)
end
module:HookScript(_G.PaperDollSidebarTabs, "OnShow", updateHeader)
module:HookScript(_G.PaperDollFrame, "OnShow", refreshTabs)
module:HookScript(_G.PaperDollFrame, "OnHide", refreshTabs)
module:Hook("PaperDollFrame_UpdateSidebarTabs", refreshTabs)
module:Hook("PaperDollFrame_SetSidebar", refreshTabs)
module:Hook(_G.CharacterFrame, "RefreshRightPane", refreshTabs)
module:Hook(_G.CharacterFrame, "UpdateTabLayout", refreshTabs)
module:Hook(_G.CharacterFrame, "SetSelectedModeTabByFrame", refreshTabs)
module:Hook(_G.CharacterFrame, "OnModeTabClicked", onModeTabClicked)
module:HookScript(_G.CharacterFrame, "OnShow", refreshTabs)
module:HookScript(_G.CharacterFrame, "OnHide", refreshTabs)
module:Hook(_G.CharacterFrame, "UpdateTitle", updateTitle)
applyHeader()
refreshTabs()
updateTitle()
updateLevelLine()
end
local function onPortrait(event, unit)
if not started then
return
end
if event == "UNIT_PORTRAIT_UPDATE" and ns.IsText(unit) and unit ~= "pet" then
return
end
for index, tab in pairs(tabs) do
if isPet(index) and tab:IsShown() then
petPortrait(tab)
end
end
end
local function onPet(_, unit)
if started and unit == "player" then
refreshTabs()
end
end
local function onTabsChanged()
if started and _G.CharacterFrame:IsShown() then
refreshTabs()
end
end
local function onLevel(_, unit)
if started and unit == "player" and _G.CharacterFrame:IsShown() then
updateTitle()
end
end
local function load()
start()
internal.updateDurability()
internal.updateDetails()
internal.updateWeaponSkills()
end
-- The side tabs, durability bars and item level marks are built the first time the character
-- window opens, not at login.
local opened
function internal.Opened()
return opened == true
end
local function onOpen()
if opened then
return
end
opened = true
load()
end
internal.onOpen = onOpen
local function prepare()
local frame = _G.CharacterFrame
if frame and not frame:IsShown() then
module:HookScript(frame, "OnShow", onOpen)
-- Inspected players' marks and the skills tab don't wait for your own window.
internal.updateDetails()
internal.updateWeaponSkills()
else
onOpen()
end
end
function module:OnEnable()
internal.enableDurability()
internal.enableWeaponSkills()
self:OnUnit("UNIT_LEVEL", { "player" }, onLevel)
self:OnUnit("UNIT_PET", { "player" }, onPet)
self:OnUnit("UNIT_PORTRAIT_UPDATE", { "pet" }, onPortrait)
self:On("PORTRAITS_UPDATED", onPortrait)
self:On("KNOWN_TITLES_UPDATE", onTabsChanged)
self:On("EQUIPMENT_SETS_CHANGED", onTabsChanged)
if started then
applyHeader()
refreshTabs()
updateTitle()
updateLevelLine()
internal.updateDurability()
internal.updateDetails()
internal.updateWeaponSkills()
elseif opened then
ns.AddOns.WhenLoaded(ADDON, load)
else
ns.AddOns.WhenLoaded(ADDON, prepare)
end
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, load)
ns.AddOns.Cancel(ADDON, prepare)
internal.updateDurability()
internal.updateDetails()
internal.updateWeaponSkills()
if not started then
return
end
showHeader()
for _, tab in pairs(tabs) do
tab:Hide()
end
_G.CharacterFrame.ModeTabs.CharacterTab:SetChecked(_G.PaperDollFrame:IsShown())
restoreTitle()
updateLevelLine()
end
function module:OnOptionChanged(key)
if key == "durability" then
internal.updateDurability()
return
elseif key == "itemLevel" or key == "itemLevelSize" or key == "itemLevelOutline" or key == "itemLevelSmooth"
or key == "enchants" or key == "inspect" then
internal.updateDetails()
return
elseif key == "weaponSkills" then
internal.updateWeaponSkills()
return
end
if not (self.enabled and started) then
return
end
if key == "sideTabs" then
applyHeader()
refreshTabs()
elseif key == "colorTitle" then
if self.db.colorTitle then
updateTitle()
else
restoreTitle()
end
updateLevelLine()
end
end
