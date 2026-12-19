local _, ns = ...
local ipairs, pairs, type, format, floor, tonumber, next = ipairs, pairs, type, string.format, math.floor, tonumber,
next
local GetTime = GetTime
local L = ns.L
local internal = ns.modules.WaylaidCrates.internal
-- Which buys reputation more cheaply: a Craftsman's Writ, or a Forged Delivery Receipt (15
-- Merchant's Favor, earned by filling crates, plus one empty crate, for 50 reputation)? Shown
-- on the writ, receipt and crate tooltips, in gold per reputation, at auction prices.
-- Writ tiers (after the 2026-12-08 hotfix) come from CommerceAuthority, each crate's Favor and
-- hand-in silver from Crate-O-Matic (both MIT: CrateData.lua). What your own turn-ins show is
-- learned, kept for every character, and wins over that data.
local module = ns.modules.WaylaidCrates:NewPart({
key = "compare", name = L.WAYLAIDCRATES_COMPARE, description = L.WAYLAIDCRATES_COMPARE_DESC,
section = L.WAYLAIDCRATES_COMPARE,
}, {
learned = {},
prices = {},
})
local RECEIPT = internal.receipt.item
local EMPTY_CRATE = 248549
local FAVOR = 3402
local RECEIPT_FAVOR, RECEIPT_REP = internal.receipt.favor, internal.receipt.rep
-- Sealed crates, by tier: 248765-248769 Apprentice, Journeyman, Expert, Artisan, Elite; the
-- same again at 248770 and 248775 (better quality).
local TIERS = { "Apprentice", "Journeyman", "Expert", "Artisan", "Elite" }
local function sealedTier(id)
if type(id) ~= "number" or id < 248765 or id > 248779 then
return nil
end
return TIERS[(id - 248765) % 5 + 1]
end
internal.sealedTier = sealedTier
-- A writ's tier: { rep, level, gold (the most it pays), name }.
function internal.WritTier(writ)
for _, tier in ipairs(internal.writTiers) do
if writ <= tier.last then
return tier
end
end
return internal.writTiers[#internal.writTiers]
end
function internal.WritRepGuess(writ)
return internal.WritTier(writ).rep
end
local function learned()
local db = module.module.db.learned
db.writRep = db.writRep or {}
db.favor = db.favor or {}
return db
end
internal.learned = learned
-- A writ's reputation: and whether your own turn-in showed it (true) or it's the tier's (false).
function internal.WritRep(writ)
local known = learned().writRep[writ]
if known then
return known, true
end
return internal.WritRepGuess(writ), false
end
function internal.ReceiptRep()
return learned().receiptRep or RECEIPT_REP
end
-- The Favor a crate of a tier pays, learned from your own turn-ins.
function internal.CrateFavor(tier)
return tier and learned().favor[tier] or nil
end
-- A Waylaid Crate's Favor and hand-in silver: from the data, or for a crate it lacks, what its
-- tier taught you (a tier's gathering and crafted crates pay differently, so the data wins).
function internal.CrateReward(id, name)
local data = id and internal.crateData[id]
if data then
return data[1], data[2]
end
return internal.CrateFavor(internal.CrateTier(name)), 0
end
-- "Waylaid Crate: Expert Ore" -> "Expert".
function internal.CrateTier(name)
if not ns.IsText(name) then
return nil
end
for _, tier in ipairs(TIERS) do
if name:find(tier, 1, true) then
return tier
end
end
end

-- Prices: the suite's (Auctionator, or the auction prices Item Tooltips keeps), else what this
-- pack's own scan saw, per realm and faction, for a week.
local OWN_AGE = 7 * 24 * 3600
local function house()
local db = module.module.db.prices
local realm, side = _G.GetRealmName(), _G.UnitFactionGroup("player")
local key = (ns.IsText(realm) and realm or "?") .. "-" .. (ns.IsText(side) and side or "?")
db[key] = db[key] or {}
return db[key]
end
function internal.OwnPrice(item)
local entry = house()[item]
if type(entry) == "table" and ns.IsNumber(entry[1]) and _G.time() - (entry[2] or 0) < OWN_AGE then
return entry[1]
end
end
-- Remember an item's lowest listing (nil: none listed).
function internal.LearnPrice(item, copper)
house()[item] = copper and { copper, _G.time() } or nil
end
function internal.HavePrices()
return ns.Prices.Available() or next(house()) ~= nil
end
-- This pack's own search, in the last hour (after Auctionator's full scan), wins over the rest.
local FRESH = 3600
local function price(item)
if not item then
return nil
end
local entry = house()[item]
if type(entry) == "table" and ns.IsNumber(entry[1]) and _G.time() - (entry[2] or 0) < FRESH then
return entry[1]
end
return ns.Prices.Auction(item) or internal.OwnPrice(item)
end
internal.price = price
-- Every item the Waylaid lists price: writ items, crates, what fills them, the empty crate.
local relevant, relevantSet
function internal.RelevantItems()
if not relevant then
relevant, relevantSet = {}, {}
local function add(id)
if id and not relevantSet[id] then
relevantSet[id] = true
relevant[#relevant + 1] = id
end
end
add(EMPTY_CRATE)
for writ, entry in pairs(internal.writs) do
add(writ)
add(entry[1])
end
for id, data in pairs(internal.crateData) do
add(id)
for _, bundle in ipairs(data[4] or {}) do
add(bundle[1])
end
end
table.sort(relevant)
end
return relevant, relevantSet
end
-- An item by its name: the suite's lookup, else one of the Waylaid items.
function internal.ItemByName(name)
local id = ns.Prices.ItemByName(name)
if id then
return id
end
for _, item in ipairs((internal.RelevantItems())) do
if _G.C_Item.GetItemNameByID(item) == name then
return item
end
end
end
-- How many of an item your bags and bank hold.
local function have(item)
return item and (_G.C_Item.GetItemCount(item, true) or 0) or 0
end
internal.have = have
-- What buying `count` of an item costs, less what you already have: nil while you'd need to buy
-- some and it has no price.
local function buyCost(item, count)
local need = math.max(0, count - have(item))
if need == 0 then
return 0, 0
end
local each = price(item)
return each and each * need or nil, need
end
internal.buyCost = buyCost
-- What filling a crate costs at auction. Its tooltip lists the bundles that fill it, any one of
-- them: the cheapest to buy (what you already have costs nothing), and whether any could be
-- priced (by name, or by item id).
local function cheapest(bundles, byId)
local best, which
for _, bundle in ipairs(bundles) do
local count = byId and bundle[2] or bundle[1]
local item = byId and bundle[1] or internal.ItemByName(bundle[2])
local cost = item and buyCost(item, count)
if cost and (not best or cost < best) then
best, which = cost, bundle
end
end
return best or 0, best ~= nil, which
end
function internal.FillCost(bundles)
return cheapest(bundles, false)
end
-- A crate bought at auction (free when one is in your bags) and filled with its cheapest bundle
-- (less what you have), less the silver it pays: copper per Favor, the total, and the bundle; nil
-- while a price is missing.
function internal.CrateCost(id)
local data = internal.crateData[id]
local crate = data and (have(id) > 0 and 0 or price(id))
if not crate then
return nil
end
local fill, priced, bundle = cheapest(data[4] or {}, true)
if not priced then
return nil
end
local total = math.max(0, crate + fill - (data[2] or 0))
return total / data[1], total, bundle
end
-- The cheapest crate at auction for Favor: copper per Favor and its item.
function internal.BestMarketFavorCost()
local best, bestId
for id in pairs(internal.crateData) do
local each = internal.CrateCost(id)
if each and (not best or each < best) then
best, bestId = each, id
end
end
return best, bestId
end
-- Cached a little: it reads every crate's tooltip.
local bestCache, bestAt
local function crateName(id)
local name = id and _G.C_Item.GetItemNameByID(id)
local data = id and internal.crateData[id]
return ns.IsText(name) and name or data and data[3] or nil
end
internal.crateName = crateName
-- The cheapest gold per Favor: a crate in your bags (filled at auction prices), or one bought at
-- auction and filled.
function internal.BestFavorCost()
if bestAt and GetTime() - bestAt < 20 then
return bestCache and bestCache.cost, bestCache and bestCache.name
end
bestAt, bestCache = GetTime(), nil
local market, marketId = internal.BestMarketFavorCost()
if market then
bestCache = { cost = market, name = crateName(marketId) }
end
local T = _G.C_TooltipInfo
if not (T and T.GetBagItem and ns.Bags) then
return bestCache and bestCache.cost, bestCache and bestCache.name
end
ns.Bags.Each(function(bag, slot, info)
local id = info and info.itemID
local name = id and _G.C_Item.GetItemNameByID(id)
local favor, silver = internal.CrateReward(id, name)
if favor and favor > 0 then
local data = T.GetBagItem(bag, slot)
local bundles = data and internal.Bundles(data)
if bundles and #bundles > 0 then
local cost, complete = internal.FillCost(bundles)
if complete then
local each = math.max(0, cost - (silver or 0)) / favor
if not bestCache or each < bestCache.cost then
bestCache = { cost = each, name = name }
end
end
end
end
end, true)
return bestCache and bestCache.cost, bestCache and bestCache.name
end
-- A receipt's reputation cost: copper per reputation, or nil while a price or the Favor isn't
-- known; with what it's made of.
function internal.ReceiptCost(favorCost)
local empty = price(EMPTY_CRATE)
if not (favorCost and empty) then
return nil
end
local cost = favorCost * RECEIPT_FAVOR + empty
return cost / internal.ReceiptRep(), cost
end
-- A writ's reputation cost: what doing it now costs at auction prices, per reputation. That's the
-- writ itself (free when one is in your bags) and the items it wants that you don't have yet;
-- nil while something you'd have to buy has no listing. Also the total, the writ's price (0: you
-- have one) and how many of the items you'd buy.
function internal.WritCost(writ, count)
local entry = internal.writs[writ]
if not entry then
return nil
end
count = count or internal.writCount[writ] or 1
local writPrice = have(writ) > 0 and 0 or price(writ)
local items, need = buyCost(entry[1], count)
if not (writPrice and items) then
return nil, nil, writPrice, need
end
local total = writPrice + items
return total / internal.WritRep(writ), total, writPrice, need
end

-- Tooltip lines.
local function coins(copper)
return ns.Money(floor(copper + 0.5))
end
-- The tooltip helper knows gray, white and gold by name; green and red go as colors.
local GRAY, GREEN, RED, GOLD = "gray", { 0.25, 1, 0.25 }, { 1, 0.35, 0.35 }, "gold"
local function align()
return ns.Prices.Inline() and "inline" or "right"
end
local function writCount(entry, writ)
local get = _G.C_QuestLog and _G.C_QuestLog.GetQuestObjectives
local name = _G.C_Item.GetItemNameByID(entry[1])
for _, objective in ipairs(get and get(entry[2]) or {}) do
if ns.IsText(objective.text) and ns.IsText(name) and objective.text:find(name, 1, true)
and ns.IsNumber(objective.numRequired) then
return objective.numRequired
end
end
return internal.writCount[writ] or 1
end
internal.writCountOf = writCount
local function verdict(tooltip, mine, other, otherName)
if not (mine and other) then
return
end
local better = mine <= other
ns.ItemTooltip.AddInfo(tooltip, otherName, format("%s  %s", coins(other),
better and L.WAYLAIDCRATES_DEARER or L.WAYLAIDCRATES_CHEAPER), align(), better and RED or GREEN)
end
local function onWrit(tooltip, writ)
local entry = internal.writs[writ]
local rep = internal.WritRep(writ)
local tier = internal.WritTier(writ)
local done = _G.C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(entry[2])
if ns.IsTrue(done) then
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_REP, L.WAYLAIDCRATES_DONE_ALREADY, align(), GRAY)
return
end
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_REP, format(L.WAYLAIDCRATES_WRIT_REP, rep, coins(tier.gold)),
align(), "white")
local level = UnitLevel("player")
if ns.IsNumber(level) and level < tier.level then
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_NEEDS_LABEL, format(L.WAYLAIDCRATES_NEEDS_LEVEL, tier.level), align(), RED)
end
local count = writCount(entry, writ)
local wanted = _G.C_Item.GetItemNameByID(entry[1])
local got = have(entry[1])
local each = price(entry[1])
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_WANTS, format(L.WAYLAIDCRATES_OPTION, count,
ns.IsText(wanted) and wanted or ("item:" .. entry[1])), align(), "white")
ns.ItemTooltip.AddInfo(tooltip, "   ", format(L.WAYLAIDCRATES_HAVE, got, count)
.. (each and ("  " .. format(L.WAYLAIDCRATES_EACH, coins(each))) or ""), align(), got >= count and GREEN or GRAY)
local perRep, _, writPrice = internal.WritCost(writ, count)
local writText = have(writ) > 0 and L.WAYLAIDCRATES_IN_BAGS or writPrice and coins(writPrice)
or L.WAYLAIDCRATES_NOT_LISTED
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_WRIT_PRICE, writText, align(), writPrice and "white" or GRAY)
if not perRep then
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_PER_REP, L.WAYLAIDCRATES_NO_PRICE, align(), GRAY)
return
end
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_PER_REP, coins(perRep), align(), "white")
local receipt = internal.ReceiptCost((internal.BestFavorCost()))
verdict(tooltip, perRep, receipt, L.WAYLAIDCRATES_BY_RECEIPT)
end
local function onReceipt(tooltip)
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_RECEIPT_MAKES, format(L.WAYLAIDCRATES_RECEIPT_RULE, RECEIPT_FAVOR,
internal.ReceiptRep()), align(), "white")
local favorCost, from = internal.BestFavorCost()
if not favorCost then
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_PER_REP, L.WAYLAIDCRATES_NO_FAVOR, align(), GRAY)
return
end
local perRep = internal.ReceiptCost(favorCost)
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_FAVOR_COST, format("%s  |cff999999(%s)|r", coins(favorCost),
from or "?"), align(), "white")
if perRep then
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_PER_REP, coins(perRep), align(), "white")
else
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_PER_REP, L.WAYLAIDCRATES_NO_PRICE, align(), GRAY)
end
local C = _G.C_CurrencyInfo
local info = C and C.GetCurrencyInfo and C.GetCurrencyInfo(FAVOR)
if type(info) == "table" and ns.IsNumber(info.quantity) then
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_CAN_BUY, tostring(floor(info.quantity / RECEIPT_FAVOR)),
align(), "white")
end
end
-- What fills a crate, any one of them: { item, count, name, price (all of it), have }. From the
-- data by item id, named from the crate's own tooltip where the item isn't cached yet.
function internal.FillOptions(id, data)
local fromTip = data and internal.Bundles(data) or {}
local known = id and internal.crateData[id]
local list = {}
if known then
for i, bundle in ipairs(known[4] or {}) do
local item, count = bundle[1], bundle[2]
local name = _G.C_Item.GetItemNameByID(item)
if not ns.IsText(name) then
local tip = fromTip[i]
name = tip and tip[1] == count and tip[2] or ("item:" .. item)
end
list[#list + 1] = { item = item, count = count, name = name }
end
else
for _, bundle in ipairs(fromTip) do
list[#list + 1] = { item = internal.ItemByName(bundle[2]), count = bundle[1], name = bundle[2] }
end
end
local best
for _, option in ipairs(list) do
local each = price(option.item)
option.each = each
option.price = each and each * option.count or nil
option.have = option.item and have(option.item) or 0
option.buy = option.item and buyCost(option.item, option.count) or nil
if option.buy and (not best or option.buy < best.buy) then
best = option
end
end
return list, best
end
-- The crate's tooltip, laid out like WaylaidCost's: Favor and cashback, every way to fill it with
-- the cheapest in green and what you have, then what a Favor costs, against the best crate and
-- against buying the reputation with a Forged Delivery Receipt.
local function onCrate(tooltip, data, name, id)
local favor, silver = internal.CrateReward(id, name)
local options, best = internal.FillOptions(id, data)
local add, side = ns.ItemTooltip.AddInfo, align()
add(tooltip, L.WAYLAIDCRATES_FAVOR, favor and tostring(favor) or L.WAYLAIDCRATES_FAVOR_UNKNOWN, side,
favor and GOLD or GRAY)
if silver and silver > 0 then
add(tooltip, L.WAYLAIDCRATES_CASHBACK, coins(silver), side, GREEN)
end
if #options > 0 then
add(tooltip, L.WAYLAIDCRATES_FILL_ANY, "", side, GRAY)
end
for _, option in ipairs(options) do
local label = format(L.WAYLAIDCRATES_OPTION, option.count, option.name)
if option == best then
label = "|cff1eff00" .. label .. "|r"
end
add(tooltip, label, option.price and coins(option.price) or L.WAYLAIDCRATES_NO_PRICE_SHORT, side,
option.price and "white" or GRAY)
local haveText = format(L.WAYLAIDCRATES_HAVE, option.have, option.count)
if option.each then
haveText = haveText .. "  " .. format(L.WAYLAIDCRATES_EACH, coins(option.each))
end
add(tooltip, "   ", haveText, side, option.have >= option.count and GREEN or GRAY)
end
if not (favor and favor > 0 and best) then
return
end
local net = math.max(0, best.buy - (silver or 0))
local perFavor = net / favor
add(tooltip, L.WAYLAIDCRATES_FILL_NET, coins(net), side, "white")
add(tooltip, L.WAYLAIDCRATES_FAVOR_COST, coins(perFavor), side, "white")
local bestCost, bestName = internal.BestMarketFavorCost()
if bestCost and bestName and bestName ~= id then
local cheaper = perFavor <= bestCost
add(tooltip, L.WAYLAIDCRATES_BEST_CRATE, format("%s  %s", coins(bestCost), crateName(bestName) or "?"), side,
cheaper and GREEN or RED)
elseif bestName == id then
add(tooltip, L.WAYLAIDCRATES_BEST_CRATE, L.WAYLAIDCRATES_THIS_ONE, side, GREEN)
end
local perRep = internal.ReceiptCost(perFavor)
if perRep then
add(tooltip, L.WAYLAIDCRATES_RECEIPT_REP, format(L.WAYLAIDCRATES_RECEIPT_REP_TEXT, coins(perRep), RECEIPT_FAVOR,
internal.ReceiptRep()), side, "white")
end
end
-- On a material: the crates it fills.
local usedIn
local function onMaterial(tooltip, id)
if not usedIn then
usedIn = {}
for _, data in pairs(internal.crateData) do
for _, bundle in ipairs(data[4] or {}) do
local list = usedIn[bundle[1]] or {}
usedIn[bundle[1]] = list
list[#list + 1] = format("%s (%d)", data[3], bundle[2])
end
end
for _, list in pairs(usedIn) do
table.sort(list)
end
end
local list = usedIn[id]
-- Item Uses names the crates already (its "Fills" line): not twice.
local uses = ns.modules.ItemUses
if uses and uses.enabled and uses.db and uses.db.waylaid ~= false and not uses.db.paused then
return
end
if list then
ns.ItemTooltip.AddInfo(tooltip, L.WAYLAIDCRATES_FILLS, table.concat(list, ", "), align(), GOLD)
end
end
internal.onMaterial = onMaterial
local function addLines(tooltip, data)
if not (module.module.enabled and ns.PartOn(module.module, "compare")) then
return
end
local id = ns.ItemTooltip.ItemID(data)
if not id then
return
end
local name = _G.C_Item.GetItemNameByID(id)
if (internal.crateData[id] or ns.IsText(name) and name:find(":", 1, true)) and internal.IsCrate(data) then
onCrate(tooltip, data, name, id)
return
end
if internal.writs[id] then
onWrit(tooltip, id)
return
end
onMaterial(tooltip, id)
if id == RECEIPT and internal.HavePrices() then
onReceipt(tooltip)
end
end
internal.addLines = addLines

-- Learning. A reputation gain right after you hand in a writ (or use a receipt) is what it gives;
-- Favor gained as a sealed crate leaves your bags is what that crate's tier pays.
local questOf = {}
for writ, entry in pairs(internal.writs) do
questOf[entry[2]] = writ
end
local pendingWrit, pendingReceipt
local GAIN
local function gainAmount(message)
if not GAIN then
local text = _G.FACTION_STANDING_INCREASED
if not ns.IsText(text) then
text = "Reputation with %s increased by %d."
end
text = text:gsub("([%%%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
GAIN = "^" .. text:gsub("%%%%s", ".+"):gsub("%%%%d", "(%%d+)") .. "$"
end
return tonumber(message:match(GAIN))
end
internal.gainAmount = gainAmount
function internal.OnQuestTurnedIn(_, questID)
local writ = questOf[questID]
if writ then
pendingWrit = { writ = writ, at = GetTime() }
end
end
function internal.OnFactionChange(_, message)
if not ns.IsText(message) then
return
end
local amount = gainAmount(message)
if not amount then
return
end
local now = GetTime()
if pendingWrit and now - pendingWrit.at < 5 then
learned().writRep[pendingWrit.writ] = amount
pendingWrit = nil
elseif pendingReceipt and now - pendingReceipt < 5 then
learned().receiptRep = amount
pendingReceipt = nil
end
end
local counts = {}
local function count(id)
return _G.C_Item.GetItemCount(id) or 0
end
local function snapshot()
counts[RECEIPT] = count(RECEIPT)
for id = 248765, 248779 do
counts[id] = count(id)
end
end
internal.snapshot = snapshot
-- Favor gained: the sealed crate that left your bags (now or at the next bag update) earned it.
local pendingFavor
local function matchFavor()
if not pendingFavor or GetTime() - pendingFavor.at > 5 then
pendingFavor = nil
end
for id = 248765, 248779 do
local now = count(id)
if pendingFavor and counts[id] and now < counts[id] then
learned().favor[sealedTier(id)] = pendingFavor.change
pendingFavor, bestAt = nil, nil
end
counts[id] = now
end
end
function internal.OnBags()
local receipts = count(RECEIPT)
if counts[RECEIPT] and receipts < counts[RECEIPT] then
pendingReceipt = GetTime()
end
counts[RECEIPT] = receipts
matchFavor()
end
function internal.OnCurrency(_, currency, _, change)
if currency ~= FAVOR or not (ns.IsNumber(change) and change > 0) then
return
end
pendingFavor = { change = change, at = GetTime() }
matchFavor()
end
function module:OnEnable()
snapshot()
self:On("QUEST_TURNED_IN", internal.OnQuestTurnedIn)
self:On("CHAT_MSG_COMBAT_FACTION_CHANGE", internal.OnFactionChange)
self:On("BAG_UPDATE_DELAYED", internal.OnBags)
self:On("CURRENCY_DISPLAY_UPDATE", internal.OnCurrency)
ns.ItemTooltip.OnPrices(addLines, module)
end
