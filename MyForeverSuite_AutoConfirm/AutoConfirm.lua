local _, ns = ...
local C_Item, pcall = C_Item, pcall
local EquipPendingItem = EquipPendingItem
local L = ns.L
local module = ns.NewModule("AutoConfirm", L.AUTOCONFIRM_DESC, {
enabled = false,
replace = true,
bind = false,
tradeBind = false,
equipBind = false,
})
module.title = L.AUTOCONFIRM_TITLE
module.category = "automation"
module.notice = ns.Gamepad.LimitedNotice()
module.added = "1.7.0"
module.options = {
{ key = "replace", name = L.AUTOCONFIRM_REPLACE, description = L.AUTOCONFIRM_REPLACE_DESC },
{ key = "bind", name = L.AUTOCONFIRM_BIND, description = L.AUTOCONFIRM_BIND_DESC },
{ key = "tradeBind", name = L.AUTOCONFIRM_TRADEBIND, description = L.AUTOCONFIRM_TRADEBIND_DESC,
added = "1.9.0" },
{ key = "equipBind", name = L.AUTOCONFIRM_EQUIPBIND, description = L.AUTOCONFIRM_EQUIPBIND_DESC,
added = "1.10.0", available = function()
return EquipPendingItem ~= nil and ns.HasEvent("EQUIP_BIND_CONFIRM")
end, needs = L.SETTINGS_NEEDS_CLIENT },
}
local function accept(call, popup)
local fn = C_Item and C_Item[call]
if fn and not ns.Gamepad.On() and pcall(fn) then
ns.ClosePopup(popup)
end
end
local function onReplace()
if module.db.replace then
accept("ReplaceEnchant", "REPLACE_ENCHANT")
end
end
local function onReplaceCrafted()
if module.db.replace then
accept("ReplaceTradeskillEnchant", "REPLACE_TRADESKILL_ENCHANT")
end
end
local function onReplaceTraded()
if module.db.replace then
accept("ReplaceTradeEnchant", "TRADE_REPLACE_ENCHANT")
end
end
local function onTradeBind(_, canBind)
if module.db.tradeBind and ns.IsTrue(canBind) then
ns.ClosePopup("TRADE_POTENTIAL_BIND_ENCHANT")
end
end
local function onBind()
if module.db.bind then
accept("BindEnchant", "BIND_ENCHANT")
end
end
local function onEquipBind(_, slot)
if module.db.equipBind and ns.IsNumber(slot) and not ns.Gamepad.On()
and pcall(EquipPendingItem, slot) then
ns.ClosePopup("EQUIP_BIND")
end
end
function module:IsAvailable()
return C_Item ~= nil and C_Item.ReplaceEnchant ~= nil
end
function module:OnEnable()
self:On("REPLACE_ENCHANT", onReplace)
if ns.HasEvent("REPLACE_TRADESKILL_ENCHANT") then
self:On("REPLACE_TRADESKILL_ENCHANT", onReplaceCrafted)
end
if ns.HasEvent("TRADE_REPLACE_ENCHANT") then
self:On("TRADE_REPLACE_ENCHANT", onReplaceTraded)
end
if ns.HasEvent("TRADE_POTENTIAL_BIND_ENCHANT") then
self:On("TRADE_POTENTIAL_BIND_ENCHANT", onTradeBind)
end
self:On("BIND_ENCHANT", onBind)
if EquipPendingItem and ns.HasEvent("EQUIP_BIND_CONFIRM") then
self:On("EQUIP_BIND_CONFIRM", onEquipBind)
end
end
