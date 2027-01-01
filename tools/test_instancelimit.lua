-- Checks of Instance Limit: the hourly count over all characters, the hour counted from leaving,
-- re-entering the same copy, resets, and the dungeon copy read from creature GUIDs.
-- Usage: luajit test_instancelimit.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
date, time = os.date, os.time
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  print((ok and "ok   " or "FAIL ") .. what)
  if not ok then fails = fails + 1 end
end
local printed = {}
ns.Print = function(text) printed[#printed + 1] = text end
assert(H.loadAddon(addons, "MyForeverSuite_InstanceLimit"), "loads")
local m = ns.modules.InstanceLimit
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(m, "db", db)
local I = m.internal
local char = "Main"
UnitName = function() return char end

check(I.Entered("Deadmines", 0) == true, "first run counts")
I.Left(1800)
check(I.Entered("Deadmines", 1900) == false, "back into the same dungeon within the hour: the same run")
I.Left(2000)
local n, wait = I.Count(2000)
check(n == 1 and wait == 3600, "one run; it frees an hour after leaving")
I.WasReset("Deadmines")
check(I.Entered("Deadmines", 2100) == true, "after a reset it's a new run")
I.Left(2500)
char = "Fast"
check(I.Entered("Deadmines", 2600) == true, "another character's run is a new one")
I.Left(3000)
n = I.Count(3000)
check(n == 3, "the count is for all characters together")
I.Entered("Wailing Caverns", 3100); I.Left(3200)
printed = {}
I.Entered("Shadowfang Keep", 3300)
check(#printed == 1 and printed[1]:find("5/5"), "warns at the 5th")
n, wait = I.Count(3400)
check(n == 5 and wait == 2000 + 3600 - 3400, "full: the next frees when the oldest left an hour ago")
check(I.Count(5600) == 4, "an hour after leaving, a run stops counting")
I.Left(5600)

-- The copy from creature GUIDs.
check(I.FromGuid("Creature-0-4372-36-123-639-0000ABCDEF", 36) == 123, "copy read from a creature GUID")
check(I.FromGuid("Pet-0-4372-36-123-639-0000ABCDEF", 36) == nil, "pets don't count")
check(I.FromGuid("Creature-0-4372-33-999-639-0000ABCDEF", 36) == nil, "another map's id doesn't count")
db.runs = {}
char = "Main"
I.Entered("Deadmines", 10000)
check(I.Copy(77, 10010) == nil, "one sighting changes nothing")
check(I.Copy(77, 10020) == "set", "two agree: the run's copy is set")
I.Left(10500)
I.Entered("Deadmines", 10600)
I.Copy(88, 10610)
check(I.Copy(88, 10620) == "new", "back in, but another copy: a new run")
n = I.Count(10700)
check(n == 2, "both count")
I.Left(10800)
I.WasReset("Deadmines")
I.Entered("Deadmines", 10900)
I.Copy(88, 10910)
check(I.Copy(88, 10920) == "merged", "a reset that didn't happen: the same copy goes on")
check(I.Count(11000) == 2, "merged, not counted twice")
local lines = I.Lines(11000)
check(#lines == 3 and lines[1]:find("2/5") and lines[2]:find("inside"), "panel: count, then the run you're in")
I.Left(11000)
db.hideEmpty = true
check(#I.Lines(30000) == 0, "nothing counts: nothing shown")
check(m.defaults.panel == true, "panel shown by default")
local hasOption = false
for _, o in ipairs(m.options) do if o.key == "panel" then hasOption = true end end
check(hasOption, "Show Panel option")
check(ns.Dock.FOREIGN.MailFrame[1] == "BankDistroMailPanel", "suite panels line up after BankDistro's mail panel")
print(format("%d checks, %d failed", checks, fails))
os.exit(fails == 0 and 0 or 1)
