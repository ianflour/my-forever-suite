-- Checks of the Darkmoon Decks module: the cheaper of deck or missing cards, cards and decks you or your alts
-- have, unknown prices, and the shopping list.
-- Usage: luajit test_darkmoondecks.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
Syndicator = false
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_DarkmoonDecks"), "pack loads")
local m = ns.modules.DarkmoonDecks
local I = m.internal
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(m, "db", db)

local prices = {}
ns.Prices.Auction = function(id) return prices[id] end
local entry = { trinket = 1, decks = { 10, 11 }, cards = { 21, 22, 23, 24, 25, 26, 27, 28 } }
local owned = {}
local function holder(id) return owned[id] end

for _, c in ipairs(entry.cards) do prices[c] = 1000 end
prices[10], prices[11] = 9000, 7000
local r = I.Cost(entry, holder)
check(r.how == "deck" and r.cost == 7000 and r.deckID == 11, "cheaper deck of the two beats 8 cards: " .. tostring(r.cost))

owned[21], owned[22], owned[23] = "mine", "Ford-Fast", "mine"
r = I.Cost(entry, holder)
check(r.how == "cards" and r.cost == 5000 and r.owned == 3 and #r.missing == 5, "owned cards are free: " .. tostring(r.cost))

prices[28] = nil
r = I.Cost(entry, holder)
check(r.how == "deck" and r.unknown == 1, "a missing card without a price: the deck")
prices[10], prices[11] = nil, nil
r = I.Cost(entry, holder)
check(r.cost == nil, "no deck price and an unknown card: no cost")

owned[11] = "Ford-Bronco"
r = I.Cost(entry, holder)
check(r.how == "have" and r.cost == 0 and r.holder == "Ford-Bronco", "an alt's deck costs nothing")
check(I.Note(r):find("Ford-Bronco", 1, true), "note names who has the deck")
owned[11] = nil
prices[28] = 1000
r = I.Cost(entry, holder)
check(I.Note(r):find("3/8", 1, true) and I.Note(r):find("Deck ?", 1, true), "note: cards and no deck price: " .. I.Note(r))

check(#I.DECKS == 4, "four trinkets")
for _, d in ipairs(I.DECKS) do
  check(#d.cards == 8 and #d.decks == 2, "8 cards and 2 decks for " .. d.trinket)
end

-- Shopping list: the missing cards.
local made
Auctionator = { API = { v1 = {
  ConvertToSearchString = function(_, t) return t.searchString end,
  CreateShoppingList = function(_, name, terms) made = { name = name, terms = terms } end,
} } }
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(id) return "Item" .. id end
C_Item.GetItemCount = function(id) return 0 end
local d = I.DECKS[1]
for _, c in ipairs(d.cards) do prices[c] = 500 end
prices[d.decks[1]], prices[d.decks[2]] = 100000, nil
check(I.Shop(d) and made and #made.terms == 8 and made.name == "Darkmoon Decks - MFS", "shopping list of 8 cards")
prices[d.decks[1]] = 3000
check(I.Shop(d) and #made.terms == 1 and made.terms[1] == "Item" .. d.decks[1], "shopping list: the cheaper deck")

print(checks .. " checks, " .. fails .. " failed")
os.exit(fails == 0 and 0 or 1)
