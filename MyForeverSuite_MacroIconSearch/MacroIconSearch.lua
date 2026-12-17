local _, ns = ...
local pairs, ipairs, type, sort, lower, find = pairs, ipairs, type, table.sort, string.lower, string.find
local C_Container, C_Item, C_Spell = C_Container, C_Item, C_Spell
local GetInventoryItemID, GetInventoryItemTexture = GetInventoryItemID, GetInventoryItemTexture
local L = ns.L
local module = ns.NewModule("MacroIconSearch", L.MACROICONSEARCH_DESC, {
enabled = false,
})
module.title = L.MACROICONSEARCH_TITLE
module.category = "character"
module.added = "1.5.0"
local MACRO_UI = "Blizzard_MacroUI"
local WORN = 19
local box
local named
local searching = false
local function gather()
local list = {}
local function add(name, texture)
if ns.IsText(name) and name ~= "" and texture then
list[#list + 1] = { name = lower(name), texture = texture }
end
end
for name, ranks in pairs(ns.Spellbook.Ranks()) do
local top = ranks[#ranks]
add(name, top and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(top.id))
end
if C_Container and C_Container.GetContainerNumSlots and C_Item and C_Item.GetItemNameByID then
ns.Bags.Each(function(_, _, info)
if info and info.itemID then
add(C_Item.GetItemNameByID(info.itemID), info.iconFileID)
end
end)
for slot = 1, WORN do
local id = GetInventoryItemID("player", slot)
if id then
add(C_Item.GetItemNameByID(id), GetInventoryItemTexture("player", slot))
end
end
end
sort(list, function(a, b)
return a.name < b.name
end)
return list
end
local function matches(query)
named = named or gather()
local icons, seen = {}, {}
for _, entry in ipairs(named) do
if not seen[entry.texture] and find(entry.name, query, 1, true) then
seen[entry.texture] = true
icons[#icons + 1] = entry.texture
end
end
return icons
end
local function selector()
local popup = _G.MacroPopupFrame
local icons = popup and popup.IconSelector
if icons and type(icons.SetSelectionsDataProvider) == "function" then
return icons, popup
end
end
local function restore()
if not searching then
return
end
searching = false
local icons, popup = selector()
if icons and popup.GetIconByIndex and popup.GetNumIcons then
icons:SetSelectionsDataProvider(function(index)
return popup:GetIconByIndex(index)
end, function()
return popup:GetNumIcons()
end)
end
end
local function search(text)
if not module.enabled then
return
end
local query = lower(text)
if query == "" then
restore()
return
end
local icons = selector()
if not icons then
return
end
local found = matches(query)
searching = true
icons:SetSelectionsDataProvider(function(index)
return found[index]
end, function()
return #found
end)
end
local function tooltip(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.MACROICONSEARCH_TITLE, 1, 1, 1)
GameTooltip:AddLine(L.MACROICONSEARCH_TIP, nil, nil, nil, true)
GameTooltip:Show()
end
local function topRow(popup)
local border = popup.BorderBox
local label = border and border.IconSelectionText
local dropdown = border and border.IconTypeDropdown
if label and dropdown and label.GetRight and dropdown.GetLeft then
return label, dropdown
end
end
local GAP = 12
local MIN_WIDTH, BOTTOM_WIDTH = 40, 150
local function fit(popup)
local label, dropdown = topRow(popup)
if not (box and label) then
return
end
local left, right = label:GetRight(), dropdown:GetLeft()
if left and right then
local width = right - left - 2 * GAP
box:SetWidth(width > MIN_WIDTH and width or MIN_WIDTH)
end
box:SetShown(dropdown:IsShown())
end
local function makeBox(popup)
local border = popup.BorderBox
local label, dropdown = topRow(popup)
local anchor = dropdown or (border and border.OkayButton)
if not anchor then
return
end
local made = ns.SettingsKit.AddSearchBox(border, anchor, L.MACROICONSEARCH_BOX, search)
if not made then
return
end
if label then
made:ClearAllPoints()
made:SetPoint("RIGHT", dropdown, "LEFT", -GAP, 0)
made:SetHeight(20)
module:HookScript(dropdown, "OnShow", function()
fit(popup)
end)
module:HookScript(dropdown, "OnHide", function()
made:Hide()
end)
else
made:SetSize(BOTTOM_WIDTH, 20)
end
made:HookScript("OnEnter", tooltip)
made:HookScript("OnLeave", GameTooltip_Hide)
return made
end
local function onShow(popup)
named, searching = nil, false
box = box or makeBox(popup)
if box then
box:SetText("")
box:Show()
fit(popup)
end
end
local function onHide()
named, searching = nil, false
end
local function setup()
local popup = _G.MacroPopupFrame
if not (popup and selector()) then
return
end
module:HookScript(popup, "OnShow", onShow)
module:HookScript(popup, "OnHide", onHide)
if popup:IsShown() then
onShow(popup)
end
end
function module:OnEnable()
ns.AddOns.WhenLoaded(MACRO_UI, setup)
end
function module:OnDisable()
ns.AddOns.Cancel(MACRO_UI, setup)
restore()
named = nil
if box then
box:SetText("")
box:Hide()
end
end
