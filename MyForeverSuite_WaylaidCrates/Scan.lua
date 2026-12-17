local _, ns = ...
local _G, ipairs, pairs, min = _G, ipairs, pairs, math.min
local internal = ns.modules.WaylaidCrates.internal
-- Scanning the auction house for just the Waylaid items (writ items, crates, what fills them,
-- the empty crate): about 280 items, searched 50 at a time. Their lowest listings are kept by
-- this pack (Compare.lua), and the suite's own auction prices learn from the same results. For
-- when Auctionator isn't there to price them; any browse result for these items counts too.
local module = internal.window
local BATCH, STALL, GAP, STALLS = 50, 10, 0.3, 2
local THROTTLE = "AUCTION_HOUSE_THROTTLED_SYSTEM_READY"
local scan
local ownQuery = false
local timer = ns.Frames.Timer(module)
local function record(results)
local _, set = internal.RelevantItems()
local learned = false
for _, result in ipairs(results or {}) do
local id = result.itemKey and result.itemKey.itemID
local copper = result.minPrice
if id and set[id] and ns.IsNumber(result.totalQuantity) and result.totalQuantity > 0
and ns.IsNumber(copper) and copper > 0 then
internal.LearnPrice(id, copper)
learned = true
if scan and scan.batch[id] then
scan.batch[id] = false
scan.found = scan.found + 1
end
end
end
return learned
end
local step
local function finish(stopped)
timer:Cancel()
module:Off(THROTTLE, step)
local done = scan
scan = nil
if done and internal.ScanChanged then
internal.ScanChanged(done, stopped)
end
end
function internal.StopScan()
if scan then
finish(true)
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
scan.batch, scan.waiting = {}, false
step()
end
function step()
module:Off(THROTTLE, step)
if not scan then
return
end
local A = _G.C_AuctionHouse
local frame = _G.AuctionHouseFrame
if not (A and A.SearchForItemKeys and A.MakeItemKey and frame and frame:IsShown()) then
finish(true)
return
end
if scan.pos > #scan.ids then
finish(false)
return
end
local ready = A.IsThrottledMessageSystemReady
if ready and not ready() then
module:On(THROTTLE, step)
timer:Start(STALL, onStall)
return
end
local keys, batch = {}, {}
local last = min(#scan.ids, scan.pos + BATCH - 1)
for i = scan.pos, last do
local id = scan.ids[i]
keys[#keys + 1] = A.MakeItemKey(id)
batch[id] = true
end
scan.pos, scan.batch, scan.waiting = last + 1, batch, true
ownQuery = true
A.SearchForItemKeys(keys, {})
ownQuery = false
timer:Start(STALL, onStall)
if internal.ScanChanged then
internal.ScanChanged(scan)
end
end
-- A batch fully answered: what it didn't list has none up now.
local function batchDone()
for id, open in pairs(scan.batch) do
if open then
internal.LearnPrice(id, nil)
end
end
scan.waiting, scan.stalls = false, 0
timer:Start(GAP, step)
end
local function answered()
if not (scan and scan.waiting) then
return
end
local A = _G.C_AuctionHouse
if A.HasFullBrowseResults() then
batchDone()
elseif A.RequestMoreBrowseResults then
timer:Start(STALL, onStall)
A.RequestMoreBrowseResults()
end
end
function internal.OnBrowseUpdated()
local changed = record(_G.C_AuctionHouse.GetBrowseResults())
answered()
return changed
end
function internal.OnBrowseAdded(_, added)
local changed = record(added)
answered()
return changed
end
-- Someone else's search (a row click, Blizzard's browse, another scan) ends this one: its
-- results would be taken for ours.
function internal.OnOtherSearch()
if scan and not ownQuery then
finish(true)
end
end
function internal.Scanning()
return scan
end
function internal.StartScan()
if scan then
return
end
local ids = {}
for i, id in ipairs((internal.RelevantItems())) do
ids[i] = id
end
scan = { ids = ids, pos = 1, found = 0, stalls = 0, batch = {}, waiting = false }
step()
end
-- After Auctionator's full scan, search every Waylaid item too (crates, what fills them, writ
-- items, the empty crate): what Auctionator lists isn't always fresh for these, and the search
-- also tells which are no longer listed.
local listener
function internal.FollowAuctionator()
local A = _G.Auctionator
local events = A and A.FullScan and A.FullScan.Events
if listener or not (A and A.EventBus and A.EventBus.Register and events and events.ScanComplete) then
return
end
listener = {
ReceiveEvent = function(_, event)
if event ~= events.ScanComplete or not module.enabled then
return
end
_G.C_Timer.After(1, function()
local frame = _G.AuctionHouseFrame
if module.enabled and frame and frame:IsShown() and not scan then
internal.StartScan()
end
end)
end,
}
A.EventBus:Register(listener, { events.ScanComplete })
end
function internal.CanScan()
return not ns.Prices.UsingAuctionator() and _G.C_AuctionHouse and _G.C_AuctionHouse.SearchForItemKeys ~= nil
end
