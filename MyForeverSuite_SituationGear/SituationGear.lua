local _, ns = ...
local _G, pairs, ipairs, type, tonumber, select, sort, format, max = _G, pairs, ipairs, type, tonumber, select,
table.sort, string.format, math.max
local GetTime, IsMounted, CursorHasItem, GetCursorInfo = GetTime, IsMounted, CursorHasItem, GetCursorInfo
local IsInventoryItemLocked, C_Item = IsInventoryItemLocked, C_Item
local L = ns.L
-- Situation Gear: puts on the gear a situation calls for and your own back afterwards. The Argent
-- Dawn Commission where undead kills give Argent Dawn reputation; gathering gear when you point at
-- a node or corpse your professions can gather; fishing gear while a fishing pole is in your hands.
-- Only items already bound to you, only when they beat what you wear, never in combat, and never a
-- slot Mount Gear is using.
local module = ns.NewModule("SituationGear", L.SITUATIONGEAR_DESC, {
enabled = false,
argent = true,
gather = true,
skinning = true,
fishing = true,
linger = 20,
chat = false,
worn = {},
})
module.perCharacter = { worn = true }
module.title = L.SITUATIONGEAR_TITLE
module.category = "automation"
module.added = "1.12.0"
module.options = {
{ key = "argent", name = L.SITUATIONGEAR_ARGENT, description = L.SITUATIONGEAR_ARGENT_DESC,
section = L.SITUATIONGEAR_SECTION_ARGENT },
{ key = "gather", name = L.SITUATIONGEAR_GATHER, description = L.SITUATIONGEAR_GATHER_DESC,
section = L.SITUATIONGEAR_SECTION_PROFESSIONS },
{ key = "skinning", name = L.SITUATIONGEAR_SKINNING, description = L.SITUATIONGEAR_SKINNING_DESC,
section = L.SITUATIONGEAR_SECTION_PROFESSIONS },
{ key = "fishing", name = L.SITUATIONGEAR_FISHING, description = L.SITUATIONGEAR_FISHING_DESC,
section = L.SITUATIONGEAR_SECTION_PROFESSIONS },
{ key = "linger", name = L.SITUATIONGEAR_LINGER, description = L.SITUATIONGEAR_LINGER_DESC, min = 5, max = 120,
step = 5, format = L.SITUATIONGEAR_SECONDS, section = L.SITUATIONGEAR_SECTION_PROFESSIONS },
ns.ChatOption(L.SITUATIONGEAR_CHAT_DESC),
}
module.internal = {}
local internal = module.internal
local Professions, Equipment = ns.Professions, ns.Equipment
local HERB, MINE, SKIN, FISH = Professions.HERBALISM, Professions.MINING, Professions.SKINNING, Professions.FISHING
local ENGLISH = { [HERB] = "Herbalism", [MINE] = "Mining", [SKIN] = "Skinning", [FISH] = "Fishing" }
local TRINKET1, TRINKET2, MAIN_HAND = 13, 14, 16
local LAST_ARMOR = 15
local itemKey = Equipment.ItemKey
function module:IsAvailable()
return IsMounted and C_Item and C_Item.GetItemInfoInstant and _G.C_TooltipInfo and true or false
end

-- Argent Dawn: the Commission (item 12846) earns reputation from undead in the Plaguelands,
-- Scholomance and Stratholme.
local COMMISSION = 12846
local ARGENT_DAWN = 529
-- Where undead kills still give reputation (WoW Forever): normal undead in the Plaguelands until
-- Friendly is full, Scholomance and Stratholme trash until Honored is full. Above that the
-- Commission's Scourgestones aren't worth a trinket slot.
local HONORED, REVERED = 6, 7
local AD_INSTANCES = { [289] = true, [329] = true }
local AD_MAPS = { [1422] = true, [1423] = true }
local AD_NAMES = { ["Western Plaguelands"] = "world", ["Eastern Plaguelands"] = "world", ["Scholomance"] = "dungeon",
["Stratholme"] = "dungeon" }
function internal.InArgentZone()
local instanceID = select(8, _G.GetInstanceInfo())
if AD_INSTANCES[instanceID] then
return "dungeon"
end
local map = _G.C_Map and _G.C_Map.GetBestMapForUnit and _G.C_Map.GetBestMapForUnit("player")
if map and AD_MAPS[map] then
return "world"
end
local zone = _G.GetRealZoneText and _G.GetRealZoneText()
return ns.IsText(zone) and AD_NAMES[zone] or false
end
local function argentStanding()
local rep = _G.C_Reputation
if rep and rep.GetFactionDataByID then
local data = rep.GetFactionDataByID(ARGENT_DAWN)
if data and ns.IsNumber(data.reaction) then
return data.reaction
end
end
if _G.GetFactionInfoByID then
local standing = select(3, _G.GetFactionInfoByID(ARGENT_DAWN))
if ns.IsNumber(standing) then
return standing
end
end
end
function internal.ArgentWanted()
local db = module.db
local where = db.argent and internal.InArgentZone()
if not where then
return false
end
return (argentStanding() or 0) < (where == "dungeon" and REVERED or HONORED)
end

