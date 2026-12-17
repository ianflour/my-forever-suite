-- Checks of Taxi.Served: taxi nodes without a QuestieDB flight master nearby are left out.
-- Usage: luajit test_taxiserved.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
InCombatLockdown = function() return false end
local queued = {}
C_Timer = { After = function(_, fn) queued[#queued + 1] = fn end, NewTicker = function() return { Cancel = function() end } end }
debugprofilestop = function() return 0 end
local function vec(x, y) return { GetXY = function() return x, y end } end
CreateVector2D = vec
-- Map 1 is 1000 yards square on continent 0.
C_Map = {
  GetWorldPosFromMapPos = function(map, v)
    local x, y = v:GetXY()
    return 0, vec(x * 1000, y * 1000)
  end,
  GetMapInfo = function() return { name = "Zone" } end,
}
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
local Q = ns.QuestieDB
Q.IsAvailable = function() return true end
Q.OnReady = function(fn) fn() end
Q.NpcFlag = function(name) return name == "FLIGHT_MASTER" and 8 or nil end
Q.Ids = function() return { 1, 2, 3 } end
Q.NpcFlags = function(id) return id == 2 and 8 + 2 or 1 end
Q.HasFlag = function(mask, flag) return mask % (flag * 2) >= flag end
Q.Npc = function(id) return { spawns = { { uiMapID = 1, x = 0.5, y = 0.5 } } } end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local T = ns.Taxi
local real = { nodeID = 10, position = { x = 0.52, y = 0.5 } }
local ghost = { nodeID = 11, position = { x = 0.1, y = 0.1 } }
local called = false
T.WhenMasters(function() called = true end)
while #queued > 0 do table.remove(queued, 1)() end
check(called, "waiting callback runs once the list is built")
check(T.Served(1, real) == true, "node 20 yards from a flight master is shown")
check(T.Served(1, ghost) == false, "node with no flight master is left out")
check(T.Served(1, { nodeID = 12 }) == false, "node without a position is left out")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
