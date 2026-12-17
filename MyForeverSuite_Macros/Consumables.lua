local _, ns = ...
local ipairs, type, select, sort = ipairs, type, select, table.sort
local C_Item = C_Item
local Consumables = {}
ns.Consumables = Consumables
local RESTORES = ns.GameData.New("restores", ns.TableData and ns.TableData.restores or {},
{ kind = "item", label = "Health and mana items" })
function Consumables.Info(itemID)
local entry = itemID and RESTORES:Get(itemID)
if type(entry) ~= "table" then
return nil, 0, 0, 0
end
return entry[1], entry[2] or 0, entry[3] or 0, entry[4] or 0
end
local function levelOf(itemID, fallback)
if C_Item and C_Item.GetItemInfo then
local level = select(5, C_Item.GetItemInfo(itemID))
if ns.IsNumber(level) then
return level
end
end
return fallback
end
function Consumables.InBags()
local byID, list = {}, {}
ns.Bags.Each(function(_, _, info)
local id = info and info.itemID
if ns.IsNumber(id) then
local entry = byID[id]
if entry == nil then
local kind, health, mana, level = Consumables.Info(id)
entry = kind and { id = id, kind = kind, health = health, mana = mana,
level = levelOf(id, level), count = 0 } or false
byID[id] = entry
if entry then
list[#list + 1] = entry
end
end
if entry then
local count = info.stackCount
entry.count = entry.count + (ns.IsNumber(count) and count or 1)
end
end
end)
sort(list, function(a, b) return a.id < b.id end)
return list
end
function Consumables.Best(items, stat, kinds, level)
local best
for _, item in ipairs(items) do
local amount = item[stat] or 0
if kinds[item.kind] and amount > 0 and (item.level or 0) <= level and (item.count or 1) > 0 then
local bestAmount = best and best[stat]
if not best or amount > bestAmount
or amount == bestAmount and ((item.count or 1) < (best.count or 1)
or (item.count or 1) == (best.count or 1) and item.id < best.id) then
best = item
end
end
end
return best
end
local STONES, POTIONS = { stone = true }, { potion = true }
local CONJURED, FOOD, ANY_FOOD = { conjured = true }, { food = true }, { food = true, conjured = true }
function Consumables.Plan(items, stat, level, options)
local stone = options.stones and Consumables.Best(items, stat, STONES, level) or nil
local potion = Consumables.Best(items, stat, POTIONS, level)
local rest
if options.conjured then
rest = Consumables.Best(items, stat, CONJURED, level) or Consumables.Best(items, stat, FOOD, level)
else
rest = Consumables.Best(items, stat, ANY_FOOD, level)
end
if stone then
return stone, potion, rest
end
return potion, nil, rest
end
