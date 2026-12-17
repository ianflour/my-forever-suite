local _, ns = ...
local _G, pcall = _G, pcall
local Enum, C_Item, C_TooltipComparison = Enum, C_Item, C_TooltipComparison
local IsModifiedClick = IsModifiedClick
local GetCVarBool = C_CVar and C_CVar.GetCVarBool or GetCVarBool
local L = ns.L
local Equipment, Professions = ns.Equipment, ns.Professions
local module = ns.modules.ItemTooltips:NewPart({
key = "craftedCompare", name = L.CRAFTEDCOMPARE_TITLE, description = L.CRAFTEDCOMPARE_DESC,
section = L.CRAFTEDCOMPARE_TITLE, added = "1.1.0",
choices = {
{ "usable", L.CRAFTEDCOMPARE_USABLE },
{ "professions", L.CRAFTEDCOMPARE_PROFESSIONS },
{ "off", L.CRAFTEDCOMPARE_OFF },
},
}, {
craftedCompare = "usable",
})
local RECIPE = Enum.ItemClass and Enum.ItemClass.Recipe or 9
local CRAFTS_GEAR = {
[1] = 165,
[2] = 197,
[3] = 202,
[4] = Professions.BLACKSMITHING,
[10] = 755,
}
local function craftedGear(data)
if not (ns.IsText(data.guid, true) and ns.IsText(data.hyperlink, true)) then
return nil
end
local recipe = ns.IsNumber(data.id) and data.id
if not (recipe and C_Item and C_Item.GetItemInfoInstant) then
return nil
end
local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(recipe)
local line = classID == RECIPE and CRAFTS_GEAR[subclassID]
if not line then
return nil
end
local link = data.hyperlink
local itemID, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
if not itemID or itemID == recipe or not ns.IsText(equipLoc, true) then
return nil
end
if not Equipment.CanUse(link) then
return nil
end
if module.db.craftedCompare == "professions" and not Professions.Rank(line) then
return nil
end
return link
end
local function onShowCompare(tooltip, anchorFrame)
if not (IsModifiedClick("COMPAREITEMS") or GetCVarBool("alwaysCompareItems")) then
return
end
tooltip = tooltip or _G.GameTooltip
local data = tooltip and tooltip.GetPrimaryTooltipData and tooltip:GetPrimaryTooltipData()
local link = data and craftedGear(data)
if link then
pcall(C_TooltipComparison.CompareItem, { hyperlink = link }, tooltip, anchorFrame)
end
end
function module:OnEnable()
if C_TooltipComparison and C_TooltipComparison.CompareItem then
self:Hook("GameTooltip_ShowCompareItem", onShowCompare)
end
end
