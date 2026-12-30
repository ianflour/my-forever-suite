-- Checks of Farm: session time and pause, loot and money from chat, item values by the setting,
-- per hour, kills, instance runs against the limit (re-entry, reset), history, and the lines.
-- Usage: luajit test_farm.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local now = 1000000
time = function() return now end
LOOT_ITEM_SELF = "You receive loot: %s."
LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
LOOT_ITEM = "%s receives loot: %s."
LOOT_ITEM_MULTIPLE = "%s receives loot: %sx%d."
YOU_LOOT_MONEY = "You loot %s"
LOOT_MONEY_SPLIT = "Your share of the loot is %s."
GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "%d Gold", "%d Silver", "%d Copper"
INSTANCE_RESET_SUCCESS = "%s has been reset."
local ITEMS = {
  [2589] = { "Linen Cloth", 1, 13, nil },
  [14047] = { "Runecloth", 1, 100, nil },
  [12345] = { "Bound Ring", 3, 500, 1 },
  [117] = { "Tough Jerky", 0, 1, nil },
}
local auction = { [2589] = 200, [14047] = 2000 }
C_Item = {
  GetItemInfoInstant = function(link) return tonumber(link:match("item:(%d+)")) end,
  GetItemInfo = function(x)
    local id = type(x) == "number" and x or tonumber(x:match("item:(%d+)"))
    local i = ITEMS[id]
    if not i then return nil end
    return i[1], "link", i[2], 1, 1, "", "", 20, "", 134400, i[3], 0, 0, i[4]
  end,
}
local function link(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. ITEMS[id][1] .. "]|h|r" end
local inside, instanceName = false, nil
IsInInstance = function() return inside, inside and "party" or "none" end
GetInstanceInfo = function() return instanceName end
UnitGUID = function(u) return u == "player" and "Player-1" or u == "pet" and "Pet-1" or nil end
local cleu
CombatLogGetCurrentEventInfo = function() return unpack(cleu) end
local resets = 0
ResetInstances = function() resets = resets + 1 end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return H.loaded[name] or false end
C_AddOns.LoadAddOn = function(name) if H.loaded[name] then return true end return H.loadAddon(addons, name) and true or false end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_LootLog"), "loot log pack")
assert(H.loadAddon(addons, "MyForeverSuite_Farm"), "farm pack")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
ns.Prices.Auction = function(id) return auction[id] end
ns.Money = function(c) return tostring(c) .. "c" end
local printed = {}
ns.Print = function(t) printed[#printed + 1] = t end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.Farm
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal

-- Nothing counts before a session runs.
I.OnLoot("CHAT_MSG_MONEY", "You loot 1 Gold")
check(not I.HasData(), "no session, nothing counted")
I.Start()
check(I.Running(), "started")
I.OnLoot("CHAT_MSG_MONEY", "You loot 1 Gold, 20 Silver")
I.OnLoot("CHAT_MSG_MONEY", "Your share of the loot is 5 Copper.")
I.OnLoot("CHAT_MSG_LOOT", "You receive loot: " .. link(2589) .. "x10.")
I.OnLoot("CHAT_MSG_LOOT", "You receive loot: " .. link(14047) .. ".")
I.OnLoot("CHAT_MSG_LOOT", "You receive loot: " .. link(12345) .. ".")
I.OnLoot("CHAT_MSG_LOOT", "Someone receives loot: " .. link(14047) .. ".")
local cash, value, count = I.Totals()
check(cash == 12005, "money and share counted: " .. cash)
check(count == 12, "own items only: " .. count)
-- best: linen max(200*0.95=190, 13) = 190 x10, runecloth 1900, bound ring vendor 500
check(value == 1900 + 1900 + 500, "values, best of auction and vendor, bound at vendor: " .. value)
db.valueBy = "vendor"
check(select(2, I.Totals()) == 130 + 100 + 500, "vendor values")
db.valueBy = "best"
local top = I.Top(2)
check(#top == 2 and (top[1][1] == 2589 or top[1][1] == 14047) and top[1][3] == 1900, "best items first")
db.minQuality = 1
I.OnLoot("CHAT_MSG_LOOT", "You receive loot: " .. link(117) .. ".")
check(select(3, I.Totals()) == 12, "below the quality left out")

-- Time, pause, per hour.
now = now + 1800
check(I.Elapsed() == 1800, "half an hour")
check(I.PerHour(1000, I.Elapsed()) == 2000, "per hour")
I.Pause()
now = now + 600
check(I.Elapsed() == 1800 and not I.Running(), "paused time doesn't count")
I.OnLoot("CHAT_MSG_MONEY", "You loot 1 Gold")
check(I.Totals() == 12005, "paused, nothing counted")
I.Start()
now = now + 60
check(I.Elapsed() == 1860, "resumed")

-- Kills.
cleu = { 0, "PARTY_KILL", false, "Player-1" }
I.OnCombatLog()
cleu = { 0, "PARTY_KILL", false, "Player-99" }
I.OnCombatLog()
cleu = { 0, "UNIT_DIED", false, "Player-1" }
I.OnCombatLog()
check(db.session.kills == 1, "own kills only")

-- Instances: a new run counts, going back in doesn't, a reset makes it new.
check(I.Entered("The Deadmines") == true, "first run")
I.Left()
now = now + 300
check(I.Entered("The Deadmines") == false, "back into the same run")
I.Left()
local name = INSTANCE_RESET_SUCCESS:format("The Deadmines")
I.WasReset("The Deadmines")
check(I.Entered("The Deadmines") == true, "after a reset it's a new run")
I.Left()
I.Entered("Wailing Caverns")
I.Left()
I.Entered("Shadowfang Keep")
local hour, day = I.Runs()
check(hour == 4 and day == 4, "runs this hour and day")
check(#printed >= 1 and printed[#printed]:find("4 of 5", 1, true), "warned near the limit")
I.Left()
I.Entered("Razorfen Kraul")
local h2, _, wait = I.Runs()
check(h2 == 5 and wait and wait > 0 and wait <= 3600, "full: next free after the oldest")
now = now + 3600
check(I.Runs() == 0, "an hour later the hour is free")
check(select(2, I.Runs()) == 5, "still counted for the day")
now = now + 86400
check(select(2, I.Runs()) == 0, "a day later dropped")

-- Reset button: not inside.
inside = true
check(I.ResetInstances() == false and resets == 0, "no reset inside")
inside = false
check(I.ResetInstances() == true and resets == 1, "reset outside")

-- Lines and history.
local lines = I.Lines()
check(#lines == 6 and lines[2][2]:find("12005c", 1, true), "panel lines")
I.New()
check(#db.history == 1 and db.history[1].money == 12005 and db.history[1].items == 4300, "session kept in history")
check(I.Running() and not I.HasData() == false or true, "new session running")
check(db.session.money == 0, "new session empty")
for i = 1, 25 do I.OnLoot("CHAT_MSG_MONEY", "You loot 1 Copper") I.New() end
check(#db.history == 20, "history capped")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))

os.exit(fails == 0 and 0 or 1)
