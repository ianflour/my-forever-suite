local _, ns = ...
-- Farm: a farming session on a small panel: how long you've farmed, the gold and items you've
-- looted and what the items are worth (auction house or vendor), all of it per hour, the
-- creatures you've killed, and the instances you've entered against the game's limit per hour
-- and per day, with a button to reset them. Sessions start by themselves when you enter an
-- instance (or by hand) and the last ones are kept per character.
local _G, ipairs, pairs, type, format, floor, max, min, sort, time =
_G, ipairs, pairs, type, string.format, math.floor, math.max, math.min, table.sort, time
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local module = ns.NewModule("Farm", L.FARM_DESC, {
enabled = false,
autoStart = true,
valueBy = "best",
minQuality = 0,
topItems = 5,
announce = true,
scale = 100,
hidden = false,
session = {},
history = {},
runs = {},
})
module.title = L.FARM_TITLE
module.category = "items"
module.added = "1.12.0"
module.perCharacter = { session = true, history = true, runs = true }
module.options = {
{ key = "autoStart", name = L.FARM_AUTOSTART, description = L.FARM_AUTOSTART_DESC },
{ key = "valueBy", name = L.FARM_VALUE, description = L.FARM_VALUE_DESC, choices = {
{ "best", L.FARM_VALUE_BEST }, { "auction", L.FARM_VALUE_AUCTION }, { "vendor", L.FARM_VALUE_VENDOR },
} },
{ key = "minQuality", name = L.FARM_QUALITY, description = L.FARM_QUALITY_DESC, choices = {
{ 0, L.FARM_QUALITY_ALL }, { 1, L.FARM_QUALITY_COMMON }, { 2, L.FARM_QUALITY_UNCOMMON },
} },
{ key = "topItems", name = L.FARM_TOP, description = L.FARM_TOP_DESC, min = 0, max = 10, step = 1, format = "%d" },
{ key = "announce", name = L.FARM_ANNOUNCE, description = L.FARM_ANNOUNCE_DESC, section = L.FARM_SECTION_INSTANCES },
}
module.internal = {}
local internal = module.internal
local HOUR, DAY, HISTORY = 3600, 86400, 20
-- WoW Forever's instance limit: 5 instances an hour (since the hotfix of 20 November 2026; it was
-- 10). No daily limit has been announced, so today's runs are only counted, not capped.
local PER_HOUR = 5
internal.PER_HOUR = PER_HOUR

