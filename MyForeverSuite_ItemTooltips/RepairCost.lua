local _, ns = ...
local InRepairMode = InRepairMode
local L = ns.L
local ItemTooltip = ns.ItemTooltip
local module = ns.modules.ItemTooltips:NewPart({
key = "repairCost", name = L.ITEMTOOLTIPS_REPAIRCOST, description = L.REPAIRCOST_DESC,
section = L.REPAIRCOST_TITLE, added = "0.9.0",
}, {
repairCost = false,
})
local function addRepairCost(tooltip, data)
if not module.enabled then
return
end
local cost = data.repairCost
if not (ns.IsNumber(cost) and cost > 0) then
return
end
if InRepairMode and InRepairMode() then
return
end
ItemTooltip.AddInfo(tooltip, L.REPAIRCOST_LINE, ns.Money(cost), module.db.align, "white")
end
function module:OnEnable()
ItemTooltip.OnPrices(addRepairCost, module)
end
