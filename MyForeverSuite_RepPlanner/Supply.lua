local _, ns = ...
-- The supply factions (Azeroth Commerce Authority, Durotar Supply and Logistics), raised by
-- Craftsman's Writs and by Forged Delivery Receipts bought with Merchant's Favor from Waylaid
-- Crates: what you hold now and what each way costs, from the Waylaid Crates module's live data
-- and your auction prices. Also the names of the new factions, for ones you haven't met yet.
local _G, pairs, format, floor, max = _G, pairs, string.format, math.floor, math.max
local L = ns.L
local internal = ns.modules.RepPlanner.internal

internal.NAMES = {
[2586] = "Azeroth Commerce Authority",
[2587] = "Durotar Supply and Logistics",
[2740] = "Kirin Tor",
[2747] = "Barkskin Burrow",
[2758] = "Nightclaw Druids",
[2765] = "Guardians of Hyjal",
[2778] = "Windshapers",
[2779] = "High Order",
[2782] = "Bolder'ok Clan",
[2787] = "Earthen Ring",
[2798] = "Darkspear Raiders",
[2799] = "Theramore Expeditionary Force",
[2819] = "The Watchers",
[2826] = "Brotherhood of the Horse",
[2827] = "Powderfuse",
}
internal.SUPPLY = { [2586] = true, [2587] = true }
local FAVOR = 3402
local function money(copper)
return ns.Money(floor(copper + 0.5))
end
local function itemName(id)
local name = _G.C_Item.GetItemNameByID(id)
return ns.IsText(name, true) and name or ("item:" .. id)
end
local function count(id)
return _G.C_Item.GetItemCount(id, true) or 0
end
local function done(quest)
local check = _G.C_QuestLog and _G.C_QuestLog.IsQuestFlaggedCompleted
return check and ns.IsTrue(check(quest)) or false
end
-- Writs: still open to you (and their reputation), in your bags, handed in, and the cheapest by
-- auction price per reputation.
function internal.WritSummary(wi, level)
local out = { open = 0, openRep = 0, bags = 0, bagsRep = 0, done = 0, later = 0 }
for writ, entry in pairs(wi.writs) do
if done(entry[2]) then
out.done = out.done + 1
else
local rep = wi.WritRep(writ)
if level >= wi.WritTier(writ).level then
out.open = out.open + 1
out.openRep = out.openRep + rep
local perRep = wi.WritCost(writ)
if perRep and (not out.cheapest or perRep < out.cheapest) then
out.cheapest, out.cheapestWrit = perRep, writ
end
else
out.later = out.later + 1
end
if count(writ) > 0 then
out.bags = out.bags + 1
out.bagsRep = out.bagsRep + rep
end
end
end
return out
end
function internal.SupplyLines(info, add)
if not internal.SUPPLY[info.id] then
return
end
local C = internal.COLORS
add(L.REPPLANNER_HEAD_SUPPLY, nil, 0, nil, "GameFontNormalLarge")
local waylaid = ns.modules.WaylaidCrates
local wi = waylaid and waylaid.enabled and waylaid.internal
if not (wi and wi.writs and wi.WritRep and wi.ReceiptRep) then
add(L.REPPLANNER_SUPPLY_NEEDS_WAYLAID, C.GRAY, 8)
return
end
local toNext = internal.Distance(info)
local nextName = internal.standingName(info.reaction + 1)
-- Favor and receipts.
local currency = _G.C_CurrencyInfo and _G.C_CurrencyInfo.GetCurrencyInfo
local favorInfo = currency and currency(FAVOR)
local favor = type(favorInfo) == "table" and ns.IsNumber(favorInfo.quantity) and favorInfo.quantity or 0
local perReceipt, receiptRep = wi.receipt.favor, wi.ReceiptRep()
local receipts = floor(favor / perReceipt) + count(wi.receipt.item)
add(format(L.REPPLANNER_SUPPLY_FAVOR, favor, receipts, receipts * receiptRep), C.WHITE, 8)
if info.reaction < (wi.receipt.standing or 5) then
add(format(L.REPPLANNER_SUPPLY_RECEIPT_LOCKED, internal.standingName(wi.receipt.standing or 5)), C.GRAY, 8)
end
local favorCost, from = wi.BestFavorCost()
local receiptPerRep = favorCost and wi.ReceiptCost(favorCost)
if receiptPerRep then
add(format(L.REPPLANNER_SUPPLY_RECEIPT_COST, money(receiptPerRep), from or "?",
money(receiptPerRep * max(0, toNext - receipts * receiptRep)), nextName), C.GOLD, 8)
else
add(L.REPPLANNER_SUPPLY_RECEIPT_NO_PRICE, C.GRAY, 8)
end
-- Writs.
local level = _G.UnitLevel("player") or 1
local writs = internal.WritSummary(wi, level)
add(format(L.REPPLANNER_SUPPLY_WRITS, writs.open, ns.Text.Number(writs.openRep), writs.done), C.WHITE, 8)
if writs.later > 0 then
add(format(L.REPPLANNER_SUPPLY_WRITS_LATER, writs.later), C.GRAY, 8)
end
if writs.bags > 0 then
add(format(L.REPPLANNER_SUPPLY_WRITS_BAGS, writs.bags, ns.Text.Number(writs.bagsRep)), C.GREEN, 8)
end
if writs.cheapest then
add(format(L.REPPLANNER_SUPPLY_CHEAPEST_WRIT, money(writs.cheapest), itemName(writs.cheapestWrit)), C.GOLD, 8)
end
if writs.cheapest and receiptPerRep then
add(writs.cheapest <= receiptPerRep and L.REPPLANNER_SUPPLY_WRIT_WINS or L.REPPLANNER_SUPPLY_RECEIPT_WINS,
C.GREEN, 8)
end
end
