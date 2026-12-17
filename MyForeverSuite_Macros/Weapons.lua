local _, ns = ...
local ipairs, format, concat = ipairs, string.format, table.concat
local GetInventoryItemID, GetMacroInfo, EditMacro, GetNumMacros, InCombatLockdown =
GetInventoryItemID, GetMacroInfo, EditMacro, GetNumMacros, InCombatLockdown
local L = ns.L
local macros = ns.modules.Macros
local internal = macros.internal
local module = macros:NewPart({
key = "weaponSets", name = L.MACROS_WEAPONS, description = L.MACROS_WEAPONS_DESC,
section = L.MACROS_WEAPONS,
}, {
weaponSets = false,
weaponSetsSaved = {},
})
macros.perCharacter = macros.perCharacter or {}
macros.perCharacter.weaponSetsSaved = true
local SETS = 3
local SLOTS = { 16, 17, 18 }
local CHARACTER_FIRST = (MAX_ACCOUNT_MACROS or 120) + 1
local function macroName(set)
return format(L.MACROS_WEAPONS_MACRO, set)
end
local function itemName(slot)
local id = GetInventoryItemID("player", slot)
if not id then
return nil
end
local name = C_Item.GetItemNameByID(id)
return ns.IsText(name, true) and name or nil
end
local function body(saved)
local lines = { "#showtooltip" }
for _, slot in ipairs(SLOTS) do
if saved[slot] then
lines[#lines + 1] = format("/equipslot %d %s", slot, saved[slot])
end
end
return concat(lines, "\n")
end
local function writeOwn()
if not (module.enabled and internal.Ready()) then
return
end
for set = 1, SETS do
local saved = module.db.weaponSetsSaved[set]
if saved and next(saved) then
internal.Want(macroName(set))
internal.Write(macroName(set), body(saved))
end
end
end
local function rewrite(changes)
local account, character = GetNumMacros()
local indexes = {}
for i = 1, account or 0 do
indexes[#indexes + 1] = i
end
for i = CHARACTER_FIRST, CHARACTER_FIRST + (character or 0) - 1 do
indexes[#indexes + 1] = i
end
local count = 0
for _, index in ipairs(indexes) do
local name, icon, text = GetMacroInfo(index)
if ns.IsText(text, true) and text:find("/equipslot", 1, true) then
local changed = false
local lines = {}
for line in (text .. "\n"):gmatch("(.-)\n") do
local head, slot, item = line:match("^(%s*/equipslot%s*[^%d]-)(%d+)%s+(.-)%s*$")
local change = slot and changes[tonumber(slot)]
if change and item == change.old then
line = head .. slot .. " " .. change.new
changed = true
end
lines[#lines + 1] = line
end
if changed then
EditMacro(index, name, icon, concat(lines, "\n"))
count = count + 1
end
end
end
return count
end
local function save(set)
if InCombatLockdown() then
ns.Frames.ErrorMessage(L.MACROS_WEAPONS_IN_COMBAT)
return
end
local saved = module.db.weaponSetsSaved
local old = saved[set] or {}
local new = {}
local changes = {}
for _, slot in ipairs(SLOTS) do
new[slot] = itemName(slot)
if old[slot] and new[slot] and old[slot] ~= new[slot] then
changes[slot] = { old = old[slot], new = new[slot] }
end
end
saved[set] = new
local count = next(changes) and rewrite(changes) or 0
writeOwn()
ns.Print(format(L.MACROS_WEAPONS_SAVED, set, count))
end
function module:OnReady()
writeOwn()
end
function module:OnEnable()
self:On("PLAYER_REGEN_ENABLED", writeOwn)
writeOwn()
end
function module:OnDisable()
for set = 1, SETS do
internal.Delete(macroName(set))
end
end
for set = 1, SETS do
macros.actions[#macros.actions + 1] = {
name = format(L.MACROS_WEAPONS_SAVE, set), button = L.MACROS_WEAPONS_SAVE_BUTTON,
description = L.MACROS_WEAPONS_SAVE_DESC,
fn = function()
save(set)
end,
}
macros.actions[#macros.actions + 1] = {
name = format(L.MACROS_WEAPONS_PICKUP, set), button = L.MACROS_PICKUP_BUTTON,
description = L.MACROS_WEAPONS_PICKUP_DESC,
fn = function()
internal.Pickup(macroName(set), writeOwn)
end,
}
end
