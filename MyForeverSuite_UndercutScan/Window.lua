local _, ns = ...
local _G, ipairs, pairs, type, format, floor, max, min, sort = _G, ipairs, pairs, type, string.format, math.floor,
math.max, math.min, table.sort
local time, date = time, date
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local module = ns.modules.UndercutScan
local internal = module.internal
-- The window: every listing with its price, the cheapest other seller's, its status, when it was
-- posted, when it runs out and when it was last checked. Works anywhere (from what was last seen
-- at the auction house); the scan itself needs the auction house open.
local ROW, ICON = 20, 16
local window, button
local rows = {}
local entries = {}
local offset = 0
local COLUMNS = {
{ key = "qty", width = 34, head = "UNDERCUTSCAN_COL_QTY" },
{ key = "price", width = 78, head = "UNDERCUTSCAN_COL_PRICE" },
{ key = "low", width = 78, head = "UNDERCUTSCAN_COL_LOWEST" },
{ key = "status", width = 66, head = "UNDERCUTSCAN_COL_STATUS" },
{ key = "posted", width = 84, head = "UNDERCUTSCAN_COL_POSTED" },
{ key = "expires", width = 58, head = "UNDERCUTSCAN_COL_EXPIRES" },
{ key = "checked", width = 58, head = "UNDERCUTSCAN_COL_CHECKED" },
}
local STATUS = {
undercut = { "UNDERCUTSCAN_STATUS_UNDERCUT", "|cffff5050" },
tied = { "UNDERCUTSCAN_STATUS_TIED", "|cffffd100" },
lowest = { "UNDERCUTSCAN_STATUS_LOWEST", "|cff40ff40" },
alone = { "UNDERCUTSCAN_STATUS_ALONE", "|cff40ff40" },
nobuyout = { "UNDERCUTSCAN_STATUS_NOBUYOUT", "|cff808080" },
unknown = { "UNDERCUTSCAN_STATUS_UNKNOWN", "|cff808080" },
sold = { "UNDERCUTSCAN_STATUS_SOLD", "|cff66bbff" },
}
local ORDER = { undercut = 1, tied = 2, unknown = 3, lowest = 4, alone = 5, nobuyout = 6, sold = 7 }

