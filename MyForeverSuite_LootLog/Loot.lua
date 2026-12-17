local _, ns = ...
local _G, ipairs, tonumber, type = _G, ipairs, tonumber, type
local find, gmatch, gsub, match, sub = string.find, string.gmatch, string.gsub, string.match, string.sub
local Loot = {}
ns.Loot = Loot
local SELF_ITEMS = {
{ "LOOT_ITEM_SELF_MULTIPLE", { "link", "count" } },
{ "LOOT_ITEM_SELF", { "link" } },
{ "LOOT_ITEM_PUSHED_SELF_MULTIPLE", { "link", "count" } },
{ "LOOT_ITEM_PUSHED_SELF", { "link" } },
{ "LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE", { "link", "count" } },
{ "LOOT_ITEM_BONUS_ROLL_SELF", { "link" } },
{ "LOOT_ITEM_CREATED_SELF_MULTIPLE", { "link", "count" } },
{ "LOOT_ITEM_CREATED_SELF", { "link" } },
}
local GROUP_ITEMS = {
{ "LOOT_ITEM_MULTIPLE", { "who", "link", "count" } },
{ "LOOT_ITEM", { "who", "link" } },
{ "LOOT_ITEM_PUSHED_MULTIPLE", { "who", "link", "count" } },
{ "LOOT_ITEM_PUSHED", { "who", "link" } },
{ "LOOT_ITEM_BONUS_ROLL_MULTIPLE", { "who", "link", "count" } },
{ "LOOT_ITEM_BONUS_ROLL", { "who", "link" } },
}
local CURRENCY = {
{ "CURRENCY_GAINED_MULTIPLE_OVERFLOW", { "link", "count", "name" } },
{ "CURRENCY_GAINED_MULTIPLE_BONUS", { "link", "count" } },
{ "CURRENCY_GAINED_MULTIPLE", { "link", "count" } },
{ "CURRENCY_GAINED", { "link" } },
{ "ACCOUNT_CURRENCY_GAINED_MULTIPLE_OVERFLOW", { "link", "count", "name" } },
{ "ACCOUNT_CURRENCY_GAINED_MULTIPLE_BONUS", { "link", "count" } },
{ "ACCOUNT_CURRENCY_GAINED_MULTIPLE", { "link", "count" } },
}
local MONEY = {
{ "YOU_LOOT_MONEY_GUILD", { "money", "guild" } },
{ "YOU_LOOT_MONEY_MOD", { "money", "bonus" } },
{ "YOU_LOOT_MONEY", { "money" } },
{ "LOOT_MONEY_SPLIT_GUILD", { "money", "guild" } },
{ "LOOT_MONEY_SPLIT_MOD", { "money", "bonus" } },
{ "LOOT_MONEY_SPLIT", { "money" } },
}
local COINS = { { "GOLD_AMOUNT", 10000 }, { "SILVER_AMOUNT", 100 }, { "COPPER_AMOUNT", 1 } }
local COIN_ICONS = { { "UI%-GoldIcon", 10000 }, { "UI%-SilverIcon", 100 }, { "UI%-CopperIcon", 1 } }
local function firstEscape(text)
local s, e, words = find(text, "|4([^;]*);")
local s1, e1, a, b = find(text, "|1([^;]*);([^;]*);")
if s1 and (not s or s1 < s) then
return s1, e1, { a, b }
end
if not s then
return nil
end
local list = {}
for word in gmatch(words, "[^:]+") do
list[#list + 1] = word
end
return s, e, list
end
local function variants(text)
local list, todo = { text }, { text }
while #todo > 0 do
local nextTodo = {}
for _, item in ipairs(todo) do
local s, e, words = firstEscape(item)
if s then
for _, word in ipairs(words) do
local made = sub(item, 1, s - 1) .. word .. sub(item, e + 1)
nextTodo[#nextTodo + 1] = made
if not firstEscape(made) then
list[#list + 1] = made
end
end
end
end
todo = nextTodo
end
return list
end
local function argumentOrder(formatString)
local order, count = {}, 0
for position in gmatch(formatString, "%%(%d*)%$?[sd]") do
count = count + 1
order[#order + 1] = tonumber(position) or count
end
return order
end
local compiled = {}
local function compile(formatString)
local entry = compiled[formatString]
if not entry then
local patterns = {}
for _, text in ipairs(variants(formatString)) do
patterns[#patterns + 1] = "^" .. ns.Text.FormatPattern(text, true) .. "$"
end
entry = { patterns, argumentOrder(formatString) }
compiled[formatString] = entry
end
return entry
end
local function read(list, text)
for _, item in ipairs(list) do
local formatString = _G[item[1]]
if type(formatString) == "string" then
local entry = compile(formatString)
for _, pattern in ipairs(entry[1]) do
local found = { match(text, pattern) }
if found[1] then
local result, names = {}, item[2]
for i, argument in ipairs(entry[2]) do
local name = names[argument]
if name then
result[name] = found[i]
end
end
return result
end
end
end
end
end
function Loot.Copper(text)
if not ns.IsText(text, true) then
return nil
end
local copper, found = 0, false
for _, coin in ipairs(COINS) do
local formatString = _G[coin[1]]
if type(formatString) == "string" then
for _, variant in ipairs(variants(formatString)) do
local amount = match(text, ns.Text.FormatPattern(variant, true))
if amount then
copper, found = copper + tonumber(amount) * coin[2], true
break
end
end
end
end
if not found then
for _, coin in ipairs(COIN_ICONS) do
local amount = match(text, "(%d+)%s*|T[^|]*" .. coin[1])
if amount then
copper, found = copper + tonumber(amount) * coin[2], true
end
end
end
return found and copper or nil
end
function Loot.Parse(event, text)
if not ns.IsText(text, true) then
return nil
end
local result, kind
if event == "CHAT_MSG_LOOT" then
kind = "item"
result = read(SELF_ITEMS, text) or read(GROUP_ITEMS, text)
elseif event == "CHAT_MSG_CURRENCY" then
kind = "currency"
result = read(CURRENCY, text)
elseif event == "CHAT_MSG_MONEY" then
result = read(MONEY, text)
if result then
result.kind = "money"
result.copper = Loot.Copper(result.money)
result.bonus, result.guild = nil, nil
end
return result
end
if not (result and result.link) then
return nil
end
result.kind = kind
result.count = tonumber(result.count) or 1
result.name = nil
return result
end
local lastEvent, lastText, lastResult
function Loot.ParseCached(event, text)
if not ns.IsText(text, true) then
return nil
end
if event ~= lastEvent or text ~= lastText then
lastEvent, lastText, lastResult = event, text, Loot.Parse(event, text)
end
return lastResult
end
