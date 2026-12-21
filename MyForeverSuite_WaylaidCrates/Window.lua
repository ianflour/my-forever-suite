local _, ns = ...
local _G, ipairs, pairs, sort, format, floor, max, min = _G, ipairs, pairs, table.sort, string.format, math.floor,
math.max, math.min
local CreateFrame, GameTooltip, Enum, select = CreateFrame, GameTooltip, Enum, select
local L = ns.L
local internal = ns.modules.WaylaidCrates.internal
-- A panel docked to the right of the auction house: the writs you can still hand in, cheapest
-- reputation first, and the crates to buy and fill, cheapest Favor first, with what a Forged
-- Delivery Receipt costs to compare. Clicking a row searches the auction house for it.
local module = ns.modules.WaylaidCrates:NewPart({
key = "window", name = L.WAYLAIDCRATES_WINDOW, description = L.WAYLAIDCRATES_WINDOW_DESC,
section = L.WAYLAIDCRATES_WINDOW,
}, {
windowTab = "writs",
windowHidden = false,
})
internal.window = module
local WIDTH, ROW, ICON = 340, 22, 18
local EMPTY_CRATE = 248549
local FAVOR = 3402
local panel, reopen
local rows = {}
local entries = {}
local offset = 0
local hidden = { done = 0, level = 0 }

