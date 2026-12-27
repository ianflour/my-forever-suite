-- Checks of Required Levels: an empty slot or a place that is off (the walker passes false) shows nothing
-- instead of erroring, and "only when too low" hides levels the character already has.
-- Usage: luajit test_requiredlevels.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local T = { level = 20 }
UnitLevel = function() return T.level end
local items = { ["item:1"] = 30, ["item:2"] = 10, ["item:3"] = 1 }
C_Item = {
  GetItemInfo = function(link)
    local need = items[link]
    if need then return "Item", link, 1, 1, need end
  end,
  GetItemInfoInstant = function() return nil end,
}
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_RequiredLevels"), "RequiredLevels loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.RequiredLevels
local levelFor = M.internal.levelFor
M.db = M.db or {}

for _, onlyTooLow in ipairs({ true, false }) do
  M.db.onlyTooLow = onlyTooLow
  local tag = onlyTooLow and " (only too low)" or " (all)"
  local ok, need = pcall(levelFor, false)
  check(ok and need == nil, "false link shows nothing" .. tag)
  ok, need = pcall(levelFor, nil)
  check(ok and need == nil, "nil link shows nothing" .. tag)
  local n, tooLow = levelFor("item:1")
  check(n == 30 and tooLow == true, "level 30 item is too high at 20" .. tag)
  check(levelFor("item:3") == nil, "level 1 item shows nothing" .. tag)
end
M.db.onlyTooLow = true
check(levelFor("item:2") == nil, "only too low: level 10 item hidden at 20")
M.db.onlyTooLow = false
local n, tooLow = levelFor("item:2")
check(n == 10 and tooLow == false, "all: level 10 item shows, not too low")
T.level = nil
n, tooLow = levelFor("item:1")
check(n == 30 and not tooLow, "unknown own level: level shows, not marked too low")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
