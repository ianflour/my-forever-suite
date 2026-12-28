-- Checks of XP Bar Text's XP per hour: gains over the play time they took, breaks counted as the usual
-- gap, only the newest hour of play, and nothing shown before 5 minutes and 3 gains.
-- Usage: luajit test_xpbartext.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
date, time = os.date, os.time
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_XPBarText"), "XPBarText loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local Rate = ns.modules.XPBarText.internal.Rate
local t = 1000000

check(Rate({}, t) == nil, "no gains: no rate")
check(Rate({ { t, 100 }, { t + 60, 100 } }, t + 120) == nil, "two gains: too few")
check(Rate({ { t, 100 }, { t + 30, 100 }, { t + 60, 100 } }, t + 60) == nil, "under 5 minutes of play: none yet")

-- A kill every minute for 10 minutes, 100 XP each: 6000 XP/h (the first gain costs the usual minute).
local log = {}
for i = 0, 9 do log[#log + 1] = { t + i * 60, 100 } end
local r = Rate(log, t + 9 * 60)
check(r and math.floor(r + 0.5) == 6000, "steady play: " .. tostring(r))

-- A 2 hour break in the middle counts as the usual minute, not 2 hours.
local broken = {}
for i = 0, 4 do broken[#broken + 1] = { t + i * 60, 100 } end
for i = 0, 4 do broken[#broken + 1] = { t + 4 * 60 + 7200 + i * 60, 100 } end
r = Rate(broken, broken[#broken][1])
check(r and math.floor(r + 0.5) == 6000, "break ignored: " .. tostring(r))

-- Away now: the time since the last gain counts only up to 10 minutes.
r = Rate(log, t + 9 * 60 + 300)
check(r and math.floor(r + 0.5) == 4000, "5 min since the last gain counts: " .. tostring(r))
r = Rate(log, t + 9 * 60 + 3600)
check(r and math.floor(r + 0.5) == 6000, "an hour away doesn't: " .. tostring(r))

-- Only the newest hour: 2 hours at 50 XP a minute, then the last hour at 200 XP a minute.
local shift = {}
for i = 0, 119 do shift[#shift + 1] = { t + i * 60, 50 } end
for i = 120, 179 do shift[#shift + 1] = { t + i * 60, 200 } end
r = Rate(shift, t + 179 * 60)
check(r and math.floor(r + 0.5) == 12000, "the newest hour only: " .. tostring(r))

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