-- What the lists hold.
local function itemName(id)
local name = _G.C_Item.GetItemNameByID(id)
if ns.IsText(name) then
return name
end
local request = _G.C_Item.RequestLoadItemDataByID
if request then
request(id)
end
return nil
end
local function itemIcon(id)
local C = _G.C_Item
local icon = C.GetItemIconByID and C.GetItemIconByID(id)
if not icon and C.GetItemInfoInstant then
icon = select(5, C.GetItemInfoInstant(id))
end
return icon or 134400
end
local function byCost(a, b)
if a.per and b.per then
if a.per ~= b.per then
return a.per < b.per
end
elseif a.per or b.per then
return a.per ~= nil
end
return (a.name or "") < (b.name or "")
end
local function writDone(quest)
local Q = _G.C_QuestLog
return Q and Q.IsQuestFlaggedCompleted and ns.IsTrue(Q.IsQuestFlaggedCompleted(quest)) or false
end
-- Every writ not handed in yet that your level allows, cheapest reputation first.
function internal.WritList()
local list = {}
hidden.done, hidden.level = 0, 0
local level = _G.UnitLevel("player")
for writ, entry in pairs(internal.writs) do
local tier = internal.WritTier(writ)
if writDone(entry[2]) then
hidden.done = hidden.done + 1
elseif ns.IsNumber(level) and level < tier.level then
hidden.level = hidden.level + 1
else
local count = internal.writCountOf(entry, writ)
local per, total, writPrice, need = internal.WritCost(writ, count)
local rep, learned = internal.WritRep(writ)
list[#list + 1] = {
item = entry[1], writ = writ, count = count, rep = rep, learned = learned, per = per, total = total,
writPrice = writPrice, need = need,
name = itemName(entry[1]) or ("#" .. entry[1]), search = { writ, entry[1] },
}
end
end
sort(list, byCost)
return list
end
-- Every crate, bought at auction and filled with its cheapest bundle, cheapest Favor first.
function internal.CrateList()
local list = {}
for id, data in pairs(internal.crateData) do
local per, total, bundle = internal.CrateCost(id)
local search = { id }
for _, b in ipairs(data[4] or {}) do
search[#search + 1] = b[1]
end
list[#list + 1] = {
item = id, favor = data[1], silver = data[2], per = per, total = total, bundle = bundle,
name = internal.crateName(id) or data[3], search = search,
}
end
sort(list, byCost)
return list
end
-- The receipt route: copper per reputation, and the crate whose Favor it's priced from.
local function receiptLine()
local favorCost, from = internal.BestMarketFavorCost()
local perRep = internal.ReceiptCost(favorCost)
if not perRep then
return nil
end
return perRep, internal.crateName(from) or "?"
end

-- Searching the auction house for a row's items.
local searchKeys
local function search()
module:Off("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", search)
local A = _G.C_AuctionHouse
if not (searchKeys and A and A.SearchForItemKeys and A.MakeItemKey) then
return
end
local ready = A.IsThrottledMessageSystemReady
if ready and not ready() then
module:On("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", search)
return
end
local keys = {}
for _, id in ipairs(searchKeys) do
keys[#keys + 1] = A.MakeItemKey(id)
end
searchKeys = nil
local frame = _G.AuctionHouseFrame
local modes = _G.AuctionHouseFrameDisplayMode
if frame and modes and modes.Buy and frame.GetDisplayMode and frame.SetDisplayMode
and frame:GetDisplayMode() ~= modes.Buy then
frame:SetDisplayMode(modes.Buy)
end
local list = frame and frame.CategoriesList
if list and list.SetSelectedCategory then
list:SetSelectedCategory(nil)
end
local mixin = _G.AuctionHouseFrameMixin
if frame and frame.TriggerEvent and mixin and mixin.Event and mixin.Event.BrowseSearchStarted then
frame:TriggerEvent(mixin.Event.BrowseSearchStarted)
end
local order = Enum and Enum.AuctionHouseSortOrder
A.SearchForItemKeys(keys, order and { { sortOrder = order.Price, reverseSort = false } } or {})
end
internal.SearchItems = function(ids)
searchKeys = ids
search()
end

-- Drawing.
local function coins(copper)
return ns.MoneyShort(floor(copper + 0.5))
end
local function gray(text)
return "|cff808080" .. text .. "|r"
end
local function visibleRows()
if not panel then
return 0
end
return max(1, floor((panel.list:GetHeight() or 0) / ROW))
end
local function onRowEnter(row)
local entry = row.entry
if not entry then
return
end
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
if GameTooltip.SetItemByID then
GameTooltip:SetItemByID(entry.item)
else
GameTooltip:SetText(entry.name)
end
GameTooltip:AddLine(" ")
local white = { 1, 1, 1 }
if entry.writ then
if entry.count > 1 then
GameTooltip:AddDoubleLine(L.WAYLAIDCRATES_WANTS, tostring(entry.count), 1, 0.82, 0, 1, 1, 1)
end
local owned = (internal.have(entry.writ) or 0) > 0
GameTooltip:AddDoubleLine(L.WAYLAIDCRATES_WRIT_PRICE, owned and L.WAYLAIDCRATES_IN_BAGS
or entry.writPrice and ns.Money(floor(entry.writPrice + 0.5)) or L.WAYLAIDCRATES_NOT_LISTED, 1, 0.82, 0, 1, 1, 1)
if entry.need then
GameTooltip:AddDoubleLine(L.WAYLAIDCRATES_BUY, format("%d %s", entry.need, entry.name), 1, 0.82, 0, 1, 1, 1)
end
GameTooltip:AddDoubleLine(L.WAYLAIDCRATES_REP, entry.learned and format(L.WAYLAIDCRATES_REP_LEARNED, entry.rep)
or tostring(entry.rep), 1, 0.82, 0, 1, 1, 1)
else
GameTooltip:AddDoubleLine(L.WAYLAIDCRATES_FAVOR, tostring(entry.favor), 1, 0.82, 0, 1, 1, 1)
if entry.silver and entry.silver > 0 then
GameTooltip:AddDoubleLine(L.WAYLAIDCRATES_PAYS, ns.Money(entry.silver), 1, 0.82, 0, 1, 1, 1)
end
local bundle = entry.bundle
if bundle then
GameTooltip:AddDoubleLine(L.WAYLAIDCRATES_FILL_WITH, format("%d %s", bundle[2],
itemName(bundle[1]) or ("#" .. bundle[1])), 1, 0.82, 0, 1, 1, 1)
end
end
if entry.total then
GameTooltip:AddDoubleLine(L.WAYLAIDCRATES_TOTAL, ns.Money(floor(entry.total + 0.5)), 1, 0.82, 0, 1, 1, 1)
end
GameTooltip:AddLine(" ")
GameTooltip:AddLine(ns.Gamepad.Hint(L.WAYLAIDCRATES_WINDOW_HINT), 0.1, 1, 0.1)
GameTooltip:Show()
end
local function onRowClick(row)
if row.entry then
internal.SearchItems(row.entry.search)
end
end
local function newRow(parent, i)
local row = CreateFrame("Button", nil, parent)
row:SetHeight(ROW)
row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
row:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(ICON, ICON)
row.icon:SetPoint("LEFT", 2, 0)
row.per = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.per:SetPoint("RIGHT", -4, 0)
row.per:SetWidth(70)
row.per:SetJustifyH("RIGHT")
row.total = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.total:SetPoint("RIGHT", row.per, "LEFT", -4, 0)
row.total:SetWidth(70)
row.total:SetJustifyH("RIGHT")
row.amount = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.amount:SetPoint("RIGHT", row.total, "LEFT", -4, 0)
row.amount:SetWidth(34)
row.amount:SetJustifyH("RIGHT")
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
row.name:SetPoint("RIGHT", row.amount, "LEFT", -4, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row:SetScript("OnEnter", onRowEnter)
row:SetScript("OnLeave", function() GameTooltip:Hide() end)
row:SetScript("OnClick", onRowClick)
return row
end
local function drawRows()
local shown = visibleRows()
offset = max(0, min(offset, #entries - shown))
local receipt = receiptLine()
for i = 1, max(shown, #rows) do
local row = rows[i]
if not row and i <= shown then
row = newRow(panel.list, i)
rows[i] = row
end
local entry = i <= shown and entries[offset + i]
if row then
row.entry = entry or nil
row:SetShown(entry and true or false)
end
if entry then
row.icon:SetTexture(itemIcon(entry.item))
local name = entry.count and entry.count > 1 and format("%d %s", entry.count, entry.name) or entry.name
row.name:SetText(name)
row.amount:SetText(entry.writ and (entry.learned and tostring(entry.rep) or gray(tostring(entry.rep)))
or tostring(entry.favor))
if entry.per then
row.total:SetText(coins(entry.total))
local per = coins(entry.per)
if entry.writ and receipt then
per = (entry.per <= receipt and "|cff40ff40" or "|cffff6060") .. per .. "|r"
end
row.per:SetText(per)
else
row.total:SetText(gray(L.WAYLAIDCRATES_NO_PRICE_SHORT))
row.per:SetText("")
end
end
end
end
-- The cheapest reputation you can buy right now: a writ, or receipts from the best crate.
function internal.BestBuy()
local writs = internal.WritList()
local writ = writs[1] and writs[1].per and writs[1]
local perRep, from = receiptLine()
if writ and (not perRep or writ.per <= perRep) then
local name = itemName(writ.writ) or writ.name
return writ.per, name, writ
end
if perRep then
return perRep, format(L.WAYLAIDCRATES_BEST_RECEIPT, from)
end
end
-- The cheapest buy in each bracket: a writ tier (by the level it needs, writs you've done left out),
-- or a crate tier. { { tier, level, name, per } } in tier order; per is nil while nothing is priced.
function internal.BestByTier(tab)
local best, order = {}, {}
local function offer(tier, level, name, per)
local b = best[tier]
if not b then
b = { tier = tier, level = level }
best[tier] = b
end
if per and (not b.per or per < b.per) then
b.per, b.name = per, name
end
end
if tab == "crates" then
for _, t in ipairs(internal.TIERS) do
order[#order + 1] = t
end
for id, data in pairs(internal.crateData) do
local tier = internal.CrateTier(data[3])
if tier then
offer(tier, nil, internal.crateName(id) or data[3], (internal.CrateCost(id)))
end
end
else
for _, t in ipairs(internal.writTiers) do
order[#order + 1] = t.name
end
for writ, entry in pairs(internal.writs) do
if not writDone(entry[2]) then
local tier = internal.WritTier(writ)
local per = internal.WritCost(writ, internal.writCountOf(entry, writ))
offer(tier.name, tier.level, itemName(writ) or itemName(entry[1]) or ("#" .. entry[1]), per)
end
end
end
local out = {}
for _, t in ipairs(order) do
if best[t] then
out[#out + 1] = best[t]
end
end
return out
end
local function summary()
local tab = module.module.db.windowTab
local perRep, from = receiptLine()
local lines = {}
local bestPer, bestName = internal.BestBuy()
if bestPer then
lines[#lines + 1] = "|cff40ff40" .. format(L.WAYLAIDCRATES_BEST_BUY, bestName, coins(bestPer)) .. "|r"
end
for _, b in ipairs(internal.BestByTier(tab)) do
local tier = b.level and format(L.WAYLAIDCRATES_TIER_LEVEL, b.tier, b.level) or b.tier
lines[#lines + 1] = b.per and format(tab == "crates" and L.WAYLAIDCRATES_TIER_BEST_CRATE or L.WAYLAIDCRATES_TIER_BEST,
tier, b.name, coins(b.per))
or gray(format(L.WAYLAIDCRATES_TIER_NONE, tier))
end
if perRep then
lines[#lines + 1] = format(L.WAYLAIDCRATES_WINDOW_RECEIPT, coins(perRep), from)
else
lines[#lines + 1] = gray(L.WAYLAIDCRATES_WINDOW_NO_RECEIPT)
end
if tab == "writs" then
local best = entries[1] and entries[1].per
if best and perRep then
lines[#lines + 1] = best <= perRep and format(L.WAYLAIDCRATES_WINDOW_WRIT_WINS, coins(best))
or format(L.WAYLAIDCRATES_WINDOW_RECEIPT_WINS, coins(best))
end
local skipped = {}
if hidden.done > 0 then
skipped[#skipped + 1] = format(L.WAYLAIDCRATES_WINDOW_DONE, hidden.done)
end
if hidden.level > 0 then
skipped[#skipped + 1] = format(L.WAYLAIDCRATES_WINDOW_LEVEL, hidden.level)
end
if #skipped > 0 then
lines[#lines + 1] = gray(table.concat(skipped, ", "))
end
else
local empty = internal.price(EMPTY_CRATE)
lines[#lines + 1] = format(L.WAYLAIDCRATES_RECEIPT_RULE, internal.receipt.favor, internal.ReceiptRep())
.. (empty and format(L.WAYLAIDCRATES_WINDOW_EMPTY, coins(empty)) or "")
local C = _G.C_CurrencyInfo
local info = C and C.GetCurrencyInfo and C.GetCurrencyInfo(FAVOR)
if type(info) == "table" and ns.IsNumber(info.quantity) then
lines[#lines + 1] = format(L.WAYLAIDCRATES_WINDOW_FAVOR, info.quantity, floor(info.quantity / internal.receipt.favor))
end
end
return table.concat(lines, "\n")
end
local function refresh()
if not (panel and panel:IsShown()) then
return
end
local tab = module.module.db.windowTab
entries = tab == "crates" and internal.CrateList() or internal.WritList()
panel.writsTab:SetEnabled(tab ~= "writs")
panel.cratesTab:SetEnabled(tab ~= "crates")
panel.amountHead:SetText(tab == "crates" and L.WAYLAIDCRATES_FAVOR or L.WAYLAIDCRATES_REP_SHORT)
panel.perHead:SetText(tab == "crates" and L.WAYLAIDCRATES_PER_FAVOR or L.WAYLAIDCRATES_PER_REP_SHORT)
panel.summary:SetText(internal.HavePrices() and summary() or gray(internal.CanScan()
and L.WAYLAIDCRATES_WINDOW_SCAN_FIRST or L.WAYLAIDCRATES_WINDOW_NO_PRICES))
panel.scan:SetShown(internal.CanScan() and true or false)
drawRows()
end
internal.RefreshWindow = refresh
local queueRefresh = ns.Frames.Coalesce(refresh, 0.3, module)
-- The scan's button and progress.
function internal.ScanChanged(scan, stopped)
if not panel then
return
end
local total = #scan.ids
if stopped == nil then
panel.scan:SetText(L.WAYLAIDCRATES_SCAN_STOP)
panel.status:SetText(format(L.WAYLAIDCRATES_SCANNING, min(scan.pos - 1, total), total))
return
end
panel.scan:SetText(L.WAYLAIDCRATES_SCAN)
panel.status:SetText(format(stopped and L.WAYLAIDCRATES_SCAN_STOPPED or L.WAYLAIDCRATES_SCAN_DONE, scan.found,
total))
queueRefresh()
end
local function onScanClick()
if internal.Scanning() then
internal.StopScan()
else
internal.StartScan()
end
end
local function onScanEnter(button)
GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
GameTooltip:SetText(L.WAYLAIDCRATES_SCAN, 1, 1, 1)
GameTooltip:AddLine(L.WAYLAIDCRATES_SCAN_DESC, nil, nil, nil, true)
GameTooltip:Show()
end
local function setTab(tab)
module.module.db.windowTab = tab
offset = 0
refresh()
end
local function header(parent, text, width, anchor, x)
local head = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
head:SetWidth(width)
head:SetJustifyH("RIGHT")
head:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", x, 2)
head:SetText(text or "")
return head
end
local function makePanel(ah)
panel = CreateFrame("Frame", "MyForeverSuiteWaylaidCrates", ah)
panel:SetWidth(WIDTH)
panel:EnableMouse(true)
panel.box = ns.Frames.StyledBox(panel)
panel.box:SetAllPoints()
ns.Frames.StyleBox(panel.box, true, 92)
panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
panel.title:SetPoint("TOPLEFT", 12, -10)
panel.title:SetText(L.WAYLAIDCRATES_TITLE)
panel.close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
panel.close:SetPoint("TOPRIGHT", 2, 2)
panel.close:SetScript("OnClick", function()
module.module.db.windowHidden = true
panel:Hide()
if reopen then
reopen:Show()
end
end)
panel.writsTab = ns.Frames.Button(panel, L.WAYLAIDCRATES_TAB_WRITS, 90, function() setTab("writs") end)
panel.writsTab:SetPoint("TOPLEFT", 10, -30)
panel.cratesTab = ns.Frames.Button(panel, L.WAYLAIDCRATES_TAB_CRATES, 90, function() setTab("crates") end)
panel.cratesTab:SetPoint("LEFT", panel.writsTab, "RIGHT", 4, 0)
panel.scan = ns.Frames.Button(panel, L.WAYLAIDCRATES_SCAN, 80, onScanClick)
panel.scan:SetPoint("TOPRIGHT", -12, -30)
panel.scan:SetScript("OnEnter", onScanEnter)
panel.scan:SetScript("OnLeave", function() GameTooltip:Hide() end)
panel.status = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
panel.status:SetPoint("BOTTOMLEFT", 12, 10)
panel.status:SetPoint("RIGHT", -12, 0)
panel.status:SetJustifyH("LEFT")
panel.summary = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
panel.summary:SetPoint("TOPLEFT", panel.writsTab, "BOTTOMLEFT", 2, -8)
panel.summary:SetPoint("RIGHT", -12, 0)
panel.summary:SetJustifyH("LEFT")
panel.summary:SetSpacing(2)
panel.list = CreateFrame("Frame", nil, panel)
-- Under the summary, however many lines it has, with room for the column headers.
panel.list:SetPoint("TOPLEFT", panel.summary, "BOTTOMLEFT", -2, -22)
panel.list:SetPoint("BOTTOMRIGHT", -10, 26)
panel.list:EnableMouseWheel(true)
panel.list:SetScript("OnMouseWheel", function(_, delta)
offset = offset - delta * 3
drawRows()
end)
panel.perHead = header(panel, nil, 70, panel.list, -4)
panel.totalHead = header(panel, L.WAYLAIDCRATES_COST, 70, panel.list, -78)
panel.amountHead = header(panel, nil, 34, panel.list, -152)
panel:SetScript("OnShow", function()
offset = 0
refresh()
end)
panel:SetScript("OnSizeChanged", function()
if panel:IsShown() then
drawRows()
end
end)
reopen = ns.Frames.Button(ah, L.WAYLAIDCRATES_TITLE, 110, function()
module.module.db.windowHidden = false
reopen:Hide()
panel:Show()
end)
-- Beside the auction house and under it, lined up with the other modules' panels and buttons.
ns.Dock.Side(ah, panel)
ns.Dock.Below(ah, reopen)
end
local function show()
if not panel then
return
end
local closed = module.module.db.windowHidden
panel:SetShown(not closed)
reopen:SetShown(closed and true or false)
end
local function setup()
local ah = _G.AuctionHouseFrame
if not ah then
return
end
if not panel then
makePanel(ah)
end
show()
end
local function onBrowseUpdated()
if internal.OnBrowseUpdated() then
queueRefresh()
end
end
local function onBrowseAdded(event, added)
if internal.OnBrowseAdded(event, added) then
queueRefresh()
end
end
module:OnWhile("window", {
AUCTION_HOUSE_BROWSE_RESULTS_UPDATED = onBrowseUpdated,
AUCTION_HOUSE_BROWSE_RESULTS_ADDED = onBrowseAdded,
AUCTION_HOUSE_CLOSED = function() internal.StopScan() end,
QUEST_TURNED_IN = queueRefresh,
CURRENCY_DISPLAY_UPDATE = queueRefresh,
GET_ITEM_INFO_RECEIVED = queueRefresh,
})
ns.Prices.OnChanged(function()
if module.enabled then
queueRefresh()
end
end)
local SEARCHES = { "SendBrowseQuery", "SearchForFavorites", "SearchForItemKeys" }
function module:OnEnable()
ns.AddOns.WhenLoaded("Blizzard_AuctionHouseUI", setup)
ns.AddOns.WhenLoaded("Auctionator", internal.FollowAuctionator)
for _, name in ipairs(SEARCHES) do
self:Hook(_G.C_AuctionHouse, name, internal.OnOtherSearch)
end
end
function module:OnDisable()
ns.AddOns.Cancel("Blizzard_AuctionHouseUI", setup)
self:Off("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", search)
searchKeys = nil
internal.StopScan()
if panel then
panel:Hide()
reopen:Hide()
end
end
