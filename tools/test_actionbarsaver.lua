-- Checks of Action Bar Saver: snapshot, save per spec, restore on spec change (only differing
-- slots, macros by name, spell ranks by name, missing reported, empty slots cleared), combat
-- deferral, saves ignored while restoring or when the spec no longer matches.
-- Usage: luajit test_actionbarsaver.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }

-- A fake action bar world.
local bars = {} -- [slot] = { kind, id }
local cursor = nil
local known = { [100] = "Mortal Strike", [200] = "Shield Slam", [300] = "Heroic Strike", [301] = "Heroic Strike" }
local macros = { "Charge", "Taunt" } -- index -> name
local spec, combat = 1, false
local timers = {}
C_Timer = C_Timer or {}
C_Timer.After = function(_, fn) timers[#timers + 1] = fn end
local function runTimers()
  for _ = 1, 10 do
    local list = timers
    timers = {}
    if #list == 0 then return end
    for _, fn in ipairs(list) do fn() end
  end
end
GetActiveTalentGroup = function() return spec end
InCombatLockdown = function() return combat end
HasAction = function(slot) return bars[slot] ~= nil end
GetActionInfo = function(slot) local a = bars[slot] if a then return a[1], a[2] end end
GetSpellInfo = function(id) return known[id] end
GetMacroInfo = function(i) return macros[i], 1, "/say " .. tostring(macros[i]) end
GetMacroIndexByName = function(name) for i, n in ipairs(macros) do if n == name then return i end end return 0 end
local bags = { [5] = true }
PickupSpell = function(x)
  if type(x) == "number" then
    if known[x] then cursor = { "spell", x } end
  else
    for id, n in pairs(known) do if n == x then cursor = { "spell", id } return end end
  end
end
-- Like this client: C_Spell has the spell functions, there's no global PickupSpell or GetSpellInfo.
C_Spell = { PickupSpell = PickupSpell, GetSpellName = function(id) return known[id] end }
PickupSpell, GetSpellInfo = nil, nil
PickupItem = function(id) if bags[id] then cursor = { "item", id } end end
C_Item = { PickupItem = PickupItem }
PickupMacro = function(i) cursor = { "macro", i } end
GetCursorInfo = function() return cursor and cursor[1] end
ClearCursor = function() cursor = nil end
local placedCount = 0
PlaceAction = function(slot) local old = bars[slot] bars[slot] = cursor cursor = old placedCount = placedCount + 1 end
PickupAction = function(slot) cursor = bars[slot] bars[slot] = nil end

local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return H.loaded[name] or false end
C_AddOns.LoadAddOn = function(name) if H.loaded[name] then return true end return H.loadAddon(addons, name) and true or false end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_ActionBarSaver"), "pack")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local printed = {}
ns.Print = function(t) printed[#printed + 1] = t end
local regenWaiting = {}
ns.AfterCombat = function(fn) if combat then regenWaiting[#regenWaiting + 1] = fn else fn() end end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.ActionBarSaver
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal

-- Spec 1 bars.
bars[1] = { "spell", 100 }
bars[2] = { "macro", 1 }
bars[3] = { "item", 5 }
bars[4] = { "spell", 300 }
I.Save()
check(db.spec == 1 and I.Count(db.layouts[1]) == 4, "spec 1 saved")
check(db.layouts[1][2][3] == "Charge", "macro saved by name")

-- Switch to spec 2 with no layout yet: current bars are saved as spec 2.
spec = 2
I.OnSpec() runTimers()
check(db.spec == 2 and I.Count(db.layouts[2]) == 4, "spec 2 starts from current bars")

-- Change bars in spec 2; the auto-save follows.
bars[1] = { "spell", 200 }
bars[4] = nil
bars[3] = nil
bars[10] = { "macro", 2 }
I.Changed() runTimers()
check(db.layouts[2][1][2] == 200 and db.layouts[2][4] == nil and db.layouts[2][10][3] == "Taunt", "spec 2 auto-saved")
check(db.layouts[1][1][2] == 100, "spec 1 untouched")

-- A slot change while the spec no longer matches isn't saved.
spec = 1
bars[1] = nil
I.Changed() runTimers()
check(db.layouts[2][1] ~= nil and db.layouts[2][1][2] == 200, "no save during switch")

-- Back to spec 1: restored. Macro order changed meanwhile: found by name.
macros = { "Taunt", "Charge" }
known[300] = nil -- rank 1 gone; rank 2 (301) shares the name
bags[5] = nil -- item no longer in bags
placedCount = 0
printed = {}
I.OnSpec() runTimers()
check(bars[1] and bars[1][2] == 100, "spell restored")
check(bars[2] and bars[2][1] == "macro" and macros[bars[2][2]] == "Charge", "macro restored by name")
check(bars[4] and bars[4][2] == 301, "other rank by name")
check(bars[10] == nil, "spec 2-only slot emptied")
check(bars[3] == nil or bars[3][2] == 5, "item slot left alone or kept")
check(db.spec == 1, "spec recorded")
check(printed[1] and printed[1]:find("spec 1", 1, true) and printed[2] and printed[2]:find("item 5", 1, true), "chat reports missing")
check(not I.Restoring(), "restore flag cleared")

-- Only differing slots are touched.
placedCount = 0
I.Restore(db.layouts[1])
check(placedCount == 0, "nothing placed when equal")

-- In combat: waits.
spec = 2
combat = true
I.OnSpec() runTimers()
check(bars[1][2] == 100, "not restored in combat")
combat = false
for _, fn in ipairs(regenWaiting) do fn() end
runTimers()
check(bars[1][2] == 200 and bars[10] and macros[bars[10][2]] == "Taunt", "restored after combat")

-- Holding something on the cursor: waits until it's dropped.
spec = 1
cursor = { "spell", 200 }
I.OnSpec()
local list = timers timers = {} for _, fn in ipairs(list) do fn() end -- the 0.5 s delay
list = timers timers = {} for _, fn in ipairs(list) do fn() end -- the first retry
check(bars[1][2] == 200, "waits while cursor busy")
cursor = nil
runTimers()
check(bars[1][2] == 100, "restored once cursor free")

-- Auto-restore off: only saved.
db.autoRestore = false
spec = 2
I.OnSpec() runTimers()
check(bars[1][2] == 100 and db.spec == 2, "auto-restore off leaves bars")
I.Apply(nil, true)
runTimers()
check(bars[1][2] == 200, "manual restore works")

check(#I.Status() == 2, "status lines")
bars[150] = { "spell", 100 }
I.Save()
check(db.layouts[I.ActiveSpec()][150] ~= nil, "action bars 6 to 8 (slots 145-180) are saved too")
bars[150] = nil

-- The Fury preset: the main bar's 12 buttons on the no-stance, Battle and Berserker Stance pages,
-- the extras on the bottom-left bar; unknown spells leave their slot; Undo puts the bars back.
UnitClass = function() return "Warrior", "WARRIOR" end
IsPlayerSpell = function(id) return id == 20572 end
known[23881], known[1680], known[12328], known[20572] = "Bloodthirst", "Whirlwind", "Death Wish", "Blood Fury"
bars[75] = { "spell", 300 } -- the 3rd Battle Stance button: Execute isn't known, so it stays
bars[50] = { "spell", 100 } -- a slot the preset doesn't use
db.clearEmpty = true
macros[#macros + 1] = "CHARGE"
I.ApplyPreset("fury")
runTimers()
check(bars[1][2] == 23881 and bars[73][2] == 23881 and bars[97][2] == 23881, "Bloodthirst on button 1 of all three pages")
check(bars[2][2] == 1680 and bars[98][2] == 1680, "Whirlwind on button 2")
check(bars[75][2] == 300, "a spell you don't know leaves its slot as it was")
check(bars[61][2] == 12328 and bars[70][2] == 20572, "Death Wish and your racial on the bottom-left bar")
check(bars[72] and bars[72][1] == "macro" and macros[bars[72][2]] == "CHARGE", "your CHARGE macro on Shift-MMB")
check(bars[50][2] == 100 and db.clearEmpty == true, "other slots untouched, Empty Slots setting kept")
I.Undo()
runTimers()
check(bars[73] == nil and bars[75][2] == 300 and bars[61] == nil and db.backup == nil, "Undo puts the bars back")
local turnedOn
local realSetEnabled = ns.SetEnabled
ns.SetEnabled = function(name, on) turnedOn = name .. tostring(on) rawset(M, "enabled", true) end
rawset(M, "enabled", false)
I.ApplyPreset("fury")
runTimers()
ns.SetEnabled = realSetEnabled
check(turnedOn == "ActionBarSaver" .. "true" and db.backup ~= nil, "the preset turns Action Bar Saver on when it was off, for Undo")
I.Undo()
runTimers()
UnitClass = function() return "Mage", "MAGE" end
I.ApplyPreset("fury")
runTimers()
check(bars[73] == nil, "the Fury preset does nothing for a mage")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))

os.exit(fails == 0 and 0 or 1)
