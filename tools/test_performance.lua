-- Checks of the FPS & Latency module: the latency is the median of the home and world readings
-- kept for the chosen time, zero readings are skipped, and the text follows the options.
-- Usage: luajit test_performance.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local now = 1000
GetTime = function() return now end
GetFramerate = function() return 59.6 end
local net = { 1.5, 0.5, 40, 80 }
GetNetStats = function() return unpack(net) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_Performance"), "pack loads")
local m = ns.modules.Performance
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local db = {}
for k, v in pairs(m.defaults) do db[k] = v end
rawset(m, "db", db)

check(m.Median({}) == nil, "median of nothing")
check(m.Median({ 40, 80 }) == 60, "median of home 40 and world 80 is 60")
check(m.Median({ 5, 1, 3 }) == 3, "odd count: middle value")
check(m.Median({ 10, 500, 20, 30 }) == 25, "a spike doesn't move it much")

m.Reset()
m.AddSample(0, 40, 80)
m.AddSample(5, 42, 500)
m.AddSample(10, 0, 0)
local mid, home, world = m.Latency()
check(mid == 61, "median over every reading kept, zeros skipped: " .. tostring(mid))
check(home == 42 and world == 500, "newest home and world")
m.AddSample(70, 45, 90)
mid = m.Latency()
check(mid == 67.5, "readings older than the window drop out: " .. tostring(mid))
db.window = 300
m.Reset()
for i = 1, 10 do m.AddSample(i * 30, 50, 70) end
check(select(1, m.Latency()) == 60, "a longer window keeps more")

check(m.Line(59.6, 61.4) == "|cff40ff4060 fps|r  |cff40ff4061 ms|r", "both, colored: " .. m.Line(59.6, 61.4))
db.colors = false
check(m.Line(25, 300) == "25 fps  300 ms", "no colors")
db.fps = false
check(m.Line(25, 300) == "300 ms", "latency only")
check(m.Line(25, nil) == "- ms", "no reading yet")
db.fps, db.latency = true, false
check(m.Line(25, 300) == "25 fps", "framerate only")
db.colors = true
check(m.Line(25, nil):find("ff4040", 1, true), "low framerate is red")
check(m.Line(45, nil):find("ffd200", 1, true), "middling framerate is yellow")

print(("%d checks, %d failed"):format(checks, fails))
do
  local lines = {}
  local tip = { AddLine = function(_, t) lines[#lines + 1] = t end, AddDoubleLine = function(_, a, b) lines[#lines + 1] = a .. "|" .. b end }
  local ok, err = pcall(m.SuiteLines, tip)
  check(ok, "suite lines: " .. tostring(err))
  check(table.concat(lines, "\n"):find("modules loaded", 1, true), "loaded count shown")
end
print(fails == 0 and "ALL PASSED" or "FAILURES")

os.exit(fails == 0 and 0 or 1)
