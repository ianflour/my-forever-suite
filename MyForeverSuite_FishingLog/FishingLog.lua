local _, ns = ...
local _G, ipairs, pairs, type, format, sort, concat, tonumber = _G, ipairs, pairs, type, string.format, table.sort,
table.concat, tonumber
local GetTime = GetTime
local L = ns.L
-- A log of your fishing, shared by your characters: casts, catches and the fish that got away,
-- by zone and by pool, skill-ups, and the best spot for each catch. A fish's tooltip says how
-- many you've caught and where it bites best; /fishlog opens the log.
local module = ns.NewModule("FishingLog", L.FISHINGLOG_DESC, {
enabled = false,
log = {},
tooltip = true,
window = {},
})
module.title = L.FISHINGLOG_TITLE
module.category = "character"
module.added = "1.12.0"
module.options = {
{ key = "tooltip", name = L.FISHINGLOG_TOOLTIP, description = L.FISHINGLOG_TOOLTIP_DESC },
}
module.internal = {}
local internal = module.internal
local FISHING_SPELLS = { [7620] = true, [7731] = true, [7732] = true, [18248] = true, [33095] = true,
[51294] = true, [88868] = true, [131474] = true }
local BOBBER = 35591
local OPEN_WATER = "-"

local function zoneName()
local zone = _G.GetRealZoneText and _G.GetRealZoneText()
if not ns.IsText(zone, true) then
zone = _G.GetZoneText and _G.GetZoneText()
end
return ns.IsText(zone, true) and zone or "?"
end
local function zoneRecord(zone)
local log = module.db.log
local record = log[zone]
if not record then
record = { casts = 0, catches = 0, away = 0, skillups = 0, items = {}, pools = {} }
log[zone] = record
end
return record
end
internal.zoneRecord = zoneRecord
-- A loot source's GameObject id, from its GUID ("GameObject-0-…-<id>-<spawn>").
function internal.ObjectID(guid)
if not ns.IsText(guid, true) then
return nil
end
return tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
end
local function poolName(objectID)
if not objectID or objectID == BOBBER then
return OPEN_WATER
end
return ns.Professions.PoolByObject(objectID) or format(L.FISHINGLOG_POOL_ID, objectID)
end
-- One catch: items (id = count) from where (pool name, or "-" for open water).
function internal.Record(zone, pool, items)
local record = zoneRecord(zone)
record.catches = record.catches + 1
local poolRecord = record.pools[pool]
if not poolRecord then
poolRecord = { catches = 0, items = {} }
record.pools[pool] = poolRecord
end
poolRecord.catches = poolRecord.catches + 1
for id, count in pairs(items) do
record.items[id] = (record.items[id] or 0) + count
poolRecord.items[id] = (poolRecord.items[id] or 0) + count
end
end
local lastLoot = 0
local function onLoot()
if not (_G.IsFishingLoot and _G.IsFishingLoot()) or GetTime() - lastLoot < 1 then
return
end
lastLoot = GetTime()
local items, pool = {}, nil
local slots = _G.GetNumLootItems()
for slot = 1, ns.IsNumber(slots) and slots or 0 do
local link = _G.GetLootSlotLink(slot)
local id = ns.IsText(link, true) and tonumber(link:match("item:(%d+)"))
if id then
local _, _, quantity = _G.GetLootSlotInfo(slot)
items[id] = (items[id] or 0) + (ns.IsNumber(quantity) and quantity or 1)
end
if not pool and _G.GetLootSourceInfo then
local guid = _G.GetLootSourceInfo(slot)
pool = ns.IsText(guid, true) and poolName(internal.ObjectID(guid)) or nil
end
end
if next(items) then
internal.Record(zoneName(), pool or OPEN_WATER, items)
end
end
local function onCast(_, unit, _, spellID)
if unit == "player" and ns.IsNumber(spellID) and FISHING_SPELLS[spellID] then
local record = zoneRecord(zoneName())
record.casts = record.casts + 1
end
end
local function onMessage(_, _, message)
if message == _G.ERR_FISH_ESCAPED or message == _G.ERR_FISH_NOT_HOOKED then
local record = zoneRecord(zoneName())
record.away = record.away + 1
end
end
local lastRank
local function onSkills()
local rank = ns.Professions.Rank(ns.Professions.FISHING)
if ns.IsNumber(rank) then
if ns.IsNumber(lastRank) and rank > lastRank then
local record = zoneRecord(zoneName())
record.skillups = record.skillups + (rank - lastRank)
end
lastRank = rank
end
end

