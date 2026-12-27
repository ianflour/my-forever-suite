local _, ns = ...
local format, select = string.format, select
local C_Container, C_Item, C_Timer = C_Container, C_Item, C_Timer
local L = ns.L
local Bags, Keys = ns.Bags, ns.Keys
local module = ns.NewModule("AutoVendor", L.AUTOVENDOR_DESC, {
enabled = false,
sellJunk = true,
repair = true,
guildRepair = false,
pause = "shift",
chat = true,
})
module.title = L.AUTOVENDOR_TITLE
-- Loaded only once you get there: see Packs.lua.
module.loadWhen = "merchant"
module.category = "items"
module.added = "1.12.0"
module.options = {
{ key = "sellJunk", name = L.AUTOVENDOR_SELL_JUNK, description = L.AUTOVENDOR_SELL_JUNK_DESC },
{ key = "repair", name = L.AUTOVENDOR_REPAIR, description = L.AUTOVENDOR_REPAIR_DESC },
{ key = "guildRepair", name = L.AUTOVENDOR_GUILD_REPAIR, description = L.AUTOVENDOR_GUILD_REPAIR_DESC,
requires = "repair" },
Keys.Option("pause", L.AUTOVENDOR_PAUSE, L.AUTOVENDOR_PAUSE_DESC),
ns.ChatOption(L.AUTOVENDOR_CHAT_DESC),
}
local BATCH, PAUSE = 10, 0.25
local atMerchant = false
local selling = false
local sold, earned = 0, 0
local function locked(itemID)
local lock = ns.modules.ItemLock
return lock and lock.enabled and lock.db and lock.db.locked and lock.db.locked[itemID] and true or false
end
local function sellPrice(info)
local price = select(11, C_Item.GetItemInfo(info.itemID))
return ns.IsNumber(price) and price * (info.stackCount or 1) or 0
end
local function junkSlots()
local list = {}
Bags.Each(function(bag, slot, info)
if Bags.IsJunk(bag, slot, info) and not locked(info.itemID) then
list[#list + 1] = { bag = bag, slot = slot, info = info }
end
end)
return list
end
module.junkSlots = junkSlots
local function repair()
if not (CanMerchantRepair and ns.IsTrue(CanMerchantRepair())) then
return
end
local cost, canRepair = GetRepairAllCost()
if not (ns.IsNumber(cost) and cost > 0 and ns.IsTrue(canRepair)) then
return
end
if module.db.guildRepair and IsInGuild() and CanGuildBankRepair and ns.IsTrue(CanGuildBankRepair()) then
local allowance = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney()
if ns.IsNumber(allowance) and (allowance == -1 or allowance >= cost) then
RepairAllItems(true)
module:Print(format(L.AUTOVENDOR_REPAIRED_GUILD, ns.Money(cost)))
return
end
end
if GetMoney() < cost then
module:Print(format(L.AUTOVENDOR_CANT_AFFORD, ns.Money(cost)))
return
end
RepairAllItems()
module:Print(format(L.AUTOVENDOR_REPAIRED, ns.Money(cost)))
end
-- Repair waits for the junk sale: its money arrives a moment after the last item goes.
local repairAfter = false
local function finish()
selling = false
if sold > 0 then
module:Print(format(L.AUTOVENDOR_SOLD, sold, ns.Money(earned)))
end
if repairAfter then
repairAfter = false
C_Timer.After(sold > 0 and PAUSE or 0, function()
if module.enabled and atMerchant then
ns.Call(repair)
end
end)
end
end
local function sellBatch()
if not (module.enabled and atMerchant) then
selling = false
return
end
local list = junkSlots()
if #list == 0 then
finish()
return
end
for i = 1, BATCH do
local entry = list[i]
if not entry then
break
end
sold = sold + 1
earned = earned + sellPrice(entry.info)
C_Container.UseContainerItem(entry.bag, entry.slot)
end
if #list > BATCH then
C_Timer.After(PAUSE, function()
ns.Call(sellBatch)
end)
else
finish()
end
end
local function onShow()
atMerchant = true
if Keys.IsDown(module.db.pause) then
return
end
if module.db.sellJunk and not selling then
selling, sold, earned = true, 0, 0
repairAfter = module.db.repair and true or false
sellBatch()
elseif module.db.repair and not selling then
repair()
end
end
local function onClosed()
atMerchant = false
end
function module:OnEnable()
self:On("MERCHANT_SHOW", onShow)
self:On("MERCHANT_CLOSED", onClosed)
end
function module:OnDisable()
atMerchant, selling, repairAfter = false, false, false
end
