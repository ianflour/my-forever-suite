local _, ns = ...
-- Action Bar Saver: keeps one action bar layout per spec. Whatever you put on your bars is saved
-- for the spec you're in; when you change spec, that spec's layout goes back on the bars (after
-- combat, and only the slots that differ). Spells, items, macros (by name), mounts, pets and
-- equipment sets. Anything you no longer have is left out and named in chat.
local _G, pairs, ipairs, type, format, tostring, wipe = _G, pairs, ipairs, type, string.format, tostring, wipe
local L = ns.L
local module = ns.NewModule("ActionBarSaver", L.ACTIONBARSAVER_DESC, {
enabled = false,
autoRestore = true,
clearEmpty = true,
announce = true,
layouts = {},
spec = nil,
-- Your bars as they were before the last preset, for Undo.
backup = nil,
})
module.title = L.ACTIONBARSAVER_TITLE
-- Saved without a default: kept when settings are loaded.
module.keep = { "backup", "spec" }
module.category = "interface"
module.added = "1.12.0"
module.perCharacter = { layouts = true, spec = true, backup = true }
module.options = {
{ key = "autoRestore", name = L.ACTIONBARSAVER_AUTO, description = L.ACTIONBARSAVER_AUTO_DESC },
{ key = "clearEmpty", name = L.ACTIONBARSAVER_CLEAR, description = L.ACTIONBARSAVER_CLEAR_DESC },
{ key = "announce", name = L.ACTIONBARSAVER_ANNOUNCE, description = L.ACTIONBARSAVER_ANNOUNCE_DESC },
}
module.internal = {}
local internal = module.internal
-- 1-120: the main bar with its pages, the side and bottom bars, and the stance bars;
-- 145-180: action bars 6, 7 and 8.
local SLOTS = {}
for slot = 1, 120 do
SLOTS[#SLOTS + 1] = slot
end
for slot = 145, 180 do
SLOTS[#SLOTS + 1] = slot
end
internal.SLOTS = SLOTS

-- This client has C_Spell's versions; older clients the global ones.
function internal.SpellName(id)
local C = _G.C_Spell
local name = (C and C.GetSpellName and C.GetSpellName(id)) or (_G.GetSpellInfo and _G.GetSpellInfo(id))
return ns.IsText(name, true) and name or nil
end
local function pickupSpell(spell)
local C = _G.C_Spell
local fn = (C and C.PickupSpell) or _G.PickupSpell
if fn then
pcall(fn, spell)
end
end
function internal.ActiveSpec()
local get = _G.GetActiveTalentGroup or (_G.C_SpecializationInfo and _G.C_SpecializationInfo.GetActiveSpecGroup)
local spec = get and get()
return ns.IsNumber(spec) and spec or 1
end

-- What one slot holds, as something that can be put back later: { kind, id, name }.
function internal.Describe(slot)
if not _G.HasAction(slot) then
return nil
end
local kind, id, subType = _G.GetActionInfo(slot)
if kind == "spell" and ns.IsNumber(id) then
local name = internal.SpellName(id)
return { "spell", id, ns.IsText(name) and name or nil }
elseif kind == "item" and ns.IsNumber(id) then
return { "item", id }
elseif kind == "macro" and id then
local name, _, body = _G.GetMacroInfo(id)
if ns.IsText(name) then
return { "macro", id, name, body }
end
elseif (kind == "summonmount" or kind == "companion" or kind == "summonpet") and id then
return { kind, id, subType }
elseif kind == "equipmentset" and id then
return { "equipmentset", id }
end
return nil
end
local function same(a, b)
if a == nil or b == nil then
return a == b
end
if a[1] ~= b[1] then
return false
end
if a[1] == "macro" then
return a[3] == b[3]
elseif a[1] == "spell" and a[3] and a[3] == b[3] then
return true -- another rank of the same spell: leave it
end
return a[2] == b[2]
end
internal.Same = same

function internal.Snapshot()
local layout = {}
for _, slot in ipairs(SLOTS) do
layout[slot] = internal.Describe(slot)
end
return layout
end
function internal.Save(spec)
spec = spec or internal.ActiveSpec()
module.db.layouts[spec] = internal.Snapshot()
module.db.spec = spec
end
function internal.Count(layout)
local n = 0
for _ in pairs(layout or {}) do
n = n + 1
end
return n
end

-- Put one saved entry on the cursor. Returns true when the cursor holds it.
local function pickup(entry)
local kind, id = entry[1], entry[2]
if kind == "spell" then
-- By name first: that's the highest rank you know.
if entry[3] then
pickupSpell(entry[3])
end
if not _G.GetCursorInfo() then
pickupSpell(id)
end
elseif kind == "item" then
local fn = (_G.C_Item and _G.C_Item.PickupItem) or _G.PickupItem
fn(id)
elseif kind == "macro" then
local index = _G.GetMacroIndexByName(entry[3])
if ns.IsNumber(index) and index > 0 then
_G.PickupMacro(index)
end
elseif kind == "summonmount" then
local journal = _G.C_MountJournal
if journal and journal.GetMountInfoByID then
local _, spellID = journal.GetMountInfoByID(id)
if ns.IsNumber(spellID) then
pickupSpell(spellID)
end
end
elseif kind == "companion" then
if _G.PickupCompanion and entry[3] then
_G.PickupCompanion(entry[3], id)
end
elseif kind == "summonpet" then
if _G.C_PetJournal and _G.C_PetJournal.PickupPet then
_G.C_PetJournal.PickupPet(id)
end
elseif kind == "equipmentset" then
local sets = _G.C_EquipmentSet
if sets then
local setID = type(id) == "number" and id or (sets.GetEquipmentSetID and sets.GetEquipmentSetID(id))
if setID then
sets.PickupEquipmentSet(setID)
end
end
end
return _G.GetCursorInfo() ~= nil
end
local function label(entry)
if entry[1] == "macro" then
return entry[3]
elseif entry[1] == "spell" then
return entry[3] or ("spell " .. tostring(entry[2]))
elseif entry[1] == "item" then
local name = _G.C_Item and _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(entry[2])
return ns.IsText(name) and name or ("item " .. tostring(entry[2]))
end
return entry[1] .. " " .. tostring(entry[2])
end

-- Put a layout on the bars: only the slots that differ. Returns placed, cleared and the names of
-- what couldn't be placed (spells you don't know in this spec, items you don't have).
local restoring = false
function internal.Restoring()
return restoring
end
function internal.Restore(layout)
local placed, cleared, missing = 0, 0, {}
restoring = true
for _, slot in ipairs(SLOTS) do
local want, have = layout[slot], internal.Describe(slot)
if not same(want, have) then
if want then
if pickup(want) then
_G.PlaceAction(slot)
placed = placed + 1
else
missing[#missing + 1] = label(want)
end
_G.ClearCursor()
elseif module.db.clearEmpty then
_G.PickupAction(slot)
_G.ClearCursor()
cleared = cleared + 1
end
end
end
_G.C_Timer.After(1, function()
restoring = false
end)
return placed, cleared, missing
end

-- Presets: spells in a ready order. Each bar is a list of 12 buttons; a button is a spell ID or a
-- list of spell IDs (the first you know is used). pages: the slots the main bar's 12 buttons go
-- to (warriors: no stance, Battle Stance and Berserker Stance pages, so a stance swap keeps every
-- button where it was); extra: the bottom-left bar.
internal.PRESETS = {
{
key = "fury", class = "WARRIOR", name = L.ACTIONBARSAVER_PRESET_FURY,
pages = { 1, 73, 97 },
main = {
23881, -- Bloodthirst
1680, -- Whirlwind
5308, -- Execute
78, -- Heroic Strike
7384, -- Overpower
1310222, -- Spearing Strike
772, -- Rend
1715, -- Hamstring
1329555, -- Reckless Swings
7386, -- Sunder Armor
6673, -- Battle Shout
2687, -- Bloodrage
},
-- The bottom-left bar: the main bar's keys with Shift.
extraFrom = 61,
extra = {
12328, -- Shift-Q: Death Wish
{ macro = "RECK", spell = 1719 }, -- Shift-E: your RECK macro, or Recklessness
{ macro = "CLEAVE", spell = 845 }, -- Shift-R: your CLEAVE macro, or Cleave
2457, -- Shift-1: Battle Stance
2458, -- Shift-2: Berserker Stance
18499, -- Shift-3: Berserker Rage
12292, -- Shift-4: Sweeping Strikes
6552, -- Shift-C: Pummel
12323, -- Shift-X: Piercing Howl
{ 20572, 20554 }, -- Shift-T: Blood Fury or Berserking
{ macro = "VRUSH" }, -- Shift-^: your VRUSH macro (Victory Rush)
{ macro = "CHARGE", spell = 100 }, -- Shift-MMB: your CHARGE macro, or Charge
},
},
}
local function spellEntry(ids)
if type(ids) == "table" and ids.macro then
-- One of your macros, by name; without it, its spell.
local index = _G.GetMacroIndexByName and _G.GetMacroIndexByName(ids.macro)
if ns.IsNumber(index) and index > 0 then
return { "macro", index, ids.macro }
end
if not ids.spell then
return nil
end
ids = ids.spell
end
if type(ids) ~= "table" then
ids = { ids }
end
for _, id in ipairs(ids) do
local name = internal.SpellName(id)
if name and (#ids == 1 or ns.IsTrue(_G.IsPlayerSpell and _G.IsPlayerSpell(id))) then
return { "spell", id, name }
end
end
end
function internal.Preset(key)
for _, preset in ipairs(internal.PRESETS) do
if preset.key == key then
return preset
end
end
end
-- Your bars with the preset's buttons written in. Only the preset's slots change.
function internal.PresetLayout(preset)
local layout = internal.Snapshot()
for _, first in ipairs(preset.pages) do
for i, ids in ipairs(preset.main) do
layout[first + i - 1] = spellEntry(ids)
end
end
if preset.extra then
for i, ids in ipairs(preset.extra) do
layout[preset.extraFrom + i - 1] = spellEntry(ids)
end
end
return layout
end
function internal.ApplyPreset(key)
local preset = internal.Preset(key)
if not preset then
ns.Print(format(L.ACTIONBARSAVER_PRESET_UNKNOWN, tostring(key)))
return
end
local _, class = _G.UnitClass("player")
if preset.class ~= class then
ns.Print(format(L.ACTIONBARSAVER_PRESET_CLASS, preset.name))
return
end
if not module.enabled then
-- Undo needs the module's saved data, so the preset turns it on.
ns.SetEnabled(module.name, true)
ns.Print(L.ACTIONBARSAVER_TURNED_ON)
end
ns.AfterCombat(function()
module.db.backup = internal.Snapshot()
local saved = module.db.clearEmpty
-- A spell you don't know yet leaves its slot as it was.
module.db.clearEmpty = false
local placed, _, missing = internal.Restore(internal.PresetLayout(preset))
module.db.clearEmpty = saved
ns.Print(format(L.ACTIONBARSAVER_PRESET_DONE, preset.name, placed))
if #missing > 0 then
ns.Print(format(L.ACTIONBARSAVER_MISSING, table.concat(missing, ", ")))
end
end)
end
function internal.Undo()
local backup = module.db and module.db.backup
if not backup then
ns.Print(L.ACTIONBARSAVER_UNDO_NONE)
return
end
ns.AfterCombat(function()
local placed, cleared = internal.Restore(backup)
module.db.backup = nil
ns.Print(format(L.ACTIONBARSAVER_UNDONE, placed + cleared))
end)
end

-- Changing spec: put the new spec's layout back (or save the bars as it if it has none yet).
local tries = 0
function internal.Apply(spec, force)
spec = spec or internal.ActiveSpec()
local layout = module.db.layouts[spec]
if not layout then
internal.Save(spec)
return
end
if not force and not module.db.autoRestore then
module.db.spec = spec
return
end
if _G.GetCursorInfo() then -- you're holding something: wait until you drop it
tries = tries + 1
if tries <= 20 then
_G.C_Timer.After(1, function() internal.Apply(spec, force) end)
end
return
end
tries = 0
ns.AfterCombat(function()
if internal.ActiveSpec() ~= spec then
return -- changed again meanwhile
end
local placed, cleared, missing = internal.Restore(layout)
module.db.spec = spec
if module.db.announce and (placed > 0 or cleared > 0 or #missing > 0 or force) then
ns.Print(format(L.ACTIONBARSAVER_RESTORED, spec, placed + cleared))
if #missing > 0 then
ns.Print(format(L.ACTIONBARSAVER_MISSING, table.concat(missing, ", ")))
end
end
end)
end

-- Saves follow your changes, a moment after the last one, and only while the spec the bars were
-- saved for is still active (so the game's own changes during a spec change aren't saved).
local pending = false
function internal.Changed()
if pending or restoring then
return
end
pending = true
_G.C_Timer.After(0.5, function()
pending = false
if restoring or not module.enabled then
return
end
local spec = internal.ActiveSpec()
if module.db.spec == spec then
internal.Save(spec)
end
end)
end
function internal.OnSpec()
local spec = internal.ActiveSpec()
if module.db.spec ~= spec then
_G.C_Timer.After(0.5, function() internal.Apply(spec) end)
end
end

function internal.Status()
local lines, active = {}, internal.ActiveSpec()
for spec = 1, 2 do
local layout = module.db.layouts[spec]
lines[#lines + 1] = format(L.ACTIONBARSAVER_STATUS, spec, layout and internal.Count(layout) or 0,
spec == active and L.ACTIONBARSAVER_ACTIVE or "")
end
return lines
end
local function slash(arg)
arg = (arg or ""):lower():match("^%s*(%S*)")
if arg == "save" then
internal.Save()
ns.Print(format(L.ACTIONBARSAVER_SAVED, internal.ActiveSpec()))
elseif arg == "restore" then
internal.Apply(nil, true)
elseif arg == "undo" then
internal.Undo()
elseif internal.Preset(arg) then
internal.ApplyPreset(arg)
else
for _, line in ipairs(internal.Status()) do
ns.Print(line)
end
end
end
module.actions = {
{ name = L.ACTIONBARSAVER_SAVE, button = L.ACTIONBARSAVER_SAVE_BUTTON, description = L.ACTIONBARSAVER_SAVE_DESC,
fn = function() slash("save") end },
{ name = L.ACTIONBARSAVER_RESTORE, button = L.ACTIONBARSAVER_RESTORE_BUTTON, description = L.ACTIONBARSAVER_RESTORE_DESC,
fn = function() slash("restore") end },
{ name = L.ACTIONBARSAVER_PRESET_FURY, button = L.ACTIONBARSAVER_PRESET_BUTTON, description = L.ACTIONBARSAVER_PRESET_FURY_DESC,
confirm = L.ACTIONBARSAVER_PRESET_CONFIRM, fn = function() internal.ApplyPreset("fury") end },
{ name = L.ACTIONBARSAVER_UNDO, button = L.ACTIONBARSAVER_UNDO_BUTTON, description = L.ACTIONBARSAVER_UNDO_DESC,
fn = function() internal.Undo() end },
}

function module:OnEnable()
self:On("ACTIONBAR_SLOT_CHANGED", internal.Changed)
for _, event in ipairs({ "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED", "PLAYER_TALENT_UPDATE" }) do
if ns.HasEvent(event) then
self:On(event, internal.OnSpec)
end
end
self:On("PLAYER_ENTERING_WORLD", function()
local spec = internal.ActiveSpec()
if not module.db.layouts[spec] then
_G.C_Timer.After(2, function() internal.Save(spec) end)
elseif module.db.spec ~= spec then
_G.C_Timer.After(2, function() internal.Apply(spec) end)
end
end)
ns.Slash.Add("MFSBARSAVER", "/barsaver", slash, L.ACTIONBARSAVER_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSBARSAVER", "/barsaver")
end
