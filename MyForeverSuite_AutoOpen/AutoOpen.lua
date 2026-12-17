local _, ns = ...
local format, pairs, ipairs, type, concat = string.format, pairs, ipairs, type, table.concat
local C_Container = C_Container
local InCombatLockdown, UnitIsDeadOrGhost, GetNumLootItems = InCombatLockdown, UnitIsDeadOrGhost, GetNumLootItems
local UnitClass = UnitClass
local L = ns.L
local NEXT = 0.5
local RETRY = 1
local SETTLE = 0.5
local module = ns.NewModule("AutoOpen", L.AUTOOPEN_DESC, {
enabled = false,
freeSlots = 4,
special = false,
pickLocks = false,
chat = true,
})
module.title = L.AUTOOPEN_TITLE
module.category = "automation"
module.quickToggle = "loot"
module.added = "1.5.0"
local PICK_LOCK = ns.Data.Spell("PICK_LOCK")
local function rogue()
local _, class = UnitClass("player")
return class == "ROGUE"
end
module.options = {
{
key = "freeSlots", name = L.AUTOOPEN_FREE_SLOTS, description = L.AUTOOPEN_FREE_SLOTS_DESC,
min = 1, max = 10, step = 1, format = "%d",
},
{ key = "special", name = L.AUTOOPEN_SPECIAL, description = L.AUTOOPEN_SPECIAL_DESC },
{
key = "pickLocks", name = L.AUTOOPEN_PICK_LOCKS, description = L.AUTOOPEN_PICK_LOCKS_DESC,
shown = rogue, added = "1.9.0",
},
ns.ChatOption(L.AUTOOPEN_CHAT_DESC),
}
do
local notice = ns.Gamepad.LimitedNotice()
notice.shown = function()
return ns.Gamepad.On() and module.db.pickLocks and rogue()
end
module.notice = notice
end
local KEPT = ns.GameData.New("autoOpenKept", ns.Data.autoOpenKept,
{ kind = "item", label = "Auto Open's containers to leave" })
local WINDOWS = { "LootFrame", "MerchantFrame", "MailFrame", "BankFrame", "TradeFrame", "AuctionHouseFrame",
"AuctionFrame", "GossipFrame", "QuestFrame", "ClassTrainerFrame", "GuildBankFrame" }
local function windowOpen()
for _, name in ipairs(WINDOWS) do
local frame = _G[name]
if frame and frame.IsShown and frame:IsShown() then
return true
end
end
local loot = GetNumLootItems and GetNumLootItems()
return ns.IsNumber(loot) and loot > 0
end
local casting = ns.Units.PlayerCasting
local freeSlots = ns.Bags.FreeSlots
local function safe()
if InCombatLockdown() or (UnitIsDeadOrGhost and ns.IsTrueOrSecret(UnitIsDeadOrGhost("player"))) then
return false
end
if windowOpen() or casting() then
return false
end
if (IsStealthed and ns.IsTrueOrSecret(IsStealthed())) or (GetCursorInfo and GetCursorInfo() ~= nil) then
return false
end
return freeSlots() >= module.db.freeSlots
end
local function locked(bag, slot)
local data = C_TooltipInfo and C_TooltipInfo.GetBagItem and C_TooltipInfo.GetBagItem(bag, slot)
local lines = data and ns.IsReadable(data) and data.lines
if type(lines) ~= "table" then
return true
end
local word = _G.LOCKED
for i = 2, #lines do
local text = lines[i].leftText
if word and ns.IsText(text) and text == word then
return true
end
end
return false
end
local tried = {}
local function slotKey(bag, slot)
return bag * 100 + slot
end
local function nextContainer()
return ns.Bags.Each(function(bag, slot, info)
local key = slotKey(bag, slot)
if not info then
tried[key] = nil
elseif ns.IsTrue(info.hasLoot) and not info.isLocked and type(info.itemID) == "number" then
local mark = info.itemID .. ":" .. (info.stackCount or 1)
if tried[key] ~= mark and (module.db.special or not KEPT:Get(info.itemID))
and not locked(bag, slot) then
return bag, slot, info.hyperlink, mark
end
end
end)
end
local opened, order = {}, {}
local timer = ns.Frames.Timer(module)
local function report()
if #order == 0 then
return
end
local parts = {}
for i, link in ipairs(order) do
local count = opened[link]
parts[i] = count > 1 and format(L.AUTOOPEN_COUNT, link, count) or link
opened[link] = nil
order[i] = nil
end
module:Print(format(L.AUTOOPEN_OPENED, concat(parts, ", ")))
end
local function step()
local bag, slot, link, mark = nextContainer()
if not bag then
report()
return
end
if not safe() then
timer:Start(RETRY, step)
return
end
tried[slotKey(bag, slot)] = mark
C_Container.UseContainerItem(bag, slot)
if ns.IsText(link, true) then
if not opened[link] then
order[#order + 1] = link
end
opened[link] = (opened[link] or 0) + 1
end
timer:Start(NEXT, step)
end
local look = ns.Frames.Coalesce(step, SETTLE, module)
local function lockbox(itemID, bag, slot)
local info = C_Container.GetContainerItemInfo(bag, slot)
return info and ns.IsTrue(info.hasLoot) and locked(bag, slot)
end
local function pick(overlay, _, bag, slot)
overlay:SetAttribute("type2", "spell")
overlay:SetAttribute("spell", PICK_LOCK)
overlay:SetAttribute("target-bag", bag)
overlay:SetAttribute("target-slot", slot)
return true
end
local overlays = ns.BagClicks.New(module, lockbox, pick, function()
return module.db.pickLocks and rogue() and ns.BagClicks.IsAvailable()
end)
local function onCast(_, _, _, spellID)
if ns.IsNumber(spellID) and spellID == PICK_LOCK then
look()
overlays:Refresh()
end
end
function module:OnEnable()
self:On("BAG_UPDATE_DELAYED", look)
self:On("PLAYER_REGEN_ENABLED", look)
if rogue() then
self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onCast)
overlays:Enable()
end
look()
end
function module:OnDisable()
overlays:Disable()
for key in pairs(tried) do
tried[key] = nil
end
for link in pairs(opened) do
opened[link] = nil
end
for i in ipairs(order) do
order[i] = nil
end
end
function module:OnOptionChanged()
if self.enabled then
look()
overlays:Refresh()
end
end
