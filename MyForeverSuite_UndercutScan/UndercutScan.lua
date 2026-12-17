local _, ns = ...
local _G, pairs, ipairs, type = _G, pairs, ipairs, type
local time, format, sort, max, tremove = time, string.format, table.sort, math.max, table.remove
local L = ns.L
-- Undercut Scan: your auctions, kept per character with when you posted each one, when it runs
-- out and when it was last checked. A scan searches the auction house for each item you have up
-- (one search per item, cheapest first) and marks the auctions someone else now sells for less.
local module = ns.NewModule("UndercutScan", L.UNDERCUTSCAN_DESC, {
enabled = false,
chat = true,
autoScan = false,
openWithAH = false,
-- Per character: auction id -> what's known of it (see Sync).
listings = {},
-- Per character: lastSync, lastScan.
state = {},
layout = {},
})
module.title = L.UNDERCUTSCAN_TITLE
-- Loaded only at the auction house, or by /undercut: see Packs.lua.
module.loadWhen = "auction"
module.loadSlash = { "MFSUNDERCUT", "/undercut", "UNDERCUTSCAN_SLASH_HELP" }
module.category = "items"
module.added = "1.12.0"
module.perCharacter = { listings = true, state = true }
module.options = {
{ key = "autoScan", name = L.UNDERCUTSCAN_AUTOSCAN, description = L.UNDERCUTSCAN_AUTOSCAN_DESC },
{ key = "openWithAH", name = L.UNDERCUTSCAN_OPEN_WITH_AH, description = L.UNDERCUTSCAN_OPEN_WITH_AH_DESC },
{ key = "chat", name = L.UNDERCUTSCAN_CHAT, description = L.UNDERCUTSCAN_CHAT_DESC },
}
module.internal = {}
local internal = module.internal
function module:IsAvailable()
local A = _G.C_AuctionHouse
return A and A.GetNumOwnedAuctions and A.GetOwnedAuctionInfo and A.SendSearchQuery and true or false
end

local STALL, GAP, STALLS, POST_MATCH = 10, 0.2, 3, 600
local THROTTLE = "AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
-- Enum.AuctionHouseSortOrder: Price (commodities), Buyout (items).
local PRICE, BUYOUT = 0, 4
do
local order = _G.Enum and _G.Enum.AuctionHouseSortOrder
if type(order) == "table" then
PRICE, BUYOUT = order.Price or PRICE, order.Buyout or BUYOUT
end
end

local function keyText(itemID, level, suffix, pet)
return format("%d:%d:%d:%d", itemID or 0, level or 0, suffix or 0, pet or 0)
end
internal.KeyText = keyText
local function soldStatus()
local status = _G.Enum and _G.Enum.AuctionStatus
return type(status) == "table" and status.Sold or 1
end

