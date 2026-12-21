-- Checks of Waylaid Crates' writ-or-receipt comparison: reputation guesses and learning, Favor
-- learning from a sealed crate handed in, and the gold per reputation each way.
-- Usage: luajit test_waylaidcompare.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local now = 100
GetTime = function() return now end
local clock = 1000000
time = function() return clock end
GetRealmName = function() return "Tester" end
UnitFactionGroup = function() return "Alliance" end
UnitLevel = function() return 60 end
-- Timers run when the test says so.
local pending = {}
C_Timer = { After = function(_, fn) pending[#pending + 1] = fn end,
  NewTimer = function(_, fn) local t = { fn = fn, Cancel = function(self) self.cancelled = true end }
    pending[#pending + 1] = t; return t end }
local function runTimers()
  local list = pending
  pending = {}
  for _, t in ipairs(list) do
    if type(t) == "function" then t() elseif not t.cancelled then t.fn() end
  end
end
FACTION_STANDING_INCREASED = "Reputation with %s increased by %d."
local bag = {}
C_Item = { GetItemCount = function(id) return bag[id] or 0 end, GetItemNameByID = function(id) return "Item " .. id end,
  GetItemInfoInstant = function() return nil end }
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_WaylaidCrates"), "pack loads")
local m = ns.modules.WaylaidCrates
local I = m.internal
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(m, "db", db)
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local n = 0
for _ in pairs(I.writs) do n = n + 1 end
check(n == 150, "150 writs: " .. n)
check(I.WritRepGuess(264011) == 175 and I.WritRepGuess(264100) == 225 and I.WritRepGuess(264160) == 300, "guess by block")
local rep, known = I.WritRep(264012)
check(rep == 175 and known == false, "a guess until learned")
check(I.sealedTier(248765) == "Apprentice" and I.sealedTier(248772) == "Expert" and I.sealedTier(248779) == "Elite", "sealed tiers")
check(I.CrateTier("Waylaid Crate: Expert Ore") == "Expert", "crate tier from its name")
check(I.gainAmount("Reputation with Trade Coalition increased by 188.") == 188, "chat gain parsed")
-- Learning a writ's reputation: hand in its quest, then the rep message.
I.OnQuestTurnedIn(nil, I.writs[264012][2])
now = now + 1
I.OnFactionChange(nil, "Reputation with Trade Coalition increased by 192.")
rep, known = I.WritRep(264012)
check(rep == 192 and known, "learned from the turn-in: " .. tostring(rep))
now = now + 30
I.OnFactionChange(nil, "Reputation with Trade Coalition increased by 999.")
check(I.WritRep(264012) == 192, "a later gain isn't taken for it")
-- Learning Favor: a sealed Expert crate leaves the bags as Favor comes in (in either order).
bag[248767] = 1
I.snapshot()
I.OnCurrency(nil, 3402, 40, 12)
check(I.CrateFavor("Expert") == nil, "not yet: the crate is still in the bags")
bag[248767] = 0
I.OnBags()
check(I.CrateFavor("Expert") == 12, "Expert crates pay 12 Favor: " .. tostring(I.CrateFavor("Expert")))
I.OnCurrency(nil, 3402, 50, 10)
check(I.CrateFavor("Expert") == 12, "Favor with no crate handed in teaches nothing")
-- Receipt use, then the rep message.
bag[262902] = 2
I.snapshot()
bag[262902] = 1
I.OnBags()
I.OnFactionChange(nil, "Reputation with Trade Coalition increased by 55.")
check(I.ReceiptRep() == 55, "receipt reputation learned")
-- Costs, with auction prices: 2 Favor-cost silver... receipt = 15 x favorCost + empty crate.
local prices = { [248549] = 1000, [I.writs[264012][1]] = 9600 }
ns.Prices.Auction = function(id) return prices[id] end
local perRep, total = I.ReceiptCost(200)
check(total == 15 * 200 + 1000 and math.abs(perRep - 4000 / 55) < 0.001, "receipt cost per rep")
check(I.ReceiptCost(nil) == nil, "no Favor cost: unknown")
perRep, total = I.WritCost(264012, 1)
check(perRep == nil, "a writ that isn't listed: no price")
prices[264012] = 2400
perRep, total = I.WritCost(264012, 1)
check(total == 12000 and perRep == 62.5, "writ cost per rep: writ 24s + item 96s for 192 rep")
bag[264012] = 1
perRep, total = I.WritCost(264012, 1)
check(total == 9600 and perRep == 50, "a writ in your bags costs nothing")
bag[I.writs[264012][1]] = 1
perRep, total = I.WritCost(264012, 1)
check(total == 0, "nothing to buy: the item is in your bags too")
bag[264012], bag[I.writs[264012][1]] = nil, nil
ns.Prices.ItemByName = function(name) return ({ Copper = 1, Tin = 2 })[name] end
prices[1], prices[2] = 10, 25
local cost, complete = I.FillCost({ { 20, "Copper" }, { 4, "Tin" } })
check(cost == 100 and complete, "a crate fills with any one bundle: the cheapest: " .. tostring(cost))
cost, complete = I.FillCost({ { 20, "Copper" }, { 1, "Mystery" } })
check(cost == 200 and complete, "a bundle without a price is skipped")
cost, complete = I.FillCost({ { 1, "Mystery" } })
check(cost == 0 and not complete, "no bundle priced")
-- Data from Crate-O-Matic and CommerceAuthority.
local tier = I.WritTier(264100)
check(tier.rep == 225 and tier.level == 20 and tier.gold == 25000, "Expert writ tier")
check(I.WritTier(264160).rep == 300 and I.WritTier(264011).rep == 175, "tier edges")
local favor, silver = I.CrateReward(248682, "Waylaid Crate: Apprentice Herbs")
check(favor == 5 and silver == 250, "Apprentice Herbs: 5 Favor and 2s 50c")
favor = I.CrateReward(248708, "Waylaid Crate: Expert Fabrics")
check(favor == 30, "the data wins over a tier's learned Favor: " .. tostring(favor))
favor = I.CrateReward(248771, "Sealed Crate: Expert Something")
check(favor == 12, "learned tier Favor for a crate the data lacks")
favor, silver = I.CrateReward(999, "Something")
check(favor == nil and silver == 0, "an unknown crate")
local nCrates = 0
for _ in pairs(I.crateData) do nCrates = nCrates + 1 end
check(nCrates == 30 and I.receipt.favor == 15 and I.receipt.rep == 50, "30 crates and the receipt")
-- A crate bought and filled: Apprentice Ore (5 Favor, pays 2s 50c), Copper Ore 20 or Tin Ore 20.
local data = I.crateData[248683]
check(data[3] == "Apprentice Ore" and #data[4] == 2, "crate data has its name and bundles")
prices[248683], prices[2770], prices[2771] = 1000, 50, 30
local per, total, bundle = I.CrateCost(248683)
check(total == 1000 + 600 - 250 and per == 1350 / 5 and bundle[1] == 2771, "crate cost: crate + cheapest fill - silver")
check(I.CrateCost(248682) == nil, "a crate without a price: unknown")
bag[248682] = 1
prices[2447] = 5
check(select(2, I.CrateCost(248682)) == 0, "a crate in your bags: only the fill (1s), less 2s 50c back")
bag[248682], prices[2447] = nil, nil
local best, bestId = I.BestMarketFavorCost()
check(best == 270 and bestId == 248683, "cheapest Favor at auction")
-- The crate tooltip: every fill option, the cheapest, what you have.
bag[2771] = 25
local options, cheapestOption = I.FillOptions(248683, nil)
check(#options == 2 and options[1].count == 20 and options[1].price == 1000 and options[2].price == 600,
  "fill options priced: 20 Copper Ore 10s, 20 Tin Ore 6s")
check(cheapestOption == options[2] and options[2].have == 25 and options[1].have == 0, "the cheapest, and what you have")
local lines = {}
local realAdd = ns.ItemTooltip.AddInfo
ns.ItemTooltip.AddInfo = function(_, label, text) lines[#lines + 1] = label .. " = " .. tostring(text) end
local realIsCrate = I.IsCrate
I.IsCrate = function() return true end
ns.PartOn = function() return true end
rawset(m, "enabled", true)
I.addLines({}, { id = 248683 })
local shown = table.concat(lines, "\n")
check(not shown:find("=    ", 1, true) and #lines <= 6, "tooltip: compact, no empty-label lines:\n" .. shown)
check(shown:find("Favor = 5, ", 1, true) and shown:find(" back", 1, true), "tooltip: Favor and cashback on one line")
check(shown:find("20 x Item 2770", 1, true) and shown:find("|cff1eff0020 x Item 2771|r", 1, true),
  "tooltip: both options, the cheapest in green")
check(shown:find("|cff1eff0025/20|r", 1, true) ~= nil, "tooltip: what you have, on the option's line")
check(shown:find("Cost per Favor", 1, true) and shown:find("the best crate", 1, true),
  "tooltip: per Favor, and it's the best crate:\n" .. shown)
lines = {}
I.addLines({}, { id = 2771 })
check(table.concat(lines):find("Fills Waylaid Crates = Apprentice Ore (20)", 1, true) ~= nil,
  "a material says which crates it fills: " .. table.concat(lines, " | "))
C_QuestLog = C_QuestLog or {}
C_QuestLog.IsQuestFlaggedCompleted = function() return false end
lines = {}
I.addLines({}, { id = 264037 })
local writText = table.concat(lines, " | ")
check(writText:find("Wants = 200 x Item", 1, true) and writText:find("0/200", 1, true),
  "a writ says what it wants and what you have: " .. writText)
-- Auctionator's full scan finishing starts this pack's own search of the Waylaid items.
local busListener
Auctionator = { FullScan = { Events = { ScanComplete = "replicate_scan_complete" } },
  EventBus = { Register = function(_, l, names) busListener = names[1] == "replicate_scan_complete" and l end } }
I.FollowAuctionator()
local afterFn
local realAfter = C_Timer.After
C_Timer.After = function(_, fn) afterFn = fn end
local started = false
local realStart = I.StartScan
I.StartScan = function() started = true end
rawset(I.window, "enabled", true)
AuctionHouseFrame = { IsShown = function() return true end }
check(busListener ~= false and busListener ~= nil, "listens for Auctionator's full scan")
busListener:ReceiveEvent("replicate_scan_complete")
if afterFn then afterFn() end
check(started, "a finished full scan starts the Waylaid search")
I.StartScan, C_Timer.After = realStart, realAfter
ns.ItemTooltip.AddInfo, I.IsCrate = realAdd, realIsCrate
-- Writs that want more than one item.
check(I.writCount[264037] == 200, "Crafted Solid Shot wants 200")
prices[I.writs[264037][1]] = 2
prices[264037] = 100
perRep, total = I.WritCost(264037)
check(total == 500, "writ cost counts its 200: " .. tostring(total))
bag[I.writs[264037][1]] = 150
local _, total2, _, need = I.WritCost(264037)
check(total2 == 200 and need == 50, "only the 50 you lack: " .. tostring(total2))
bag[I.writs[264037][1]] = nil
-- This pack's own prices, when the suite has none.
ns.Prices.Auction = function() return nil end
ns.Prices.Available = function() return false end
check(I.HavePrices() == false, "no prices at all")
I.LearnPrice(2770, 77)
check(I.OwnPrice(2770) == 77 and I.price(2770) == 77 and I.HavePrices(), "own price used")
clock = clock + 8 * 24 * 3600
check(I.OwnPrice(2770) == nil, "a week-old own price is dropped")
I.LearnPrice(2770, nil)
check(m.db.prices["Tester-Alliance"][2770] == nil, "none listed: forgotten")
check(I.ItemByName("Item 2771") == 2771, "a Waylaid item by name")
-- The lists.
ns.Prices.Auction = function(id) return prices[id] end
I.LearnPrice(2770, nil)
C_QuestLog = { IsQuestFlaggedCompleted = function(q) return q == I.writs[264011][2] end }
UnitLevel = function() return 25 end
local writList = I.WritList()
local has11, has140 = false, false
for _, e in ipairs(writList) do
  if e.writ == 264011 then has11 = true end
  if e.writ == 264140 then has140 = true end
end
check(not has11 and not has140, "handed-in and too-high writs are left out")
check(#writList == 150 - 1 - 45, "writ list size: " .. #writList)
check(writList[1].per and (not writList[2].per or writList[1].per <= writList[2].per), "cheapest first")
check(writList[#writList].per == nil, "unpriced last")
local crateList = I.CrateList()
check(#crateList == 30 and crateList[1].item == 248683, "crate list, cheapest Favor first")
check(#crateList[1].search == 3, "a crate row searches the crate and its bundles")
local bestPer, bestName, bestWrit = I.BestBuy()
check(bestPer and bestPer <= writList[1].per and (bestWrit or bestName:find("receipts", 1, true))
  and writList[1].search[1] == writList[1].writ, "best buy: the cheaper of writ and receipt: " .. tostring(bestName))
-- The best buy in each bracket: every writ tier (above your level too), every crate tier.
local tiers = I.BestByTier("writs")
check(#tiers == 3 and tiers[1].tier == "Journeyman" and tiers[3].level == 35, "a line per writ tier, with its level")
check(tiers[1].per and tiers[1].per <= writList[1].per, "a tier's cheapest writ")
local crateTiers = I.BestByTier("crates")
check(#crateTiers == 4 and crateTiers[1].tier == "Apprentice", "a line per crate tier")
check(crateTiers[1].per and crateTiers[1].per <= crateList[1].per, "a crate tier's cheapest Favor")
-- The scan: the Waylaid items, 50 at a time; lowest listings kept, unlisted ones forgotten.
local w = I.window
rawset(w, "enabled", true)
local sent, results, full = {}, {}, true
AuctionHouseFrame = { IsShown = function() return true end }
C_AuctionHouse = {
  MakeItemKey = function(id) return { itemID = id } end,
  SearchForItemKeys = function(keys) sent[#sent + 1] = keys end,
  IsThrottledMessageSystemReady = function() return true end,
  HasFullBrowseResults = function() return full end,
  GetBrowseResults = function() return results end,
}
local relevantItems = I.RelevantItems()
check(#relevantItems > 200, "items to scan: " .. #relevantItems)
I.LearnPrice(relevantItems[2], 999)
I.StartScan()
check(#sent == 1 and #sent[1] == 50, "first batch of 50")
results = { { itemKey = { itemID = relevantItems[1] }, totalQuantity = 3, minPrice = 123 } }
I.OnBrowseUpdated()
check(I.OwnPrice(relevantItems[1]) == 123, "listed price kept")
check(I.OwnPrice(relevantItems[2]) == nil, "not listed: forgotten")
runTimers()
check(#sent == 2, "next batch after a pause")
local batches = math.ceil(#relevantItems / 50)
for _ = 3, batches do
  results = {}
  I.OnBrowseUpdated()
  runTimers()
end
check(#sent == batches and I.Scanning(), "every batch sent: " .. #sent)
results = {}
I.OnBrowseUpdated()
runTimers()
check(not I.Scanning(), "scan done")
I.StartScan()
I.OnOtherSearch()
check(not I.Scanning(), "another search stops it")
results = { { itemKey = { itemID = 248683 }, totalQuantity = 1, minPrice = 4321 } }
I.OnBrowseUpdated()
check(I.OwnPrice(248683) == 4321, "any browse result for a Waylaid item is learned")
-- The panel, against mock frames.
local ok, err = pcall(I.RefreshWindow)
check(ok, "refresh without a panel: " .. tostring(err))
-- Build the panel on mock frames, as if the auction house UI were loaded.
C_AddOns.IsAddOnLoaded = function(name) return name == "Blizzard_AuctionHouseUI" end
AuctionHouseFrame = setmetatable({ IsShown = function() return true end }, { __index = function() return MOCK end })
ok, err = pcall(w.OnEnable, w)
check(ok, "panel built: " .. tostring(err))
ok, err = pcall(I.RefreshWindow)
check(ok, "panel refresh: " .. tostring(err))
m.db.windowTab = "crates"
ok, err = pcall(I.RefreshWindow)
check(ok, "crates tab: " .. tostring(err))
ok, err = pcall(I.ScanChanged, { ids = { 1, 2 }, pos = 2, found = 1 })
check(ok, "scan progress: " .. tostring(err))
ok, err = pcall(I.ScanChanged, { ids = { 1, 2 }, pos = 3, found = 1 }, false)
check(ok, "scan done line: " .. tostring(err))
ok, err = pcall(w.OnDisable, w)
check(ok, "disable: " .. tostring(err))
check(#H.errors == 0, table.concat(H.errors, " | "))
print(("%d checks, %d failed"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
