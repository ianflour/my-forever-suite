local _, ns = ...
local ipairs = ipairs
local internal = ns.modules.Macros.internal
function internal.TankBuffFor(rule, isSelf, isTank, anyTank)
if rule == "everyone" then
return true
elseif rule == "you" then
return isSelf
elseif isTank then
return true
elseif rule == "tanksAndYou" then
return isSelf
end
return isSelf and not anyTank
end
function internal.BuffsTarget(isPlayer, npcs)
return npcs and true or isPlayer ~= false
end
local function reachKey(entry, member)
if entry.reach == "class" then
return member.class
end
return "all"
end
function internal.PlanGroup(members, minimum, canWide)
local wideFor = {}
local counts = {}
local allowed = {}
local mixed = {}
local classEntry = {}
for _, member in ipairs(members) do
local class = member.class
if class then
local entry = member.entry or false
if classEntry[class] == nil then
classEntry[class] = entry
elseif classEntry[class] ~= entry then
mixed[class] = true
end
end
end
if minimum and minimum > 0 then
for _, member in ipairs(members) do
local entry = member.ready and member.entry
if entry and entry.reach then
if allowed[entry] == nil then
allowed[entry] = canWide(entry) and true or false
end
local key = allowed[entry] and reachKey(entry, member)
if key and not (entry.reach == "class" and mixed[key]) then
counts[entry] = counts[entry] or {}
counts[entry][key] = (counts[entry][key] or 0) + 1
end
end
end
end
local best, bestCount, first
for index, member in ipairs(members) do
local entry = member.ready and member.entry
if entry then
first = first or index
local key = counts[entry] and reachKey(entry, member)
local count = key and counts[entry][key] or 0
if count >= (minimum or 0) and count > 0 then
wideFor[index] = true
if not best or count > bestCount then
best, bestCount = index, count
end
end
end
end
if best then
return best, true, wideFor
end
return first, false, wideFor
end