-- When each auction was posted: AUCTION_HOUSE_AUCTION_CREATED names it, and a post of an item
-- not named that way is matched to the next new auction of that item.
local createdAt, posts = {}, {}
local function itemOfLocation(location)
local C = _G.C_Item
local ok, id = false, nil
if C and C.GetItemID and location then
ok, id = pcall(C.GetItemID, location)
end
return ok and ns.IsNumber(id) and id or nil
end
local function notePost(location)
posts[#posts + 1] = { item = itemOfLocation(location), at = time() }
end
local function claimPost(itemID, now)
for i = #posts, 1, -1 do
if now - posts[i].at > POST_MATCH then
tremove(posts, i)
end
end
for i, post in ipairs(posts) do
if post.item == itemID or post.item == nil then
tremove(posts, i)
return post.at
end
end
end
internal.ClaimPost = claimPost
internal.NotePost = function(itemID, at)
posts[#posts + 1] = { item = itemID, at = at or time() }
end

-- Your listings from the owned-auctions list. Ones gone from a full list have ended (bought
-- and collected, expired or cancelled) and are dropped.
local changedFns = {}
function internal.OnChanged(fn)
changedFns[#changedFns + 1] = fn
end
local function changed()
for _, fn in ipairs(changedFns) do
fn()
end
end
internal.Changed = changed
function internal.Sync()
local A = _G.C_AuctionHouse
if not (A and A.GetNumOwnedAuctions and A.GetOwnedAuctionInfo) then
return
end
local now = time()
local listings = module.db.listings
local seen, sold = {}, soldStatus()
for index = 1, A.GetNumOwnedAuctions() or 0 do
local info = A.GetOwnedAuctionInfo(index)
local id = type(info) == "table" and info.auctionID
local key = id and info.itemKey
if ns.IsNumber(id) and type(key) == "table" and ns.IsNumber(key.itemID) then
seen[id] = true
local l = listings[id]
if not l then
l = { first = now, posted = createdAt[id] or claimPost(key.itemID, now) }
listings[id] = l
elseif not l.posted and createdAt[id] then
l.posted = createdAt[id]
end
l.item, l.level, l.suffix, l.pet = key.itemID, key.itemLevel or 0, key.itemSuffix or 0,
key.battlePetSpeciesID or 0
l.link = ns.IsText(info.itemLink, true) and info.itemLink or l.link
l.qty = ns.IsNumber(info.quantity) and info.quantity or 1
l.buyout = ns.IsNumber(info.buyoutAmount) and info.buyoutAmount or nil
l.bid = ns.IsNumber(info.bidAmount) and info.bidAmount or nil
l.bidder = info.bidder ~= nil or nil
if info.status == sold then
l.sold = l.sold or now
l.expires = nil
elseif ns.IsNumber(info.timeLeftSeconds) then
l.expires = now + info.timeLeftSeconds
end
end
end
local full = A.HasFullOwnedAuctionResults
if not full or ns.IsTrue(full()) then
for id in pairs(listings) do
if not seen[id] then
listings[id] = nil
end
end
end
module.db.state.lastSync = now
changed()
end

-- The price per item of one of your listings (a commodity's buyout is already per item).
function internal.UnitPrice(l, commodity)
if not l.buyout or l.buyout <= 0 then
return nil
end
if commodity then
return l.buyout
end
return l.buyout / max(1, l.qty or 1)
end
-- A search result row: its price per item and how many of it aren't yours (nor your alts').
function internal.Row(r, commodity)
local qty = ns.IsNumber(r.quantity) and r.quantity or 1
local price
if commodity then
price = r.unitPrice
elseif ns.IsNumber(r.buyoutAmount) then
price = r.buyoutAmount / max(1, qty)
end
if not ns.IsNumber(price) or price <= 0 then
return nil
end
local mine = ns.IsTrue(r.containsOwnerItem) or ns.IsTrue(r.containsAccountItem)
or (type(r.owners) == "table" and #r.owners == 1 and r.owners[1] == "player")
local others = qty
if mine then
local own = ns.IsNumber(r.numOwnerItems) and r.numOwnerItems or qty
others = max(0, qty - own)
end
if others <= 0 then
return nil
end
return price, others
end
-- Marks a listing from the others' rows ({ price, quantity }, any order).
function internal.Judge(l, rows, commodity, now)
local unit = internal.UnitPrice(l, commodity)
l.checked = now or time()
l.commodity = commodity or nil
l.low, l.ahead = nil, nil
if not unit then
l.status = "nobuyout"
return l.status
end
local ahead = 0
for _, row in ipairs(rows) do
if not l.low or row[1] < l.low then
l.low = row[1]
end
if row[1] < unit then
ahead = ahead + row[2]
end
end
l.ahead = ahead > 0 and ahead or nil
if not l.low then
l.status = "alone"
elseif l.low < unit then
l.status = "undercut"
elseif l.low == unit then
l.status = "tied"
else
l.status = "lowest"
end
return l.status
end

-- The scan.
local scan
local timer = ns.Frames.Timer(module)
local step
local function auctionShown()
local frame = _G.AuctionHouseFrame
return frame and frame:IsShown() and true or false
end
internal.AuctionShown = auctionShown
-- Your active listings grouped by item, in name order.
local function queue()
local byKey, list = {}, {}
for id, l in pairs(module.db.listings) do
if not l.sold and l.buyout and l.buyout > 0 and l.item then
local text = keyText(l.item, l.level, l.suffix, l.pet)
local entry = byKey[text]
if not entry then
entry = { text = text, ids = {}, itemKey = { itemID = l.item, itemLevel = l.level or 0,
itemSuffix = l.suffix or 0, battlePetSpeciesID = l.pet or 0 }, link = l.link }
byKey[text] = entry
list[#list + 1] = entry
end
entry.ids[#entry.ids + 1] = id
end
end
sort(list, function(a, b) return a.text < b.text end)
return list
end
internal.Queue = queue
local function finish(stopped)
timer:Cancel()
module:Off(THROTTLE, step)
local done = scan
scan = nil
if not done then
return
end
local undercut, links = 0, {}
for _, l in pairs(module.db.listings) do
if l.status == "undercut" and not l.sold and (l.checked or 0) >= done.started then
undercut = undercut + 1
local link = l.link or ("item:" .. l.item)
if not links[link] then
links[link] = true
links[#links + 1] = link
end
end
end
if not stopped then
module.db.state.lastScan = time()
end
done.stopped, done.undercut = stopped, undercut
if module.db.chat then
local text
if stopped then
text = format(L.UNDERCUTSCAN_STOPPED_CHAT, done.pos - 1, #(done.queue or {}))
elseif undercut == 0 then
text = format(L.UNDERCUTSCAN_NONE_CHAT, done.listings or 0)
else
text = format(L.UNDERCUTSCAN_FOUND_CHAT, undercut, done.listings or 0, table.concat(links, " "))
end
module:Print(text)
end
internal.lastResult = done
changed()
end
function internal.StopScan()
if scan then
finish(true)
end
end
function internal.Scanning()
return scan
end
local function skip(entry)
local now = time()
for _, id in ipairs(entry.ids) do
local l = module.db.listings[id]
if l then
l.status, l.checked = "unknown", now
end
end
end
local function onStall()
if not scan then
return
end
scan.stalls = scan.stalls + 1
if scan.stalls > STALLS then
finish(true)
return
end
if scan.phase == "owned" then
internal.BeginItems()
return
end
if scan.waiting then
skip(scan.waiting)
scan.waiting = nil
scan.pos = scan.pos + 1
end
step()
end
function step()
module:Off(THROTTLE, step)
if not scan or scan.phase ~= "items" then
return
end
local A = _G.C_AuctionHouse
if not (A and A.SendSearchQuery and auctionShown()) then
finish(true)
return
end
local entry = scan.queue[scan.pos]
if not entry then
finish(false)
return
end
local ready = A.IsThrottledMessageSystemReady
if ready and not ready() then
module:On(THROTTLE, step)
timer:Start(STALL, onStall)
return
end
local info = A.GetItemKeyInfo and A.GetItemKeyInfo(entry.itemKey)
if type(info) ~= "table" and not entry.asked then
-- Not cached yet: asking for it loads it; give it a moment.
entry.asked = true
timer:Start(1, step)
return
end
entry.commodity = type(info) == "table" and ns.IsTrue(info.isCommodity) or false
scan.waiting = entry
A.SendSearchQuery(entry.itemKey, { { sortOrder = entry.commodity and PRICE or BUYOUT, reverseSort = false } },
true)
timer:Start(STALL, onStall)
changed()
end
-- The answer for the item being searched: the first page is enough, as it's cheapest first.
local function answered(entry)
local A = _G.C_AuctionHouse
local rows = {}
local key = entry.itemKey
local count
if entry.commodity then
count = A.GetNumCommoditySearchResults and A.GetNumCommoditySearchResults(key.itemID) or 0
else
count = A.GetNumItemSearchResults and A.GetNumItemSearchResults(key) or 0
end
for index = 1, count do
local r
if entry.commodity then
r = A.GetCommoditySearchResultInfo(key.itemID, index)
else
r = A.GetItemSearchResultInfo(key, index)
end
if type(r) == "table" then
local price, others = internal.Row(r, entry.commodity)
if price then
rows[#rows + 1] = { price, others }
end
end
end
local now = time()
for _, id in ipairs(entry.ids) do
local l = module.db.listings[id]
if l then
internal.Judge(l, rows, entry.commodity, now)
end
end
scan.waiting, scan.stalls = nil, 0
scan.pos = scan.pos + 1
timer:Start(GAP, step)
changed()
end
local function onCommodityResults(_, itemID)
local entry = scan and scan.waiting
if entry and entry.commodity and itemID == entry.itemKey.itemID then
answered(entry)
end
end
local function onItemResults(_, itemKey)
local entry = scan and scan.waiting
if entry and not entry.commodity and type(itemKey) == "table"
and keyText(itemKey.itemID, itemKey.itemLevel, itemKey.itemSuffix, itemKey.battlePetSpeciesID) == entry.text then
answered(entry)
end
end
function internal.BeginItems()
if not scan then
return
end
timer:Cancel()
scan.phase, scan.pos, scan.stalls = "items", 1, 0
scan.queue = queue()
local n = 0
for _, entry in ipairs(scan.queue) do
n = n + #entry.ids
end
scan.listings = n
step()
end
function internal.StartScan()
if scan then
return true
end
local A = _G.C_AuctionHouse
if not (A and auctionShown()) then
module:Print(L.UNDERCUTSCAN_NEED_AH)
return false
end
scan = { phase = "owned", pos = 1, stalls = 0, started = time() }
if A.QueryOwnedAuctions then
A.QueryOwnedAuctions({})
timer:Start(STALL, onStall)
changed()
else
internal.Sync()
internal.BeginItems()
end
return true
end
local function onOwned()
internal.Sync()
if scan and scan.phase == "owned" then
internal.BeginItems()
end
end

local opened = false
local function onShow()
if opened then
return
end
opened = true
local A = _G.C_AuctionHouse
if module.db.autoScan then
internal.StartScan()
elseif A and A.QueryOwnedAuctions then
A.QueryOwnedAuctions({})
end
if module.db.openWithAH and internal.ShowWindow then
internal.ShowWindow(true)
end
end
local function onClosed()
opened = false
internal.StopScan()
end
local function slash(text)
text = (text or ""):lower():match("^%s*(.-)%s*$")
if text == "scan" then
if internal.ShowWindow then
internal.ShowWindow(true)
end
internal.StartScan()
elseif text == "stop" then
internal.StopScan()
else
if internal.ToggleWindow then
internal.ToggleWindow()
end
end
end
internal.Slash = slash

module.actions = {
{ name = L.UNDERCUTSCAN_OPEN, button = L.UNDERCUTSCAN_OPEN_BUTTON, description = L.UNDERCUTSCAN_OPEN_DESC,
fn = function() slash("") end },
ns.Slash.MacroAction(L.UNDERCUTSCAN_MACRO_WHAT, "Undercut - MFS", "INV_Misc_Coin_02", "/undercut scan"),
}
function module:OnEnable()
self:On("AUCTION_HOUSE_SHOW", onShow)
self:On("AUCTION_HOUSE_CLOSED", onClosed)
self:On("OWNED_AUCTIONS_UPDATED", onOwned)
self:On("COMMODITY_SEARCH_RESULTS_UPDATED", onCommodityResults)
self:On("ITEM_SEARCH_RESULTS_UPDATED", onItemResults)
self:On("AUCTION_HOUSE_AUCTION_CREATED", function(_, auctionID)
if ns.IsNumber(auctionID) then
createdAt[auctionID] = time()
local l = module.db.listings[auctionID]
if l and not l.posted then
l.posted = createdAt[auctionID]
end
end
end)
local A = _G.C_AuctionHouse
self:Hook(A, "PostItem", notePost)
self:Hook(A, "PostCommodity", notePost)
ns.Slash.Add("MFSUNDERCUT", "/undercut", slash, L.UNDERCUTSCAN_SLASH_HELP)
if auctionShown() then
onShow()
end
end
function module:OnDisable()
ns.Slash.Remove("MFSUNDERCUT", "/undercut")
internal.StopScan()
opened = false
if internal.HideWindow then
internal.HideWindow()
end
end