-- Where an item bites best: { zone, pool, share of that spot's catches }, best first.
function internal.Spots(item)
local spots = {}
for zone, record in pairs(module.db.log) do
for pool, poolRecord in pairs(record.pools) do
local got = poolRecord.items[item]
if got and poolRecord.catches > 0 then
spots[#spots + 1] = { zone = zone, pool = pool, got = got, share = got / poolRecord.catches }
end
end
end
sort(spots, function(a, b)
if a.share ~= b.share then
return a.share > b.share
end
return a.got > b.got
end)
return spots
end
local function where(spot)
return spot.pool == OPEN_WATER and spot.zone or format("%s, %s", spot.zone, spot.pool)
end
local function onTooltip(tooltip, data)
if not (module.enabled and module.db.tooltip) then
return
end
local item = ns.ItemTooltip.ItemID(data)
local spots = item and internal.Spots(item)
if not (spots and #spots > 0) then
return
end
local total = 0
for _, spot in ipairs(spots) do
total = total + spot.got
end
ns.ItemTooltip.AddInfo(tooltip, L.FISHINGLOG_CAUGHT, format(L.FISHINGLOG_CAUGHT_TEXT, total,
where(spots[1]), spots[1].share * 100), "right", "white")
end

-- The log window.
local function percent(n, of)
return of > 0 and format("%d%%", n / of * 100 + 0.5) or "-"
end
function internal.Lines()
local lines = {}
local zones = {}
for zone, record in pairs(module.db.log) do
zones[#zones + 1] = { zone = zone, record = record }
end
sort(zones, function(a, b) return a.record.catches > b.record.catches end)
local rank = ns.Professions.Rank(ns.Professions.FISHING)
if ns.IsNumber(rank) then
lines[#lines + 1] = format(L.FISHINGLOG_SKILL, rank)
lines[#lines + 1] = " "
end
if #zones == 0 then
lines[#lines + 1] = L.FISHINGLOG_EMPTY
end
for _, z in ipairs(zones) do
local r = z.record
lines[#lines + 1] = format("|cffffd200%s|r  " .. L.FISHINGLOG_ZONE_LINE, z.zone, r.catches, r.casts, r.away,
r.skillups)
local pools = {}
for pool, p in pairs(r.pools) do
pools[#pools + 1] = { pool = pool, p = p }
end
sort(pools, function(a, b) return a.p.catches > b.p.catches end)
for _, entry in ipairs(pools) do
local items = {}
for id, count in pairs(entry.p.items) do
items[#items + 1] = { id = id, count = count }
end
sort(items, function(a, b) return a.count > b.count end)
local parts = {}
for i = 1, math.min(#items, 6) do
local name = _G.C_Item.GetItemNameByID(items[i].id) or ("#" .. items[i].id)
parts[#parts + 1] = format("%s %s", name, percent(items[i].count, entry.p.catches))
end
lines[#lines + 1] = format("   %s (%d): |cffbbbbbb%s|r", entry.pool == OPEN_WATER and L.FISHINGLOG_OPEN_WATER
or entry.pool, entry.p.catches, concat(parts, ", "))
end
end
return lines
end
local window
local function redraw()
if window and window:IsShown() then
window.text:SetText(concat(internal.Lines(), "\n"))
window.child:SetHeight(window.text:GetStringHeight() + 10)
end
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteFishingLog", L.FISHINGLOG_TITLE, {
width = 460, height = 420, resize = { 320, 200, 900, 900 },
layout = function() return module.db.window end,
})
local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 14, -64)
scroll:SetPoint("BOTTOMRIGHT", -32, 12)
window.child = CreateFrame("Frame", nil, scroll)
window.child:SetSize(400, 400)
scroll:SetScrollChild(window.child)
window.text = window.child:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
window.text:SetPoint("TOPLEFT", 4, -4)
window.text:SetJustifyH("LEFT")
window.text:SetSpacing(3)
scroll:SetScript("OnSizeChanged", function(_, width)
if ns.IsNumber(width) then
window.child:SetWidth(width)
window.text:SetWidth(width - 8)
end
end)
window:SetScript("OnShow", redraw)
window:Hide()
end
function module.Toggle()
if not window then
makeWindow()
end
window:SetShown(not window:IsShown())
end
module.actions = {
{ name = L.FISHINGLOG_OPEN, button = L.FISHINGLOG_OPEN_BUTTON, description = L.FISHINGLOG_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.FISHINGLOG_MACRO_WHAT, "Fishing Log - MFS", "INV_Fishingpole_02", "/fishlog"),
{ name = L.FISHINGLOG_RESET, button = L.FISHINGLOG_RESET_BUTTON, description = L.FISHINGLOG_RESET_DESC,
confirm = L.FISHINGLOG_RESET_CONFIRM, fn = function()
_G.wipe(module.db.log)
redraw()
end },
}
function module:OnEnable()
self:On("LOOT_OPENED", function() onLoot() redraw() end)
self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onCast)
self:On("UI_ERROR_MESSAGE", onMessage)
self:On("UI_INFO_MESSAGE", onMessage)
self:On("SKILL_LINES_CHANGED", onSkills)
self:On("PLAYER_ENTERING_WORLD", onSkills)
ns.ItemTooltip.OnInfo(onTooltip, self)
ns.Slash.Add("MFSFISHLOG", "/fishlog", function() module.Toggle() end, L.FISHINGLOG_SLASH_HELP)
lastRank = nil
onSkills()
end
function module:OnDisable()
ns.Slash.Remove("MFSFISHLOG", "/fishlog")
if window then
window:Hide()
end
end
