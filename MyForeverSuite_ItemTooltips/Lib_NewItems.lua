local _, ns = ...
local type, floor, tonumber, gmatch = type, math.floor, tonumber, string.gmatch
local NewItems = {}
ns.NewItems = NewItems
-- The id ranges as a flat list { low1, high1, low2, high2, ... }, unpacked from the packed string
-- on first use: a table of thousands of numbers would cost load time and memory at every login.
local function unpackRuns(data)
local packed = data.newItemsPacked
if type(packed) ~= "string" then
return nil
end
local runs, n, last, low = {}, 0, 0, nil
for token in gmatch(packed, "%w+") do
local value = tonumber(token, 36)
if low then
n = n + 2
runs[n - 1], runs[n] = low, low + value
last, low = low + value, nil
else
low = last + value
end
end
data.newItems, data.newItemsPacked = runs, nil
return runs
end
function NewItems.Has(itemID)
local data = ns.TableData
local runs = data and (data.newItems or unpackRuns(data))
if type(itemID) ~= "number" or not runs then
return false
end
if itemID > (data.newItemsHighest or itemID) then
return true
end
local low, high = 1, #runs / 2
while low <= high do
local middle = floor((low + high) / 2)
if itemID < runs[middle * 2 - 1] then
high = middle - 1
elseif itemID > runs[middle * 2] then
low = middle + 1
else
return true
end
end
return false
end