-- How much an item raises a profession, from its tooltip ("+5 Herbalism", "Increased Fishing +25",
-- "Mining +2" from an enchant). 0 when it doesn't; nil while the tooltip isn't known yet.
local bonusCache = {}
local REQUIRES = (type(_G.ITEM_REQ_SKILL) == "string" and _G.ITEM_REQ_SKILL:match("^(.-)%%")) or "Requires"
local function names(line)
local out = { ENGLISH[line] }
local here = Professions.LineName(line)
if ns.IsText(here, true) and here ~= ENGLISH[line] then
out[#out + 1] = here
end
return out
end
function internal.Bonus(link, line)
local key = link .. "#" .. line
local known = bonusCache[key]
if known ~= nil then
return known
end
local lines = ns.ItemButtons.TooltipLines(link)
if not lines then
return nil
end
local best = 0
local words = names(line)
for i = 2, #lines do
local text = ns.IsReadable(lines[i]) and lines[i].leftText
if ns.IsText(text) and text:sub(1, #REQUIRES) ~= REQUIRES then
for _, word in ipairs(words) do
if text:find(word, 1, true) then
local n = tonumber(text:match("%+%s*(%d+)") or text:match("(%d+)"))
if n then
best = max(best, n)
end
end
end
end
end
bonusCache[key] = best
return best
end

-- What you'd wear in a slot without this module: the item it took off, if it put something on.
local function own(slot)
local record = module.db.worn[slot]
if type(record) == "table" then
return record.back ~= false and record.link or nil
end
return Equipment.Worn(slot)
end
-- A slot Mount Gear is using is left to it.
local function blocked(slot)
local mount = ns.modules.MountGear
return mount and mount.enabled and mount.db and type(mount.db.worn) == "table" and mount.db.worn[slot] ~= nil
end
internal.Blocked = blocked

-- The gear for a profession: { [slot] = { key, link, why } }, the best items first, each in the slot
-- where it gains the most over your own item. Items in the bags that aren't bound to you yet are left
-- alone (putting them on would bind them).
function internal.Plan(line, out, taken)
local items = {}
local function consider(link)
local _, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
local slots = Equipment.Slots(equipLoc)
if not (slots and slots[1] <= LAST_ARMOR) then
return
end
local bonus = internal.Bonus(link, line)
if bonus and bonus > 0 then
local need = select(5, C_Item.GetItemInfo(link))
if Equipment.CanUse(link, need) then
items[#items + 1] = { link = link, bonus = bonus, slots = slots }
end
end
end
ns.Bags.Each(function(_, _, info)
local link = info and info.hyperlink
if ns.IsText(link, true) and info.isBound ~= false then
consider(link)
end
end)
-- Gear this module already put on counts too, or it would be taken off again.
for slot, record in pairs(module.db.worn) do
local worn = type(record) == "table" and Equipment.Worn(tonumber(slot) or 0)
if worn and itemKey(worn) == record.put then
consider(worn)
end
end
sort(items, function(a, b)
return a.bonus > b.bonus
end)
local used = {}
for _, item in ipairs(items) do
local key = itemKey(item.link)
if not used[key] then
local pick, pickGain
for _, slot in ipairs(item.slots) do
if not taken[slot] and not blocked(slot) then
local mine = own(slot)
local gain = item.bonus - (mine and internal.Bonus(mine, line) or 0)
if gain > 0 and (not pickGain or gain > pickGain) then
pick, pickGain = slot, gain
end
end
end
if pick then
out[pick] = { key = key, link = item.link, why = Professions.LineName(line) or ENGLISH[line] }
taken[pick] = true
used[key] = true
end
end
end
return out
end
-- The Commission in the trinket slot whose own trinket has no use (or the lower one).
function internal.PlanArgent(out, taken)
local link
for slot = TRINKET1, TRINKET2 do
local worn = Equipment.Worn(slot)
if worn and C_Item.GetItemInfoInstant(worn) == COMMISSION then
if not out[slot] then
out[slot] = { key = itemKey(worn), link = worn, why = L.SITUATIONGEAR_WHY_ARGENT }
taken[slot] = true
end
return out
end
end
ns.Bags.Each(function(_, _, info)
if not link and info and info.itemID == COMMISSION and ns.IsText(info.hyperlink, true) then
link = info.hyperlink
end
end)
if not link then
return out
end
-- The lower trinket slot, unless the upper one holds a trinket without a use (or nothing).
local pick, pickSpare
for _, slot in ipairs({ TRINKET2, TRINKET1 }) do
if not taken[slot] and not blocked(slot) then
local mine = own(slot)
local spare = mine == nil or Equipment.HasUse(mine) == false
if not pick or spare and not pickSpare then
pick, pickSpare = slot, spare
end
end
end
if pick then
out[pick] = { key = itemKey(link), link = link, why = L.SITUATIONGEAR_WHY_ARGENT }
taken[pick] = true
end
return out
end

-- Gathering: the profession you're about to use, until a while after you last used it.
local gatherLine, gatherUntil = nil, 0
function internal.Gathering()
if gatherLine and GetTime() < gatherUntil then
return gatherLine
end
gatherLine = nil
end
local function fishing()
return module.db.fishing and Equipment.WeaponSubclass(MAIN_HAND) == Equipment.FISHING_POLE
end
function internal.Wanted()
local out, taken = {}, {}
local line = internal.Gathering()
if line then
internal.Plan(line, out, taken)
end
if fishing() then
internal.Plan(FISH, out, taken)
end
if internal.ArgentWanted() then
internal.PlanArgent(out, taken)
end
return out
end

-- Putting on and taking off.
local function findInBags(key)
return ns.Bags.Each(function(bag, slot, info)
local link = info and info.hyperlink
if ns.IsText(link, true) and itemKey(link) == key then
return bag, slot, link, ns.IsTrueOrSecret(info.isLocked)
end
end)
end
local function putOn(slot, want)
local worn = Equipment.Worn(slot)
if worn and itemKey(worn) == want.key then
return false
end
local bag, bagSlot, link, locked = findInBags(want.key)
if not bag then
return false
elseif locked or ns.IsTrueOrSecret(IsInventoryItemLocked(slot)) then
return true
end
if not Equipment.Swap(bag, bagSlot, slot) then
return false
end
local record = module.db.worn[slot]
if type(record) == "table" then
record.put = want.key
else
module.db.worn[slot] = { put = want.key, back = worn and itemKey(worn) or false, link = worn }
end
module:Print(format(L.SITUATIONGEAR_PUT_ON, link, want.why))
return false
end
local function takeOff(slot)
local db = module.db
local record = db.worn[slot]
if type(record) ~= "table" then
db.worn[slot] = nil
return false
end
local worn = Equipment.Worn(slot)
if not worn or itemKey(worn) ~= record.put then
-- Mount Gear swapped it while mounted: it puts ours back on when you get off, then this goes on.
local mount = ns.modules.MountGear
local theirs = mount and mount.enabled and mount.db and type(mount.db.worn) == "table" and mount.db.worn[slot]
if type(theirs) == "table" and theirs.back == record.put then
return false
end
db.worn[slot] = nil
return false
end
if ns.IsTrueOrSecret(IsInventoryItemLocked(slot)) then
return true
end
if record.back == false then
local done = Equipment.Unequip(slot)
if done == "full" then
db.worn[slot] = nil
module:Print(format(L.SITUATIONGEAR_BAGS_FULL, worn))
elseif done then
db.worn[slot] = nil
end
return false
end
local bag, bagSlot, _, locked = findInBags(record.back)
if not bag then
db.worn[slot] = nil
module:Print(format(L.SITUATIONGEAR_MISSING, ns.IsText(record.link, true) and record.link or record.back))
return false
elseif locked then
return true
end
if Equipment.Swap(bag, bagSlot, slot) then
db.worn[slot] = nil
end
return false
end

local retry = ns.Frames.Timer(module)
local RETRY, MAX_TRIES = 0.5, 10
local tries = 0
local afterCombat = false
local update
update = function()
local busy = ns.Units.PlayerBusy()
if busy == "combat" then
if not afterCombat then
afterCombat = true
ns.AfterCombat(function()
afterCombat = false
if module.enabled then
tries = 0
update()
end
end)
end
return
elseif busy == "casting" or CursorHasItem() or GetCursorInfo() or (_G.LootFrame and _G.LootFrame:IsShown()) then
retry:Start(RETRY, update)
return
elseif busy then
return
end
-- While Mount Gear has you in riding gear, leave everything as it is until you get off.
local mount = ns.modules.MountGear
if mount and mount.enabled and ns.IsTrue(IsMounted()) then
return
end
local db = module.db
local wanted = internal.Wanted()
local again, had = false, next(db.worn) ~= nil
for slot, record in pairs(db.worn) do
local number = tonumber(slot)
if not number then
db.worn[slot] = nil
elseif not wanted[number] then
again = takeOff(number) or again
end
end
for slot, want in pairs(wanted) do
again = putOn(slot, want) or again
end
if had and next(db.worn) == nil then
module:Print(L.SITUATIONGEAR_BACK)
end
if again and tries < MAX_TRIES then
tries = tries + 1
retry:Start(RETRY, update)
end
end
internal.Update = function()
update()
end
local queue = ns.Frames.Coalesce(function()
tries = 0
update()
end, 0.2, module)

-- Gathering triggers: pointing at a node or a skinnable corpse, gathering, looting.
local expiry = ns.Frames.Timer(module)
local function checkExpiry()
if internal.Gathering() then
expiry:Start(gatherUntil - GetTime() + 0.2, checkExpiry)
else
queue()
end
end
function internal.StartGathering(line)
local learned = Professions.Rank(line)
if not (ns.IsNumber(learned) and learned > 0) then
return false
end
local changed = gatherLine ~= line
gatherLine, gatherUntil = line, GetTime() + (module.db.linger or 20)
expiry:Start(module.db.linger or 20, checkExpiry)
if changed then
queue()
end
return true
end
local function extend()
if gatherLine then
gatherUntil = GetTime() + (module.db.linger or 20)
end
end
local function free()
return not (ns.IsTrue(IsMounted()) or _G.InCombatLockdown())
end
local function onObject(tooltip, data)
if not (module.db.gather and tooltip == _G.GameTooltip and free()) then
return
end
local lines = data and ns.IsReadable(data) and data.lines
local name = type(lines) == "table" and lines[1] and ns.IsReadable(lines[1]) and lines[1].leftText
local node = ns.IsText(name, true) and Professions.Node(name)
local line = node and node[1]
if line == HERB or line == MINE then
internal.StartGathering(line)
end
end
local function saysSkinnable(data)
local lines = data and ns.IsReadable(data) and data.lines
if type(lines) ~= "table" then
return false
end
local skinnable = _G.UNIT_SKINNABLE_LEATHER
for i = 2, #lines do
local text = ns.IsReadable(lines[i]) and lines[i].leftText
if ns.IsText(text) and (skinnable and text:find(skinnable, 1, true) or text:find(ENGLISH[SKIN], 1, true)) then
return true
end
end
return false
end
local function onUnit(tooltip, data)
if not (module.db.skinning and tooltip == _G.GameTooltip and free()) then
return
end
if ns.IsTrue(_G.UnitIsDead("mouseover")) and saysSkinnable(data) then
internal.StartGathering(SKIN)
end
end
internal.OnObject, internal.OnUnit = onObject, onUnit

function module:OnEnable()
local types = _G.Enum and _G.Enum.TooltipDataType
if types then
self:TooltipPostCall(types.Object, onObject)
self:TooltipPostCall(types.Unit, onUnit)
end
self:On("PLAYER_EQUIPMENT_CHANGED", queue)
self:On("PLAYER_ENTERING_WORLD", queue)
self:On("ZONE_CHANGED_NEW_AREA", queue)
self:On("UPDATE_FACTION", queue)
self:On("PLAYER_MOUNT_DISPLAY_CHANGED", queue)
self:On("PLAYER_ALIVE", queue)
self:On("PLAYER_UNGHOST", queue)
self:On("LOOT_OPENED", extend)
self:On("LOOT_CLOSED", function()
extend()
queue()
end)
self:OnUnit("UNIT_SPELLCAST_START", { "player" }, extend)
self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, extend)
queue()
end
function module:OnDisable()
retry:Cancel()
expiry:Cancel()
gatherLine = nil
if ns.Units.PlayerBusy() or CursorHasItem() then
return
end
for slot in pairs(self.db.worn) do
local number = tonumber(slot)
if number then
takeOff(number)
end
end
end
function module:OnOptionChanged()
queue()
end
