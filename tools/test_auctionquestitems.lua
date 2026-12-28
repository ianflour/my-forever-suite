-- Checks of Quest Items at Auction: which quest items it lists (tradeable, still missing, from
-- unfinished quests), the counts, prices and sorting.
-- Usage: luajit test_auctionquestitems.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local log = {
  { isHeader = true, title = "Elwynn Forest" },
  { questID = 10, title = "Wolves" },
  { questID = 11, title = "Done" },
  { questID = 12, title = "More pelts" },
}
local objectives = {
  [10] = { { text = "Wolf killed: 3/8", finished = false, numRequired = 8 },
    { text = "Wolf Pelt: 2/5", finished = false, numRequired = 5 },
    { text = "Bound Thing: 0/1", finished = false, numRequired = 1 },
    { text = "Linen: 4/4", finished = true, numRequired = 4 } },
  [11] = { { text = "Gem: 0/1", finished = false, numRequired = 1 } },
  [12] = { { text = "Wolf Pelt: 2/3", finished = false, numRequired = 3 } },
}
C_QuestLog = {
  GetNumQuestLogEntries = function() return #log, 3 end,
  GetInfo = function(i) return log[i] end,
  GetQuestObjectives = function(id) return objectives[id] end,
  IsComplete = function(id) return id == 11 end,
  IsQuestFlaggedCompleted = function() return false end,
}
local items = {
  [500] = { "Wolf Pelt", 0, have = 2 },
  [501] = { "Bound Thing", 4, have = 0 },
  [502] = { "Linen Cloth", 0, have = 4 },
  [503] = { "Gem", 0, have = 0 },
  [504] = { "Unknown Yet", nil, have = 0 },
}
local requested = {}
C_Item = C_Item or {}
C_Item.GetItemInfo = function(id)
  local it = items[id]
  if not it or not it[2] then return nil end
  local r = { it[1] }
  for i = 2, 13 do r[i] = 0 end
  r[14] = it[2]
  return unpack(r, 1, 14)
end
C_Item.GetItemCount = function(id) return items[id] and items[id].have or 0 end
C_Item.RequestLoadItemDataByID = function(id) requested[id] = true end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local Q = ns.QuestieDB
local quests = {
  [10] = { objectives = { { kind = "npc", id = 100 }, { kind = "item", id = 500 }, { kind = "item", id = 501 }, { kind = "item", id = 502 } } },
  [11] = { objectives = { { kind = "item", id = 503 } } },
  [12] = { objectives = { { kind = "item", id = 500 } } },
}
Q.IsReady = function() return true end
Q.Quest = function(id) return quests[id] end
Q.Item = function(id) return items[id] and { name = items[id][1] } end
ns.Prices.Auction = function(id) return id == 500 and 12345 or nil end
assert(H.loadAddon(addons, "MyForeverSuite_AuctionQuestItems"), "module loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.AuctionQuestItems
local I = M.internal
check(I.Category ~= nil and ns.AuctionCategory ~= nil, "auction category made")
local needs = I.Needs()
check(#needs == 1 and needs[1].itemID == 500, "only the tradeable, missing item: Wolf Pelt")
check(needs[1] and needs[1].count == 6, "two quests need 5 + 3 pelts, 2 held: 6 missing")
check(needs[1] and needs[1].note ~= nil, "auction price shown")
check(requested[504] == nil, "items no quest needs aren't asked for")
quests[11] = nil
quests[13] = { objectives = { { kind = "item", id = 504 } } }
log[#log + 1] = { questID = 13, title = "Later" }
objectives[13] = { { text = "Unknown Yet: 0/2", finished = false, numRequired = 2 } }
needs = I.Needs()
check(#needs == 1 and requested[504], "an item the client hasn't loaded yet: asked for, left out")
items[504][2] = 0
needs = I.Needs()
check(#needs == 2 and needs[1].name == "Unknown Yet" and needs[1].count == 2 and needs[1].note == nil, "once loaded: listed, sorted by name, no price")
Q.IsReady = function() return false end
check(#I.Needs() == 0, "QuestieDB not ready: empty")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
