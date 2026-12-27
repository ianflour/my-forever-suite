local _, ns = ...
local format, pairs = string.format, pairs
local GetMoney, UnitGUID, UnitName, GameTooltip = GetMoney, UnitGUID, UnitName, GameTooltip
local L = ns.L
local module = ns.NewModule("NetWorth", L.NETWORTH_DESC, {
enabled = false,
account = true,
characters = {},
})
module.title = L.NETWORTH_TITLE
module.category = "items"
module.options = {
{ key = "account", name = L.NETWORTH_ACCOUNT, description = L.NETWORTH_ACCOUNT_DESC },
}
local function money(copper)
return GetMoneyString and GetMoneyString(copper, true) or tostring(copper)
end
local function bagsValue()
local total = 0
ns.Bags.Each(function(_, _, info)
if info and info.itemID and not info.hasNoValue then
local price = ns.Prices.Vendor(info.itemID) or 0
total = total + price * (info.stackCount or 1)
end
end, true)
return total
end
local function remember()
local guid = UnitGUID("player")
if not guid then
return
end
local entry = module.db.characters[guid] or {}
entry.name = UnitName("player")
entry.money = GetMoney()
entry.bags = bagsValue()
module.db.characters[guid] = entry
return entry
end
local rememberSoon = ns.Frames.Coalesce(remember, 1, module)
-- What the tooltip shows: the saved bag value (kept fresh by BAG_UPDATE_DELAYED), and gold read now.
-- Only the very first look scans the bags.
local function cached()
local guid = UnitGUID("player")
local entry = guid and module.db.characters[guid]
if not (entry and entry.bags) then
return remember()
end
entry.money = GetMoney()
return entry
end
module.internal = { Cached = cached, Remember = remember }
local function addLines(tooltip)
local mine = cached()
if not mine then
return
end
tooltip:AddLine(" ")
tooltip:AddLine(L.NETWORTH_TITLE)
tooltip:AddDoubleLine(L.NETWORTH_GOLD, money(mine.money), 1, 1, 1, 1, 1, 1)
tooltip:AddDoubleLine(L.NETWORTH_BAGS, money(mine.bags), 1, 1, 1, 1, 1, 1)
tooltip:AddDoubleLine(L.NETWORTH_TOTAL, money(mine.money + mine.bags), 1, 0.82, 0, 1, 1, 1)
if module.db.account then
local total, count = 0, 0
for _, entry in pairs(module.db.characters) do
total = total + (entry.money or 0) + (entry.bags or 0)
count = count + 1
end
if count > 1 then
tooltip:AddDoubleLine(format(L.NETWORTH_ACCOUNT_TOTAL, count), money(total), 1, 0.82, 0, 1, 1, 1)
end
end
tooltip:Show()
end
local function onBackpackEnter(button)
if module.enabled and GameTooltip:IsOwned(button) then
addLines(GameTooltip)
end
end
function module:OnEnable()
local backpack = _G.MainMenuBarBackpackButton
if backpack then
self:HookScript(backpack, "OnEnter", onBackpackEnter)
end
self:On("PLAYER_MONEY", rememberSoon)
self:On("BAG_UPDATE_DELAYED", rememberSoon)
self:On("PLAYER_ENTERING_WORLD", rememberSoon)
rememberSoon()
end
module.actions = {
{
name = L.NETWORTH_PRINT, button = L.NETWORTH_PRINT_BUTTON, description = L.NETWORTH_PRINT_DESC,
fn = function()
local mine = remember()
if mine then
ns.Print(format(L.NETWORTH_LINE, money(mine.money), money(mine.bags), money(mine.money + mine.bags)))
end
end,
},
}
