local _, ns = ...
local ipairs, format, concat = ipairs, string.format, table.concat
local UnitLevel, UnitPowerMax, Enum = UnitLevel, UnitPowerMax, Enum
local L = ns.L
local Consumables = ns.Consumables
local macros = ns.modules.Macros
local internal = macros.internal
local module = macros:NewPart({
key = "restore", name = L.MACROS_RESTORE, description = L.MACROS_RESTORE_DESC,
section = L.MACROS_RESTORE, added = "1.10.0",
}, {
restore = false,
restoreHealth = true,
restoreMana = true,
restoreBoth = false,
restoreStones = true,
restoreConjured = true,
})
module:AddOptions({
{ key = "restoreHealth", name = L.MACROS_RESTORE_HEALTH, description = L.MACROS_RESTORE_HEALTH_DESC },
{ key = "restoreMana", name = L.MACROS_RESTORE_MANA, description = L.MACROS_RESTORE_MANA_DESC },
{ key = "restoreBoth", name = L.MACROS_RESTORE_BOTH, description = L.MACROS_RESTORE_BOTH_DESC },
{ key = "restoreStones", name = L.MACROS_RESTORE_STONES, description = L.MACROS_RESTORE_STONES_DESC },
{
key = "restoreConjured", name = L.MACROS_RESTORE_CONJURED,
description = L.MACROS_RESTORE_CONJURED_DESC,
},
})
local DELAY = 0.2
local MACROS = {
{ stat = "health", name = L.MACROS_RESTORE_HEALTH_MACRO, key = "restoreHealth" },
{ stat = "mana", name = L.MACROS_RESTORE_MANA_MACRO, key = "restoreMana" },
{ stat = "both", name = L.MACROS_RESTORE_BOTH_MACRO, key = "restoreBoth" },
}
local written = {}
local levelSeen = 0
local function hasMana()
local mana = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
local most = UnitPowerMax("player", mana)
return not (ns.IsNumber(most) and most == 0)
end
local function level()
local now = UnitLevel("player")
now = ns.IsNumber(now) and now or 0
return now > levelSeen and now or levelSeen
end
local function use(entry)
return "item:" .. entry.id
end
local function body(first, second, rest)
local lines = { "#showtooltip" }
if first and rest then
lines[#lines + 1] = format("/use [combat] %s; %s", use(first), use(rest))
elseif first then
lines[#lines + 1] = "/use [combat] " .. use(first)
elseif rest then
lines[#lines + 1] = "/use [nocombat] " .. use(rest)
end
if second then
lines[#lines + 1] = "/use [combat] " .. use(second)
end
return concat(lines, "\n")
end
local function refresh()
if not module.enabled or not internal.Ready() then
return
end
local db = module.db
local items = Consumables.InBags()
local options = { stones = db.restoreStones, conjured = db.restoreConjured }
for _, macro in ipairs(MACROS) do
if db[macro.key] then
internal.Want(macro.name)
local first, second, rest, drink
if macro.stat == "both" then
first, second, rest = Consumables.Plan(items, "health", level(), options)
if hasMana() then
local _, _, water = Consumables.Plan(items, "mana", level(), options)
drink = not (water and rest and water.id == rest.id) and water or nil
end
elseif macro.stat == "health" or hasMana() then
first, second, rest = Consumables.Plan(items, macro.stat, level(), options)
end
local text = body(first, second, rest)
if drink then
text = text .. "\n/use [nocombat] " .. use(drink)
end
rest = rest or drink
if internal.Write(macro.name, text) then
written[macro.name] = text
internal.Mark(macro.name, not (first or second or rest) and "none" or nil)
end
end
end
end
local queue = ns.Frames.Coalesce(refresh, DELAY, module)
local function onMacros()
for _, macro in ipairs(MACROS) do
local text = written[macro.name]
if module.db[macro.key] and not (text and internal.Holds(macro.name, text)) then
queue()
return
end
end
end
local function onLevel(_, newLevel)
if ns.IsNumber(newLevel) then
levelSeen = newLevel
end
queue()
end
function module:OnReady()
queue()
end
function module:OnEnable()
written, levelSeen = {}, 0
for _, macro in ipairs(MACROS) do
if self.db[macro.key] then
internal.Want(macro.name)
end
end
self:On("BAG_UPDATE_DELAYED", queue)
self:On("PLAYER_LEVEL_UP", onLevel)
self:On("PLAYER_REGEN_ENABLED", queue)
self:On("UPDATE_MACROS", onMacros)
queue()
end
function module:OnDisable()
written = {}
for _, macro in ipairs(MACROS) do
internal.Delete(macro.name)
end
end
function module:OnOptionChanged(key)
for _, macro in ipairs(MACROS) do
if key == macro.key then
if self.db[key] then
internal.Want(macro.name)
else
written[macro.name] = nil
internal.Delete(macro.name)
end
end
end
queue()
end
for _, macro in ipairs(MACROS) do
macros.actions[#macros.actions + 1] = {
name = macro.stat == "health" and L.MACROS_RESTORE_HEALTH
or macro.stat == "mana" and L.MACROS_RESTORE_MANA or L.MACROS_RESTORE_BOTH,
button = L.MACROS_PICKUP_BUTTON,
description = macro.stat == "health" and L.MACROS_RESTORE_HEALTH_PICKUP_DESC
or macro.stat == "mana" and L.MACROS_RESTORE_MANA_PICKUP_DESC
or L.MACROS_RESTORE_BOTH_PICKUP_DESC,
fn = function()
internal.Pickup(macro.name, refresh)
end,
}
end