-- Text helpers.
local function gray(text)
return "|cff808080" .. text .. "|r"
end
local function coins(copper)
return copper and ns.MoneyShort(floor(copper + 0.5)) or gray("-")
end
-- A moment: "14:05" today, "Dec 12 14:05" otherwise.
function internal.When(t, now)
if not t then
return nil
end
now = now or time()
if date("%Y%m%d", t) == date("%Y%m%d", now) then
return date("%H:%M", t)
end
return date("%b %d %H:%M", t)
end
-- A span: "2d 3h", "5h 20m", "12m", "<1m".
function internal.Span(seconds)
seconds = max(0, floor(seconds or 0))
local d, h, m = floor(seconds / 86400), floor(seconds % 86400 / 3600), floor(seconds % 3600 / 60)
if d > 0 then
return format("%dd %dh", d, h)
elseif h > 0 then
return format("%dh %dm", h, m)
elseif m > 0 then
return format("%dm", m)
end
return "<1m"
end
local function statusOf(l)
if l.sold then
return "sold"
end
return l.status or "unknown"
end
local function itemName(l)
if l.link then
local name = l.link:match("%[(.-)%]")
if name then
return name
end
end
local C = _G.C_Item
local name = C and C.GetItemNameByID and C.GetItemNameByID(l.item)
return ns.IsText(name) and name or ("#" .. tostring(l.item))
end
local function itemIcon(l)
local C = _G.C_Item
local icon = C and C.GetItemIconByID and C.GetItemIconByID(l.item)
return icon or 134400
end
-- The listings, undercut first, then by name.
function internal.Entries()
local list = {}
for id, l in pairs(module.db.listings) do
list[#list + 1] = { id = id, l = l, status = statusOf(l), name = itemName(l) }
end
sort(list, function(a, b)
local x, y = ORDER[a.status] or 9, ORDER[b.status] or 9
if x ~= y then
return x < y
end
if a.name ~= b.name then
return a.name < b.name
end
return a.id < b.id
end)
return list
end

-- Drawing.
local function visibleRows()
return window and max(1, floor((window.list:GetHeight() or 0) / ROW)) or 0
end
local function onRowEnter(row)
local e = row.entry
if not e then
return
end
local l, now = e.l, time()
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
if l.link and GameTooltip.SetHyperlink then
GameTooltip:SetHyperlink(l.link)
elseif GameTooltip.SetItemByID then
GameTooltip:SetItemByID(l.item)
end
GameTooltip:AddLine(" ")
local function line(left, right)
GameTooltip:AddDoubleLine(left, right, 1, 0.82, 0, 1, 1, 1)
end
local unit = internal.UnitPrice(l, l.commodity)
if unit then
line(L.UNDERCUTSCAN_TIP_PRICE, ns.Money(floor(unit + 0.5)))
end
if l.low then
line(L.UNDERCUTSCAN_TIP_LOWEST, ns.Money(floor(l.low + 0.5)))
end
if l.ahead then
line(L.UNDERCUTSCAN_TIP_AHEAD, tostring(l.ahead))
end
if l.bidder then
line(L.UNDERCUTSCAN_TIP_BID, l.bid and ns.Money(l.bid) or "?")
end
if l.posted then
line(L.UNDERCUTSCAN_TIP_POSTED, date("%Y-%m-%d %H:%M", l.posted))
else
line(L.UNDERCUTSCAN_TIP_FIRST_SEEN, date("%Y-%m-%d %H:%M", l.first or now))
end
if l.sold then
line(L.UNDERCUTSCAN_TIP_SOLD, date("%Y-%m-%d %H:%M", l.sold))
elseif l.expires then
line(L.UNDERCUTSCAN_TIP_EXPIRES, format("%s (%s)", date("%Y-%m-%d %H:%M", l.expires),
l.expires > now and internal.Span(l.expires - now) or L.UNDERCUTSCAN_EXPIRED))
end
if l.checked then
line(L.UNDERCUTSCAN_TIP_CHECKED, format(L.UNDERCUTSCAN_AGO, date("%Y-%m-%d %H:%M", l.checked),
internal.Span(now - l.checked)))
end
GameTooltip:Show()
end
local function onRowClick(row)
local e = row.entry
local link = e and e.l.link
if link and _G.IsModifiedClick and _G.IsModifiedClick("CHATLINK") then
local insert = _G.ChatEdit_InsertLink
if insert then
insert(link)
end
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
local right = nil
for c = #COLUMNS, 1, -1 do
local col = COLUMNS[c]
local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
text:SetWidth(col.width)
text:SetJustifyH("RIGHT")
text:SetWordWrap(false)
if right then
text:SetPoint("RIGHT", right, "LEFT", -4, 0)
else
text:SetPoint("RIGHT", -4, 0)
end
row[col.key] = text
right = text
end
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
row.name:SetPoint("RIGHT", right, "LEFT", -4, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row:SetScript("OnEnter", onRowEnter)
row:SetScript("OnLeave", function() GameTooltip:Hide() end)
row:SetScript("OnClick", onRowClick)
return row
end
local function fillRow(row, e, now)
local l = e.l
local status = STATUS[e.status] or STATUS.unknown
row.icon:SetTexture(itemIcon(l))
row.name:SetText(l.link or e.name)
row.qty:SetText(tostring(l.qty or 1))
row.price:SetText(coins(internal.UnitPrice(l, l.commodity)))
local low = l.low and coins(l.low) or gray("-")
if e.status == "undercut" then
low = status[2] .. ns.MoneyShort(floor(l.low + 0.5)) .. "|r"
end
row.low:SetText(low)
row.status:SetText(status[2] .. (L[status[1]] or e.status) .. "|r")
row.posted:SetText(l.posted and internal.When(l.posted, now) or gray("~" .. (internal.When(l.first, now) or "?")))
if l.sold then
row.expires:SetText(gray(internal.When(l.sold, now)))
elseif l.expires then
row.expires:SetText(l.expires > now and internal.Span(l.expires - now) or gray(L.UNDERCUTSCAN_EXPIRED))
else
row.expires:SetText(gray("-"))
end
row.checked:SetText(l.checked and internal.Span(now - l.checked) or gray(L.UNDERCUTSCAN_NEVER))
end
local function drawRows()
if not window then
return
end
local shown, now = visibleRows(), time()
offset = max(0, min(offset, #entries - shown))
for i = 1, max(shown, #rows) do
local row = rows[i]
if not row and i <= shown then
row = newRow(window.list, i)
rows[i] = row
end
local e = i <= shown and entries[offset + i] or nil
if row then
row.entry = e
row:SetShown(e and true or false)
if e then
fillRow(row, e, now)
end
end
end
window.empty:SetShown(#entries == 0)
end
local function summary()
local state, now = module.db.state, time()
local counts = {}
for _, e in ipairs(entries) do
counts[e.status] = (counts[e.status] or 0) + 1
end
local parts = { format(L.UNDERCUTSCAN_SUMMARY, #entries, counts.undercut or 0) }
parts[#parts + 1] = state.lastSync and format(L.UNDERCUTSCAN_SYNCED, internal.Span(now - state.lastSync))
or L.UNDERCUTSCAN_NEVER_SYNCED
parts[#parts + 1] = state.lastScan and format(L.UNDERCUTSCAN_SCANNED, internal.Span(now - state.lastScan))
or L.UNDERCUTSCAN_NEVER_SCANNED
return table.concat(parts, "   ")
end
local function progress()
local scan = internal.Scanning()
if scan then
if scan.phase == "owned" then
return L.UNDERCUTSCAN_READING
end
return format(L.UNDERCUTSCAN_SCANNING, min(scan.pos, #scan.queue), #scan.queue)
end
local last = internal.lastResult
if last and last.stopped then
return format(L.UNDERCUTSCAN_STOPPED, last.pos - 1, #(last.queue or {}))
end
if not internal.AuctionShown() then
return L.UNDERCUTSCAN_OPEN_AH
end
return ""
end
local function refresh()
if not (window and window:IsShown()) then
return
end
entries = internal.Entries()
window.summary:SetText(summary())
window.status:SetText(progress())
local scanning = internal.Scanning() and true or false
window.scan:SetText(scanning and L.UNDERCUTSCAN_STOP or L.UNDERCUTSCAN_SCAN)
window.scan:SetEnabled(scanning or internal.AuctionShown())
drawRows()
end
internal.RefreshWindow = refresh
local queueRefresh = ns.Frames.Coalesce(refresh, 0.1, module)
internal.OnChanged(queueRefresh)

local function onScanClick()
if internal.Scanning() then
internal.StopScan()
else
internal.StartScan()
end
end
local function makeWindow()
local opts = {
layout = function() return module.db.layout end,
width = 640, height = 360, resize = { 520, 220, 1000, 900 }, strata = "HIGH",
}
window = ns.Frames.PortraitWindow("MyForeverSuiteUndercutScan", L.UNDERCUTSCAN_TITLE, opts)
window:Hide()
window.inset = ns.Frames.Inset(window)
window.inset:SetPoint("TOPLEFT", 10, -84)
window.inset:SetPoint("BOTTOMRIGHT", -10, 30)
window.summary = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
window.summary:SetPoint("TOPLEFT", 66, -34)
window.summary:SetPoint("RIGHT", -110, 0)
window.summary:SetJustifyH("LEFT")
window.scan = ns.Frames.Button(window, L.UNDERCUTSCAN_SCAN, 90, onScanClick)
window.scan:SetPoint("TOPRIGHT", -12, -30)
window.scan:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.UNDERCUTSCAN_SCAN, 1, 1, 1)
GameTooltip:AddLine(L.UNDERCUTSCAN_SCAN_DESC, nil, nil, nil, true)
GameTooltip:Show()
end)
window.scan:SetScript("OnLeave", function() GameTooltip:Hide() end)
window.status = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
window.status:SetPoint("BOTTOMLEFT", 14, 10)
window.status:SetPoint("RIGHT", -24, 0)
window.status:SetJustifyH("LEFT")
window.list = CreateFrame("Frame", nil, window.inset)
window.list:SetPoint("TOPLEFT", 4, -4)
window.list:SetPoint("BOTTOMRIGHT", -4, 4)
window.list:EnableMouseWheel(true)
window.list:SetScript("OnMouseWheel", function(_, delta)
offset = offset - delta * 3
drawRows()
end)
window.empty = window.list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
window.empty:SetPoint("CENTER")
window.empty:SetText(L.UNDERCUTSCAN_EMPTY)
-- Column heads, right-aligned over their columns like the rows.
local right
for c = #COLUMNS, 1, -1 do
local col = COLUMNS[c]
local head = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
head:SetWidth(col.width)
head:SetJustifyH("RIGHT")
if right then
head:SetPoint("RIGHT", right, "LEFT", -4, 0)
else
head:SetPoint("BOTTOMRIGHT", window.list, "TOPRIGHT", -4, 6)
end
head:SetText(L[col.head])
right = head
end
local nameHead = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
nameHead:SetPoint("BOTTOMLEFT", window.list, "TOPLEFT", 22, 6)
nameHead:SetText(L.UNDERCUTSCAN_COL_ITEM)
window:SetScript("OnShow", function()
offset = 0
refresh()
end)
window:SetScript("OnSizeChanged", function()
if window:IsShown() then
drawRows()
end
end)
-- The relative times move on by themselves.
local ticker = 0
window:SetScript("OnUpdate", function(_, elapsed)
ticker = ticker + elapsed
if ticker >= 30 then
ticker = 0
refresh()
end
end)
end
function internal.ShowWindow(show)
if not window then
if not show then
return
end
makeWindow()
end
window:SetShown(show and true or false)
end
function internal.ToggleWindow()
internal.ShowWindow(not (window and window:IsShown()))
end
function internal.HideWindow()
if window then
window:Hide()
end
if button then
button:Hide()
end
end

-- A button under the auction house's bottom right corner.
local function setup()
local ah = _G.AuctionHouseFrame
if not ah then
return
end
if not button then
button = ns.Frames.Button(ah, L.UNDERCUTSCAN_TITLE, 110, internal.ToggleWindow)
-- In the row of module buttons under the auction house (Sell or Keep, Waylaid Crates).
ns.Dock.Below(ah, button)
end
button:Show()
end
local enable, disable = module.OnEnable, module.OnDisable
function module:OnEnable()
enable(self)
ns.AddOns.WhenLoaded("Blizzard_AuctionHouseUI", setup)
self:On("AUCTION_HOUSE_SHOW", queueRefresh)
self:On("AUCTION_HOUSE_CLOSED", queueRefresh)
self:On("GET_ITEM_INFO_RECEIVED", queueRefresh)
end
function module:OnDisable()
ns.AddOns.Cancel("Blizzard_AuctionHouseUI", setup)
disable(self)
end
