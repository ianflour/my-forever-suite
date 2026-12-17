-- Checks of Sell or Keep: which bag items it says to keep (quest, recipe you know, crate or writ
-- you hold, reputation not maxed), to sell at auction (beats the vendor by the margin) or to vendor.
-- Usage: luajit test_sellorkeep.lua <AddOns dir>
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
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_ItemUses"), "item uses loads")
assert(H.loadAddon(addons, "MyForeverSuite_SellOrKeep"), "sell or keep loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
-- Bags: 1 quest item, 2 recipe mat, 3 crate good, 4 rep turn-in, 5 sells well, 6 vendor better,
-- 7 bound, 8 no auction price, 9 rep turn-in for an exalted faction.
local bag = {
  { itemID = 1, stackCount = 5 }, { itemID = 2, stackCount = 20 }, { itemID = 3, stackCount = 10 },
  { itemID = 4, stackCount = 3 }, { itemID = 5, stackCount = 2 }, { itemID = 5, stackCount = 3 },
  { itemID = 6, stackCount = 1 }, { itemID = 7, stackCount = 1, isBound = true }, { itemID = 8, stackCount = 4 },
  { itemID = 9, stackCount = 1 },
}
ns.Bags.Each = function(fn) for i, info in ipairs(bag) do fn(0, i, info) end end
local auction = { [1] = 500, [2] = 100, [3] = 50, [4] = 80, [5] = 1000, [6] = 100, [9] = 900 }
local vendor = { [1] = 10, [2] = 5, [3] = 5, [4] = 5, [5] = 100, [6] = 90, [8] = 25, [9] = 1 }
ns.Prices.Auction = function(id) return auction[id] end
ns.Prices.Vendor = function(id) return vendor[id] end
local held = { [5001] = 1 }
C_Item = { GetItemCount = function(id) return held[id] or 0 end, GetItemNameByID = function(id) return "Item " .. id end }
IsPlayerSpell = function(spell) return spell == 777 end
C_Reputation = { GetFactionDataByID = function(id)
  if id == 70 then return { name = "Steamwheedle", reaction = 5 } end
  if id == 71 then return { name = "Maxed", reaction = 8 } end
end }
local uses = ns.modules.ItemUses.internal
uses.recipes = { [2] = { 171, 0, 1, 777 } }
uses.crates = { [3] = { 5001, 10 } }
uses.writs = {}
uses.reps = { [4] = { 70, 1 }, [9] = { 71, 1 } }
ns.Professions.Rank = function(line) return line == 171 and 150 or nil end
QuestieDB = ns.QuestieDB
ns.QuestieDB.IsReady = function() return true end
ns.QuestieDB.Quest = function(id) if id == 50 then return { name = "Bring Item 1", objectives = { { kind = "item", id = 1 } } } end end
C_QuestLog = { GetNumQuestLogEntries = function() return 1 end, GetInfo = function() return { questID = 50, title = "Bring Item 1" } end }
local M = ns.modules.SellOrKeep
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
local rows = I.Rows()
local by = {}
for _, r in ipairs(rows) do by[r.item] = r end
check(by[7] == nil, "soulbound items aren't listed")
check(by[1].verdict == "keep" and by[1].reason:find("Bring Item 1", 1, true), "quest item kept: " .. by[1].reason)
check(by[2].verdict == "keep" and by[2].reason:find("1 recipes you know", 1, true), "recipe material kept: " .. by[2].reason)
check(by[3].verdict == "keep" and by[3].reason:find("Item 5001", 1, true), "crate good kept: " .. by[3].reason)
check(by[4].verdict == "keep" and by[4].reason:find("Steamwheedle", 1, true), "rep turn-in kept")
check(by[9].verdict == "sell", "an exalted faction's turn-in isn't kept")
check(by[5].verdict == "sell" and by[5].count == 5 and by[5].value == 5 * 950, "stacks added up, sold at auction after the cut")
check(by[6].verdict == "vendor", "auction barely beats vendor: vendor")
check(by[8].verdict == "vendor" and by[8].reason == ns.L.SELLORKEEP_WHY_NO_PRICE, "no auction price: vendor")
check(rows[1].verdict == "sell" and rows[#rows].verdict == "keep", "sell first, keep last")
check(rows[1].item == 5, "biggest sale first")
db.margin = 0
check(I.Rows()[1] and (function() for _, r in ipairs(I.Rows()) do if r.item == 6 then return r.verdict == "sell" end end end)(),
  "no margin: auction wins at 95 vs 90")
db.keepQuests, db.keepRecipes, db.keepWaylaid, db.keepReputation = false, false, false, false
local any = false
for _, r in ipairs(I.Rows()) do if r.verdict == "keep" then any = true end end
check(not any, "every keep rule off: nothing kept")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
