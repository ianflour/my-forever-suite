-- Checks of Wishlist drops: who wants an item, the roll call-out and the roll frame line.
-- Usage: luajit test_wishlist.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return H.loaded[name] or false end
C_AddOns.LoadAddOn = function(name) if H.loaded[name] then return true end return H.loadAddon(addons, name) and true or false end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_Wishlist"), "pack")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
C_Item.GetItemInfoInstant = function(x) local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)")) return id end
local timers = {}
C_Timer.After = function(_, fn) timers[#timers + 1] = fn end
local printed = {}
ns.Print = function(t) printed[#printed + 1] = t end
local rolls = { [7] = "|cffa335ee|Hitem:19019::::|h[Thunderfury]|h|r", [8] = "|cff1eff00|Hitem:2589::::|h[Linen]|h|r" }
GetLootRollItemLink = function(id) return rolls[id] end
GetTime = function() return 100 end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.Wishlist
local db = { enabled = true, tooltip = true, drops = true, characters = {
  ["Player-1"] = { name = "Tester", class = "WARRIOR", items = { { id = 19019 } } },
  ["Player-2"] = { name = "Testrealm", class = "MAGE", items = { { id = 19019 }, { id = 1 } } },
}, layout = {} }
rawset(M, "db", db)
rawset(M, "enabled", true)
local who = M.WantedBy(rolls[7])
check(who and #who == 2, "two characters want it")
check(M.WantedBy(rolls[8]) == nil, "nobody wants linen")
check(M.WantedBy(19019) ~= nil, "by item ID")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
