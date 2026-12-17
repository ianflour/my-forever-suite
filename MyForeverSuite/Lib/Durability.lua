local _, ns = ...
local GetInventoryItemDurability = GetInventoryItemDurability
local Durability = {}
ns.Durability = Durability
local FIRST_SLOT, LAST_SLOT = 1, 19
function Durability.Fraction(slot)
if not GetInventoryItemDurability then
return nil
end
local current, maximum = GetInventoryItemDurability(slot)
if not (ns.IsNumber(current) and ns.IsNumber(maximum)) or maximum <= 0 then
return nil
end
return current / maximum
end
function Durability.Lowest()
local lowest, lowestSlot
for slot = FIRST_SLOT, LAST_SLOT do
local fraction = Durability.Fraction(slot)
if fraction and (not lowest or fraction < lowest) then
lowest, lowestSlot = fraction, slot
end
end
return lowest, lowestSlot
end
local RANK = { ok = 0, low = 1, broken = 2 }
function Durability.Level(lowest, threshold, broken)
if not lowest then
return "ok"
end
if lowest <= 0 and broken then
return "broken"
end
if lowest < threshold or lowest <= 0 then
return "low"
end
return "ok"
end
function Durability.ShouldWarn(last, now)
return (RANK[now] or 0) > (RANK[last or "ok"] or 0)
end
