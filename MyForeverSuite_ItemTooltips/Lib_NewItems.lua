local _, ns = ...
local type, floor = type, math.floor
local NewItems = {}
ns.NewItems = NewItems
function NewItems.Has(itemID)
local data = ns.TableData
local runs = data and data.newItems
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
