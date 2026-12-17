local _, ns = ...
local _G, ipairs, pairs, type, setmetatable, rawget, pcall = _G, ipairs, pairs, type, setmetatable, rawget, pcall
local hooksecurefunc = hooksecurefunc
local max = math.max
local BagAddons = {}
ns.BagAddons = BagAddons
local function loaded(name)
local C = _G.C_AddOns
return C and C.IsAddOnLoaded and C.IsAddOnLoaded(name) and true or false
end
local function global(name)
return _G[name]
end
local function shown(frame)
return type(frame) == "table" and type(frame.IsShown) == "function" and frame:IsShown() and true or false
end
local function hasTag(details, tag)
local tags = details.tags
if type(tags) == "table" then
for _, t in ipairs(tags) do
if t == tag then
return true
end
end
end
return false
end
local ADAPTERS = {}
ADAPTERS[#ADAPTERS + 1] = {
name = "Baganator",
itemLevels = true,
get = function()
local b = loaded("Baganator") and global("Baganator")
local skins = type(b) == "table" and type(b.API) == "table" and b.API.Skins
if type(skins) == "table" and type(skins.GetAllFrames) == "function" then
return b
end
end,
frames = function(b)
local all = b.API.Skins.GetAllFrames()
return type(all) == "table" and all or {}
end,
each = function(b, visit, self)
for _, details in ipairs(self.frames(b)) do
if type(details) == "table" and details.regionType == "ItemButton"
and not hasTag(details, "containerBag") then
visit(details.region)
end
end
end,
windows = function(b, fn, self)
for _, details in ipairs(self.frames(b)) do
if type(details) == "table" and details.regionType == "ButtonFrame"
and (hasTag(details, "backpack") or hasTag(details, "bank")) then
fn(details.region, hasTag(details, "bank"))
end
end
end,
listen = function(b, notify)
local registry = b.CallbackRegistry
if type(registry) == "table" and type(registry.RegisterCallback) == "function" then
registry:RegisterCallback("ViewComplete", notify, BagAddons)
end
end,
merged = function(_, button)
local details = rawget(button, "BGR")
if type(details) == "table" then
return details.itemID, details.itemCount
end
end,
}
ADAPTERS[#ADAPTERS + 1] = {
name = "GW2_UI",
get = function()
local gw = loaded("GW2_UI") and global("GW2_ADDON")
if type(gw) == "table" and type(gw.ForEachOwnBagItemButton) == "function" then
return gw
end
end,
each = function(gw, visit)
gw.ForEachOwnBagItemButton(visit)
end,
windows = function(_, fn)
fn(global("GwBagFrame"), false)
fn(global("GwBankFrame"), true)
end,
}
local function bagnon(addon)
local function window(b, id)
local frame = b.Frames:Get(id)
if type(frame) == "table" and frame[0] and type(frame.IsCached) == "function" then
return frame
end
end
return {
name = addon,
get = function()
local b = loaded(addon) and global(addon)
if type(b) == "table" and type(b.Frames) == "table" and type(b.Frames.Get) == "function" then
return b
end
end,
buttons = function(b, fn)
for _, id in ipairs({ "inventory", "bank" }) do
local frame = window(b, id)
local group = frame and rawget(frame, "ItemGroup")
local list = type(group) == "table" and rawget(group, "buttons")
if type(list) == "table" then
for _, button in ipairs(list) do
fn(button, frame)
end
end
end
end,
each = function(b, visit, self)
self.buttons(b, function(button, frame)
local bag = type(button) == "table" and button.GetBagID and button:GetBagID()
if type(bag) == "number" and not frame:IsCached(bag) then
visit(button)
end
end)
end,
hookButtons = function(b, hook, self)
self.buttons(b, hook)
end,
windows = function(b, fn)
fn(window(b, "inventory"), false)
fn(window(b, "bank"), true)
end,
bankOpen = function(b)
local bank = window(b, "bank")
return bank and shown(bank) and not bank:IsCached() or false
end,
}
end
ADAPTERS[#ADAPTERS + 1] = bagnon("Bagnon")
ADAPTERS[#ADAPTERS + 1] = bagnon("Bagnonium")
ADAPTERS[#ADAPTERS + 1] = {
name = "BetterBags",
itemLevels = true,
get = function()
local ace = loaded("BetterBags") and _G.LibStub and _G.LibStub("AceAddon-3.0", true)
local bb = ace and ace:GetAddon("BetterBags", true)
local items = bb and type(bb.GetModule) == "function" and bb:GetModule("ItemFrame", true)
if type(items) == "table" and type(items.activeItems) == "table" then
return bb
end
end,
each = function(bb, visit)
for item in pairs(bb:GetModule("ItemFrame").activeItems) do
if type(item) == "table" then
visit(item.button, item._decoration)
end
end
end,
windows = function(bb, fn)
local bags = type(bb.Bags) == "table" and bb.Bags or {}
fn(type(bags.Backpack) == "table" and bags.Backpack.frame, false)
fn(type(bags.Bank) == "table" and bags.Bank.frame, true)
end,
bankOpen = function(bb)
local bank = type(bb.Bags) == "table" and bb.Bags.Bank
return bb.atBank == true and type(bank) == "table" and shown(bank.frame) or false
end,
listen = function(bb, notify)
local events = bb:GetModule("Events", true)
if type(events) == "table" and type(events.RegisterMessage) == "function" then
events:RegisterMessage("bags/Draw/Backpack/Done", notify)
events:RegisterMessage("bags/Draw/Bank/Done", notify)
end
end,
}
ADAPTERS[#ADAPTERS + 1] = {
name = "ArkInventory",
get = function()
local ark = loaded("ArkInventory") and global("ArkInventory")
local api = type(ark) == "table" and ark.API
local const = type(ark) == "table" and type(ark.Const) == "table" and ark.Const.Location
if type(api) == "table" and type(api.ItemFrameLoadedIterate) == "function"
and type(api.LocationIsOffline) == "function" and type(const) == "table"
and type(const.Bag) == "number" and type(const.Bank) == "number" then
return ark
end
end,
each = function(ark, visit)
local api, loc = ark.API, ark.Const.Location
local online = {
[loc.Bag] = api.LocationIsOffline(loc.Bag) == false,
[loc.Bank] = api.LocationIsOffline(loc.Bank) == false,
}
local frames = {}
pcall(function()
for _, frame, window in api.ItemFrameLoadedIterate() do
if online[window] then
frames[#frames + 1] = frame
end
end
end)
for _, frame in ipairs(frames) do
visit(frame)
end
end,
windows = function(ark, fn)
local loc = ark.Const.Location
fn(_G["ARKINV_Frame" .. loc.Bag], false)
fn(_G["ARKINV_Frame" .. loc.Bank], true)
end,
bankOpen = function(ark)
local bank = ark.Const.Location.Bank
return ark.API.LocationIsOffline(bank) == false and shown(_G["ARKINV_Frame" .. bank])
end,
listen = function(ark, notify)
if type(_G.hooksecurefunc) == "function" and type(ark.API.ItemFrameUpdated) == "function" then
_G.hooksecurefunc(ark.API, "ItemFrameUpdated", notify)
end
end,
}
-- Bag addons that build their slots from the game's own bag button template: walk a window's
-- children down to its item buttons. Only bag item buttons answer GetBagID.
local function scan(frame, visit, depth)
if type(frame) ~= "table" or type(frame.GetChildren) ~= "function" then
return
end
for _, child in ipairs({ frame:GetChildren() }) do
if type(child.GetBagID) == "function" and child.IsObjectType and child:IsObjectType("Button") then
visit(child)
elseif depth > 0 then
scan(child, visit, depth - 1)
end
end
end
local SCAN_DEPTH = 7
ADAPTERS[#ADAPTERS + 1] = {
name = "ElvUI",
itemLevels = function()
local E = _G.ElvUI[1]
local bags = type(E.db) == "table" and E.db.bags
return type(bags) == "table" and bags.itemLevel == true
end,
get = function()
local elv = loaded("ElvUI") and global("ElvUI")
local E = type(elv) == "table" and elv[1]
local private = type(E) == "table" and type(E.private) == "table" and E.private.bags
if not (type(private) == "table" and private.enable) or type(E.GetModule) ~= "function" then
return nil
end
local ok, B = pcall(E.GetModule, E, "Bags", true)
if ok and type(B) == "table" and type(B.BagFrames) == "table" then
return B
end
end,
each = function(B, visit)
for _, f in ipairs(B.BagFrames) do
if type(f) == "table" and type(f.Bags) == "table" then
for _, holder in pairs(f.Bags) do
if type(holder) == "table" then
for _, slot in ipairs(holder) do
if type(slot) == "table" and slot.BagID then
visit(slot)
end
end
end
end
end
end
end,
windows = function(B, fn)
fn(B.BagFrame, false)
fn(B.BankFrame, true)
end,
listen = function(B, notify)
if type(B.UpdateAllSlots) == "function" then
hooksecurefunc(B, "UpdateAllSlots", notify)
end
if type(B.Layout) == "function" then
hooksecurefunc(B, "Layout", notify)
end
end,
}
ADAPTERS[#ADAPTERS + 1] = {
name = "EllesmereUIBags",
get = function()
local bags = loaded("EllesmereUIBags") and global("EUI_Bags")
if type(bags) == "table" and type(bags.GetChildren) == "function" then
return bags
end
end,
each = function(bags, visit)
scan(bags, visit, SCAN_DEPTH)
scan(global("EUI_BankFrame"), visit, SCAN_DEPTH)
scan(global("EUI_BagsReagent"), visit, SCAN_DEPTH)
end,
windows = function(bags, fn)
fn(bags, false)
fn(global("EUI_BankFrame"), true)
end,
listen = function(bags, notify)
if type(bags.RefreshInventory) == "function" then
hooksecurefunc(bags, "RefreshInventory", notify)
end
end,
}
ADAPTERS[#ADAPTERS + 1] = {
name = "AdiBags",
itemLevels = function(adi)
local level = adi.GetModule and adi:GetModule("ItemLevel", true)
return type(level) == "table" and level.IsEnabled and level:IsEnabled() and true or false
end,
get = function()
local ace = loaded("AdiBags") and _G.LibStub and _G.LibStub("AceAddon-3.0", true)
local adi = ace and ace:GetAddon("AdiBags", true)
if type(adi) == "table" and type(adi.IterateDefinedBags) == "function" then
return adi
end
end,
each = function(adi, visit, self)
self.windows(adi, function(frame)
scan(frame, visit, SCAN_DEPTH)
end)
end,
windows = function(adi, fn)
for _, bag in adi:IterateDefinedBags() do
if type(bag) == "table" and bag.HasFrame and bag:HasFrame() then
fn(bag:GetFrame(), bag.isBank and true or false)
end
end
end,
listen = function(adi, notify)
if type(adi.SendMessage) == "function" then
hooksecurefunc(adi, "SendMessage", function(_, message)
if message == "AdiBags_BagUpdated" or message == "AdiBags_LayoutChanged"
or message == "AdiBags_BagOpened" or message == "AdiBags_UpdateAllButtons" then
notify()
end
end)
end
end,
}
local function eachAddon(fn)for _, adapter in ipairs(ADAPTERS) do
local h = adapter.get()
if h then
fn(adapter, h)
end
end
end
function BagAddons.Loaded()
for _, adapter in ipairs(ADAPTERS) do
if adapter.get() then
return true
end
end
return false
end
function BagAddons.ShowsItemLevels()
for _, adapter in ipairs(ADAPTERS) do
local h = adapter.itemLevels and adapter.get()
if h and (adapter.itemLevels == true or adapter.itemLevels(h)) then
return true
end
end
return false
end
local function lastBag()
return max(ns.Bags.LAST, ns.Bags.REAGENT)
end
local function live(button)
if type(button) ~= "table" or type(button.GetBagID) ~= "function" or not button:IsVisible()
or button:GetEffectiveAlpha() <= 0 then
return nil
end
local bag, slot = rawget(button, "BagID"), rawget(button, "SlotID")
if type(bag) ~= "number" or type(slot) ~= "number" then
bag, slot = button:GetBagID(), button:GetID()
end
if type(bag) == "number" and type(slot) == "number" and slot > 0 then
return bag, slot
end
return nil
end
local hookAll
function BagAddons.EachButton(fn)
local last = lastBag()
local function visit(button, art)
local bag, slot = live(button)
if bag then
fn(button, bag, slot, not (bag >= 0 and bag <= last), art)
end
end
local any = false
eachAddon(function(adapter, h)
any = true
adapter.each(h, visit, adapter)
end)
if any then
hookAll()
end
end
function BagAddons.MergedCount(button, bag, slot, itemID)
if itemID == nil or type(button) ~= "table" then
return nil
end
local onBag, onSlot = live(button)
if onBag ~= bag or onSlot ~= slot then
return nil
end
for _, adapter in ipairs(ADAPTERS) do
if adapter.merged then
local h = adapter.get()
if h then
local id, count = adapter.merged(h, button)
if id == itemID and type(count) == "number" and count > 1 then
return count
end
end
end
end
return nil
end
function BagAddons.EachWindow(fn)
eachAddon(function(adapter, h)
if adapter.windows then
adapter.windows(h, fn, adapter)
end
end)
end
function BagAddons.BankShown()
local open = false
eachAddon(function(adapter, h)
if adapter.bankOpen then
open = open or adapter.bankOpen(h, adapter) and true or false
elseif adapter.windows then
adapter.windows(h, function(frame, bank)
if bank and shown(frame) then
open = true
end
end, adapter)
end
end)
return open
end
local listeners = {}
local function notify()
for fn, module in pairs(listeners) do
if module.enabled then
ns.Call(fn)
end
end
end
local hooked = setmetatable({}, { __mode = "k" })
local listening = {}
local function hookShown(frame)
if type(frame) == "table" and frame.HookScript and not hooked[frame] then
hooked[frame] = true
frame:HookScript("OnShow", notify)
frame:HookScript("OnHide", notify)
end
end
function hookAll()
eachAddon(function(adapter, h)
if adapter.windows then
adapter.windows(h, hookShown, adapter)
end
if adapter.hookButtons then
adapter.hookButtons(h, hookShown, adapter)
end
if adapter.listen and not listening[adapter] then
listening[adapter] = true
adapter.listen(h, notify, adapter)
end
end)
end
local onBags = setmetatable({}, { __mode = "k" })
function BagAddons.Watch(module, fn)
if not BagAddons.Loaded() then
return
end
listeners[fn] = module
hookAll()
local handler = onBags[fn]
if not handler then
handler = function()
hookAll()
fn()
end
onBags[fn] = handler
end
module:On("BAG_UPDATE_DELAYED", handler)
module:On("PLAYER_ENTERING_WORLD", handler)
end