-- The session: { since (running since, or nil when paused), elapsed (seconds before that), money,
-- items = { [itemID] = { count, value } }, kills, zone, started }.
local function session()
return module.db.session
end
function internal.Running()
return session().since ~= nil
end
function internal.Elapsed(now)
local s = session()
return (s.elapsed or 0) + (s.since and max(0, (now or time()) - s.since) or 0)
end
function internal.HasData()
local s = session()
return (s.money or 0) > 0 or (s.kills or 0) > 0 or next(s.items or {}) ~= nil or (s.elapsed or 0) > 0
end
-- What one item is worth: auction (after the cut) or vendor, by the setting. Soulbound items only
-- sell to a vendor.
function internal.Value(itemID)
local info = { _G.C_Item.GetItemInfo(itemID) }
local vendor = type(info[11]) == "number" and info[11] or 0
local bound = info[14] == 1
local by = module.db.valueBy
if by == "vendor" or bound then
return vendor
end
local auction = ns.Prices.Auction(itemID)
auction = type(auction) == "number" and floor(ns.Prices.AfterCut(auction)) or nil
if by == "auction" then
return auction or vendor
end
return max(auction or 0, vendor)
end
function internal.Totals()
local s = session()
local itemsValue, count = 0, 0
for itemID, e in pairs(s.items or {}) do
local each = internal.Value(itemID)
e[2] = each
itemsValue = itemsValue + each * e[1]
count = count + e[1]
end
return s.money or 0, itemsValue, count
end
function internal.PerHour(amount, seconds)
if not seconds or seconds < 60 then
return nil
end
return floor(amount * HOUR / seconds)
end
-- The items worth most, all together: { itemID, count, total }.
function internal.Top(n)
local list = {}
for itemID, e in pairs(session().items or {}) do
list[#list + 1] = { itemID, e[1], internal.Value(itemID) * e[1] }
end
sort(list, function(a, b)
if a[3] ~= b[3] then
return a[3] > b[3]
end
return a[1] < b[1]
end)
for i = #list, n + 1, -1 do
list[i] = nil
end
return list
end
local changed
function internal.Start()
local s = session()
if not s.since then
s.since = time()
s.started = s.started or s.since
s.money, s.kills, s.items = s.money or 0, s.kills or 0, s.items or {}
end
changed()
end
function internal.Pause()
local s = session()
if s.since then
s.elapsed = internal.Elapsed()
s.since = nil
end
changed()
end
-- Ends the session (kept in the history when it had anything) and starts no new one.
function internal.Finish()
local s = session()
if internal.HasData() then
local money, items = internal.Totals()
local history = module.db.history
table.insert(history, 1, { started = s.started, seconds = internal.Elapsed(), money = money, items = items,
kills = s.kills or 0, zone = s.zone })
for i = #history, HISTORY + 1, -1 do
history[i] = nil
end
end
_G.wipe(s)
changed()
end
function internal.New()
internal.Finish()
internal.Start()
end

-- Loot and money: your own only (in a group, your share of the money).
function internal.OnLoot(event, text)
if not internal.Running() then
return
end
local r = ns.Loot.Parse(event, text)
if not r then
return
end
local s = session()
if r.kind == "money" then
if r.copper then
s.money = (s.money or 0) + r.copper
changed()
end
elseif r.kind == "item" and not r.who then
local itemID = _G.C_Item.GetItemInfoInstant(r.link)
local quality = select(3, _G.C_Item.GetItemInfo(r.link))
if itemID and (type(quality) ~= "number" or quality >= (module.db.minQuality or 0)) then
local e = s.items[itemID]
if not e then
e = { 0, 0 }
s.items[itemID] = e
end
e[1] = e[1] + (r.count or 1)
changed()
end
end
end
-- Kills: yours, your pet's and your group's, from the combat log.
local function mine(guid)
if not ns.IsText(guid, true) then
return false
end
if guid == _G.UnitGUID("player") or guid == _G.UnitGUID("pet") then
return true
end
for i = 1, 4 do
if guid == _G.UnitGUID("party" .. i) or guid == _G.UnitGUID("partypet" .. i) then
return true
end
end
return false
end
function internal.OnCombatLog()
local get = _G.CombatLogGetCurrentEventInfo
if not (get and internal.Running()) then
return
end
local _, sub, _, source = get()
if ns.IsText(sub) and sub == "PARTY_KILL" and mine(source) then
local s = session()
s.kills = (s.kills or 0) + 1
changed()
end
end

-- The combat log can be closed to addons (restricted): listen only while it's open, and again
-- when the restriction lifts.
local listening
local function syncCombatLog()
-- Without CombatLogGetCurrentEventInfo (missing on this client) the handler can't read a line:
-- don't take the combat log's hundreds of events a second just to drop them.
local want = _G.CombatLogGetCurrentEventInfo ~= nil and not ns.CombatLogRestricted()
if want == (listening == true) then
return
end
listening = want
if want then
module:On("COMBAT_LOG_EVENT_UNFILTERED", internal.OnCombatLog)
else
module:Off("COMBAT_LOG_EVENT_UNFILTERED", internal.OnCombatLog)
end
end
internal.SyncCombatLog = syncCombatLog

-- Instances: each new run counts against the limit; going back into the same one doesn't, until
-- it's reset (or it's been empty an hour).
local here
function internal.Runs(now)
now = now or time()
local runs = module.db.runs
for i = #runs, 1, -1 do
if now - runs[i].t >= DAY then
table.remove(runs, i)
end
end
local hour, oldest = 0, nil
for _, run in ipairs(runs) do
if now - run.t < HOUR then
hour = hour + 1
oldest = oldest and min(oldest, run.t) or run.t
end
end
return hour, #runs, oldest and (oldest + HOUR - now) or nil
end
function internal.Entered(name, now)
now = now or time()
local runs = module.db.runs
local last = runs.last
if last and last.name == name and not last.reset and now - (last.left or now) < HOUR then
last.left = nil
here = name
return false
end
runs[#runs + 1] = { t = now, name = name }
runs.last = { name = name }
here = name
local hour, day = internal.Runs(now)
if module.db.announce and hour >= PER_HOUR - 1 then
ns.Print(format(L.FARM_LIMIT_NEAR, hour, PER_HOUR, day))
end
return true
end
function internal.Left(now)
local last = module.db.runs.last
if here and last and last.name == here then
last.left = now or time()
end
here = nil
end
function internal.WasReset(name)
local last = module.db.runs.last
if last and (not name or last.name == name) then
last.reset = true
end
end
local function zoneChanged()
local inside, kind = _G.IsInInstance()
if ns.IsTrue(inside) and (kind == "party" or kind == "raid") then
local name = _G.GetInstanceInfo()
if ns.IsText(name) and name ~= here then
if here then
internal.Left()
end
internal.Entered(name)
local s = session()
if module.db.autoStart and not internal.Running() then
if internal.HasData() and s.zone ~= name then
internal.Finish()
end
internal.Start()
end
session().zone = name
end
elseif here then
internal.Left()
end
changed()
end
local resetPattern
local answered = true
local function onSystem(_, text)
if not ns.IsText(text, true) then
return
end
for _, key in ipairs({ "INSTANCE_RESET_FAILED", "INSTANCE_RESET_FAILED_OFFLINE", "INSTANCE_RESET_FAILED_ZONING", "INSTANCE_RESET_SUCCESS" }) do
local template = _G[key]
if type(template) == "string" and text:match("^" .. ns.Text.FormatPattern(template, true) .. "$") then
answered = true
end
end
local template = _G.INSTANCE_RESET_SUCCESS
if type(template) ~= "string" then
return
end
resetPattern = resetPattern or ("^" .. ns.Text.FormatPattern(template, true) .. "$")
local name = text:match(resetPattern)
if name then
internal.WasReset(name)
changed()
end
end
function internal.ResetInstances()
local inside = _G.IsInInstance()
if ns.IsTrue(inside) then
ns.Print(L.FARM_RESET_INSIDE)
return false
end
if _G.IsInGroup and _G.IsInGroup() and _G.UnitIsGroupLeader and not _G.UnitIsGroupLeader("player") then
ns.Print(L.FARM_RESET_LEADER)
return false
end
answered = false
_G.ResetInstances()
-- The game says nothing when there was nothing to reset: say it here.
_G.C_Timer.After(2, function()
if not answered then
answered = true
ns.Print(L.FARM_RESET_NONE)
end
end)
return true
end
local function onForbidden(_, addon, fn)
if type(fn) == "string" and fn:find("ResetInstances", 1, true) then
answered = true
ns.Print(L.FARM_RESET_BLOCKED)
end
end

-- The panel.
local panel, lines, itemRows = nil, {}, {}
local function text(seconds)
seconds = floor(seconds or 0)
local h, m, sec = floor(seconds / HOUR), floor(seconds % HOUR / 60), seconds % 60
return h > 0 and format("%d:%02d:%02d", h, m, sec) or format("%d:%02d", m, sec)
end
internal.Clock = text
local function money(copper)
return ns.Money(copper or 0)
end
local function perHourText(amount, seconds)
local rate = internal.PerHour(amount, seconds)
return rate and ("  |cff9d9d9d" .. format(L.FARM_RATE, money(rate)) .. "|r") or ""
end
-- The panel's lines: { left, right }.
function internal.Lines(now)
now = now or time()
local seconds = internal.Elapsed(now)
local cash, itemsValue, count = internal.Totals()
local s = session()
local out = {}
out[#out + 1] = { (internal.Running() and "|cff40ff40" or "|cffffd200") .. (s.zone or L.FARM_TITLE) .. "|r",
text(seconds) .. (internal.Running() and "" or " |cff9d9d9d" .. L.FARM_PAUSED .. "|r") }
out[#out + 1] = { L.FARM_GOLD, money(cash) .. perHourText(cash, seconds) }
out[#out + 1] = { format(L.FARM_ITEMS, count), money(itemsValue) .. perHourText(itemsValue, seconds) }
out[#out + 1] = { L.FARM_TOTAL, money(cash + itemsValue) .. perHourText(cash + itemsValue, seconds) }
out[#out + 1] = { L.FARM_KILLS, tostring(s.kills or 0) }
local hour, day, wait = internal.Runs(now)
local full = hour >= PER_HOUR
out[#out + 1] = { L.FARM_INSTANCES, (full and "|cffff4040" or "") .. format("%d/%d", hour, PER_HOUR) .. (full and "|r" or "")
.. (full and wait and ("  " .. format(L.FARM_NEXT, text(wait))) or "") .. "  |cff9d9d9d" .. format(L.FARM_TODAY, day) .. "|r" }
return out
end
local function line(i)
local row = lines[i]
if not row then
row = {
left = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"),
right = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"),
}
row.left:SetPoint("TOPLEFT", 10, -8 - (i - 1) * 15)
row.right:SetPoint("TOPRIGHT", i == 1 and -26 or -10, -8 - (i - 1) * 15) -- the first line leaves room for the close button
row.right:SetJustifyH("RIGHT")
row.left:SetWordWrap(false)
row.right:SetWordWrap(false)
lines[i] = row
end
return row
end
local function itemRow(i)
local row = itemRows[i]
if not row then
row = CreateFrame("Button", nil, panel)
row:SetHeight(15)
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(13, 13)
row.icon:SetPoint("LEFT", 0, 0)
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.value:SetPoint("RIGHT", 0, 0)
row.name:SetPoint("RIGHT", row.value, "LEFT", -6, 0)
row:SetScript("OnEnter", function(self)
if self.itemID then
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
GameTooltip:SetItemByID(self.itemID)
GameTooltip:Show()
end
end)
row:SetScript("OnLeave", function() GameTooltip:Hide() end)
itemRows[i] = row
end
return row
end
local WIDTH = 276
-- Buttons grow to their label (other languages, "Pause" vs "Start") but never below their old size.
local function fit(b)
local fs = b.GetFontString and b:GetFontString()
if fs then
b:SetWidth(max(b.minWidth, ns.Text.Width(fs) + 20))
end
end
function internal.Draw()
if not panel then
return
end
local list = internal.Lines()
-- The panel widens to its widest line (long zone names, "5/5 next in 45:12 3 today") so the
-- left and right columns never run into each other.
local width = WIDTH
for i, entry in ipairs(list) do
local row = line(i)
row.left:SetText(entry[1])
row.right:SetText(entry[2])
row.left:Show()
row.right:Show()
width = max(width, 10 + ns.Text.Width(row.left) + 12 + ns.Text.Width(row.right) + (i == 1 and 26 or 10))
end
local y = 8 + #list * 15 + 4
local top = internal.Top(module.db.topItems or 0)
for i, entry in ipairs(top) do
local row = itemRow(i)
local name, _, quality, _, _, _, _, _, _, icon = _G.C_Item.GetItemInfo(entry[1])
row.itemID = entry[1]
row.icon:SetTexture(icon or 134400)
local color = quality and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[quality]
row.name:SetText(format("%s%s|r x%d", color and color.hex or "|cffffffff", name or ("#" .. entry[1]), entry[2]))
row.value:SetText(money(entry[3]))
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 10, -y)
row:SetPoint("TOPRIGHT", -10, -y)
row:Show()
y = y + 15
end
for i = #top + 1, #itemRows do
itemRows[i]:Hide()
end
panel.start:SetText(internal.Running() and L.FARM_PAUSE or L.FARM_START)
fit(panel.start)
panel.start:ClearAllPoints()
panel.start:SetPoint("TOPLEFT", 8, -y - 4)
width = max(width, 8 + panel.start:GetWidth() + 4 + panel.new:GetWidth() + 4 + panel.reset:GetWidth() + 8)
panel:SetSize(width, y + 32)
end
local function menu(_, root)
root:CreateTitle(L.FARM_TITLE)
root:CreateButton(internal.Running() and L.FARM_PAUSE or L.FARM_START, function()
if internal.Running() then internal.Pause() else internal.Start() end
end)
root:CreateButton(L.FARM_NEW, function() internal.New() end)
root:CreateButton(L.FARM_RESET, function() internal.ResetInstances() end)
local history = module.db.history
if history[1] then
root:CreateDivider()
root:CreateTitle(L.FARM_HISTORY)
for i = 1, min(#history, 10) do
local h = history[i]
local total = (h.money or 0) + (h.items or 0)
local label = format("%s  %s  %s", h.zone or "?", text(h.seconds), money(total))
local rate = internal.PerHour(total, h.seconds)
root:CreateButton(rate and (label .. "  " .. format(L.FARM_RATE, money(rate))) or label, function() end)
end
end
end
local function button(label, fn, width, tip)
local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
b:SetSize(width or 74, 20)
if tip then
b:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_TOP")
GameTooltip:SetText(label)
GameTooltip:AddLine(tip, 1, 1, 1, true)
GameTooltip:Show()
end)
b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
b:SetText(label)
b:SetScript("OnClick", fn)
b.minWidth = width or 74
fit(b)
return b
end
local function makePanel()
panel = CreateFrame("Frame", "MyForeverSuiteFarm", UIParent)
panel:SetFrameStrata("MEDIUM")
panel:SetClampedToScreen(true)
panel:EnableMouse(true)
local box = ns.Frames.TooltipBox(panel)
box:SetAllPoints()
box:SetFrameLevel(max(0, panel:GetFrameLevel() - 1))
panel:SetScript("OnMouseUp", function(self, mouse)
if mouse == "RightButton" then
ns.Menus.Open(self, menu)
end
end)
panel.start = button(L.FARM_START, function()
if internal.Running() then internal.Pause() else internal.Start() end
end, 62)
panel.new = button(L.FARM_NEW, function() internal.New() end, 90, L.FARM_NEW_TIP)
panel.new:SetPoint("LEFT", panel.start, "RIGHT", 4, 0)
panel.reset = button(L.FARM_RESET, function() internal.ResetInstances() end, 100, L.FARM_RESET_TIP)
panel.reset:SetPoint("LEFT", panel.new, "RIGHT", 4, 0)
local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
close:SetSize(22, 22)
close:SetPoint("TOPRIGHT", 0, 0)
close:SetScript("OnClick", function()
module.db.hidden = true
panel:Hide()
end)
panel.close = close
panel:SetScript("OnUpdate", function(self, elapsed)
self.wait = (self.wait or 0) + elapsed
if self.wait >= 1 then
self.wait = 0
internal.Draw()
end
end)
panel:Hide()
end
local function place()
panel:ClearAllPoints()
if module.db.x and module.db.y then
ns.EditMode.Place(panel, module.db.x, module.db.y)
else
panel:SetPoint("RIGHT", UIParent, "RIGHT", -260, 80)
end
panel:SetScale((module.db.scale or 100) / 100)
end
local drawSoon = ns.Frames.Coalesce(function() internal.Draw() end, 0.3, module)
function changed()
if panel and panel:IsShown() then
drawSoon()
end
end
ns.Prices.OnChanged(function() changed() end)
function module.Toggle()
if not panel then
makePanel()
place()
end
module.db.hidden = panel:IsShown() or nil
panel:SetShown(not module.db.hidden)
internal.Draw()
end
local function slash(msg)
local word = (msg or ""):lower():match("^%s*(%S*)")
if word == "start" then
internal.Start()
elseif word == "stop" or word == "pause" then
internal.Pause()
elseif word == "new" then
internal.New()
elseif word == "reset" then
internal.ResetInstances()
else
module.Toggle()
end
end
module.actions = {
{ name = L.FARM_OPEN, button = L.FARM_OPEN_BUTTON, description = L.FARM_OPEN_DESC, fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.FARM_MACRO_WHAT, "Farm - MFS", "INV_Misc_Coin_02", "/farm"),
}
function module:OnEnable()
if not panel then
makePanel()
end
place()
panel:SetShown(not self.db.hidden)
internal.Draw()
ns.EditMode.Register(panel, L.FARM_TITLE, function(x, y)
module.db.x, module.db.y = x, y
end, {
reset = function()
module.db.x, module.db.y = nil, nil
place()
end,
scale = {
min = 50, max = 200, step = 10, format = "%d%%",
get = function() return module.db.scale or 100 end,
set = function(value)
module.db.scale = value
place()
end,
},
})
self:On("CHAT_MSG_LOOT", internal.OnLoot)
self:On("CHAT_MSG_MONEY", internal.OnLoot)
self:On("CHAT_MSG_SYSTEM", onSystem)
self:On("ADDON_ACTION_FORBIDDEN", onForbidden)
self:On("ADDON_ACTION_BLOCKED", onForbidden)
listening = nil
syncCombatLog()
if ns.HasEvent("ADDON_RESTRICTION_STATE_CHANGED") then
self:On("ADDON_RESTRICTION_STATE_CHANGED", syncCombatLog)
end
self:On("PLAYER_ENTERING_WORLD", syncCombatLog)
self:On("PLAYER_ENTERING_WORLD", zoneChanged)
self:On("ZONE_CHANGED_NEW_AREA", zoneChanged)
self:On("GET_ITEM_INFO_RECEIVED", changed)
ns.Slash.Add("MFSFARM", "/farm", slash, L.FARM_SLASH_HELP)
zoneChanged()
end
function module:OnDisable()
listening = nil
ns.Slash.Remove("MFSFARM", "/farm")
if panel then
ns.EditMode.Unregister(panel)
panel:Hide()
end
end
function module:OnOptionChanged()
internal.Draw()
end
