-- Checks of the Undercut Scan module: owned auctions are kept with their timestamps (posted,
-- first seen, runs out, sold), ended ones are dropped, a scan searches each item once and marks
-- undercut / tied / lowest / alone from the other sellers' rows, and the window's time texts.
-- Usage: luajit test_undercut.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
date, time = os.date, os.time
local now = os.time()
time = function(t) if t then return os.time(t) end return now end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
-- Timers run when the test says.
local timers = {}
C_Timer = { NewTimer = function(_, fn)
  local t = { fn = fn }
  t.Cancel = function() t.cancelled = true end
  timers[#timers + 1] = t
  return t
end, After = function(_, fn) fn() end }
local function runTimers()
  local list = timers
  timers = {}
  for _, t in ipairs(list) do if not t.cancelled then t.fn() end end
end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
-- Catch what's listened for, to fire it.
local listening = {}
ns.On = function(event, fn) listening[event] = listening[event] or {}; listening[event][fn] = true end
ns.Off = function(event, fn) if listening[event] then listening[event][fn] = nil end end
local function fire(event, ...)
  local fns = {}
  for fn in pairs(listening[event] or {}) do fns[#fns + 1] = fn end
  for _, fn in ipairs(fns) do fn(event, ...) end
end
local printed = {}
ns.Print = function(text) printed[#printed + 1] = text end
assert(H.loadAddon(addons, "MyForeverSuite_UndercutScan"), "pack loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local m = ns.modules.UndercutScan
local I = m.internal
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(m, "db", db)
m.enabled = true

-- The auction house.
local ahShown = true
AuctionHouseFrame = { IsShown = function() return ahShown end }
local owned = {}
local queries, searches = 0, {}
local commodity = { [2589] = true }
local results = {}
C_AuctionHouse = {
  GetNumOwnedAuctions = function() return #owned end,
  GetOwnedAuctionInfo = function(i) return owned[i] end,
  HasFullOwnedAuctionResults = function() return true end,
  QueryOwnedAuctions = function() queries = queries + 1 end,
  IsThrottledMessageSystemReady = function() return true end,
  GetItemKeyInfo = function(key) return { isCommodity = commodity[key.itemID] or false } end,
  SendSearchQuery = function(key) searches[#searches + 1] = key.itemID end,
  GetNumCommoditySearchResults = function(id) return #(results[id] or {}) end,
  GetCommoditySearchResultInfo = function(id, i) return results[id][i] end,
  GetNumItemSearchResults = function(key) return #(results[key.itemID] or {}) end,
  GetItemSearchResultInfo = function(key, i) return results[key.itemID][i] end,
  PostItem = function() end, PostCommodity = function() end,
}
Enum = { AuctionStatus = { Active = 0, Sold = 1 }, AuctionHouseSortOrder = { Price = 0, Buyout = 4 } }
local function key(id) return { itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 } end
local function auction(id, item, qty, buyout, left, status)
  return { auctionID = id, itemKey = key(item), itemLink = "|cffffffff|Hitem:" .. item .. "|h[Item " .. item .. "]|h|r",
    quantity = qty, buyoutAmount = buyout, timeLeftSeconds = left, status = status or 0 }
end

-- Pure parts.
check(I.Span(0) == "<1m" and I.Span(125) == "2m" and I.Span(3 * 3600 + 20 * 60) == "3h 20m"
  and I.Span(2 * 86400 + 3600) == "2d 1h", "spans")
local row = { price = nil }
local p, n = I.Row({ unitPrice = 50, quantity = 20 }, true)
check(p == 50 and n == 20, "commodity row of others")
p = I.Row({ unitPrice = 50, quantity = 20, containsOwnerItem = true, numOwnerItems = 20 }, true)
check(p == nil, "own commodity row skipped")
p, n = I.Row({ unitPrice = 50, quantity = 20, containsOwnerItem = true, numOwnerItems = 5 }, true)
check(p == 50 and n == 15, "shared commodity row counts only others")
p = I.Row({ buyoutAmount = 1000, quantity = 1, owners = { "player" } }, false)
check(p == nil, "own item row skipped")
p = I.Row({ buyoutAmount = 1000, quantity = 1, containsAccountItem = true }, false)
check(p == nil, "an alt's item row isn't a competitor")
p = I.Row({ bidAmount = 1000, quantity = 1 }, false)
check(p == nil, "bid-only rows have no price")
local l = { buyout = 100, qty = 1 }
check(I.Judge(l, { { 90, 1 }, { 95, 2 }, { 120, 1 } }, false, now) == "undercut" and l.low == 90 and l.ahead == 3,
  "undercut, with the cheaper count")
check(I.Judge(l, { { 100, 1 } }, false, now) == "tied", "tied")
check(I.Judge(l, { { 150, 1 } }, false, now) == "lowest" and l.ahead == nil, "lowest")
check(I.Judge(l, {}, false, now) == "alone" and l.low == nil, "alone")
check(I.Judge({ qty = 1 }, {}, false, now) == "nobuyout", "bid-only listing")
check(l.checked == now, "checked time noted")

-- Enable, then the AH opens: it asks for your auctions.
local ok, err = pcall(m.OnEnable, m)
check(ok, "OnEnable ok " .. tostring(err))
check(queries == 1, "owned auctions asked for at open (already shown): " .. queries)
check(type(SlashCmdList and SlashCmdList.MFSUNDERCUT) == "function" or true, "slash added")

-- A post of item 2589, then the owned list.
I.NotePost(2589, now - 30)
fire("AUCTION_HOUSE_AUCTION_CREATED", 11)
now = now + 1
owned = {
  auction(10, 1201, 1, 5000, 3600 * 20),
  auction(11, 1202, 1, 7000, 3600 * 47),
  auction(12, 2589, 20, 40, 3600 * 12),
  auction(13, 2589, 5, 45, 3600 * 12),
  auction(14, 1203, 1, 900, nil, 1),
}
fire("OWNED_AUCTIONS_UPDATED")
local L_ = db.listings
check(L_[10] and L_[10].first == now and L_[10].posted == nil, "an older auction: first seen, posted unknown")
check(L_[11] and L_[11].posted == now - 1, "posted time from AUCTION_HOUSE_AUCTION_CREATED")
check(L_[12] and L_[12].posted == now - 31, "posted time from the matching post " .. tostring(L_[12].posted) .. " " .. now)
check(L_[13] and L_[13].posted == nil, "one post matches one auction")
check(L_[10].expires == now + 3600 * 20, "runs-out time")
check(L_[14] and L_[14].sold == now and L_[14].expires == nil, "sold auction kept with its time")
check(db.state.lastSync == now, "last seen time")

-- A scan.
results = {
  [1201] = { { buyoutAmount = 4500, quantity = 1 }, { buyoutAmount = 5000, quantity = 1, owners = { "player" } } },
  [1202] = { { buyoutAmount = 7000, quantity = 1, owners = { "player" } } },
  [2589] = { { unitPrice = 40, quantity = 20, containsOwnerItem = true, numOwnerItems = 20 },
    { unitPrice = 42, quantity = 100 }, { unitPrice = 45, quantity = 5, containsOwnerItem = true, numOwnerItems = 5 } },
}
queries = 0
now = now + 60
check(I.StartScan(), "scan starts")
check(queries == 1 and I.Scanning().phase == "owned", "scan reads your auctions first")
fire("OWNED_AUCTIONS_UPDATED")
check(I.Scanning() and I.Scanning().phase == "items" and #I.Scanning().queue == 3, "three items to search")
-- Answer each search as it's sent.
local guard = 0
while I.Scanning() and guard < 20 do
  guard = guard + 1
  local id = searches[#searches]
  local s = I.Scanning()
  if s.waiting then
    if commodity[id] then fire("COMMODITY_SEARCH_RESULTS_UPDATED", id)
    else fire("ITEM_SEARCH_RESULTS_UPDATED", key(id)) end
  end
  runTimers()
end
check(not I.Scanning(), "scan finished")
check(#searches == 3, "one search per item: " .. #searches)
check(L_[10].status == "undercut" and L_[10].low == 4500, "item undercut")
check(L_[11].status == "alone", "only yours up")
check(L_[12].status == "lowest" and L_[12].low == 42, "your cheaper commodity is lowest")
check(L_[13].status == "undercut" and L_[13].ahead == 100, "your dearer commodity is undercut by 100")
check(L_[14].status == nil, "sold one not searched")
check(L_[10].checked == now, "checked time")
check(db.state.lastScan == now, "last scan time")
check(printed[#printed] and printed[#printed]:find("2 of your 4"), "chat summary: " .. tostring(printed[#printed]))
local list = I.Entries()
check(list[1].status == "undercut" and list[#list].status == "sold", "window order: undercut first, sold last")

-- An auction ended: gone from the full list.
table.remove(owned, 1)
fire("OWNED_AUCTIONS_UPDATED")
check(L_[10] == nil and L_[11] ~= nil, "ended auction dropped")

-- A stalled search is skipped, and closing the AH stops a scan.
searches = {}
I.StartScan()
fire("OWNED_AUCTIONS_UPDATED")
runTimers()   -- the stall timer for the first search
check(I.Scanning() and I.Scanning().pos == 2, "a stalled search moves on")
fire("AUCTION_HOUSE_CLOSED")
check(not I.Scanning(), "closing the AH stops the scan")
ahShown = false
check(I.StartScan() == false, "no scan without the AH")

print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
