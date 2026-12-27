local _, ns = ...
-- Library: WoW Forever's library books. Each book is a quest that starts at a book somewhere in
-- the world and is handed in to a librarian: the first set to Owen Thadd (Undercity) / Garion
-- Wendell (Stormwind), where 10, 20 and 25 books complete the Friend of the Library quests; the
-- second set to Oran Snakewrithe (Undercity) / Jennea Cannon (Stormwind). The list of book quests
-- comes from QuestieDB's WoW Forever corrections; names, where each book lies and who takes it
-- come from QuestieDB in the game, and what you've done from the game. Reward item ids per tier
-- are facts checked against the Forever Library Scout addon's list.
local _G, ipairs, format, floor, max, min = _G, ipairs, string.format, math.floor, math.max, math.min
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local QuestieDB = ns.QuestieDB
local module = ns.NewModule("Library", L.LIBRARY_DESC, {
enabled = false,
mapPins = true,
hideDone = false,
window = {},
})
module.title = L.LIBRARY_TITLE
module.category = "quests"
module.added = "1.12.0"
QuestieDB.Require(module)
module.options = {
{ key = "mapPins", name = L.LIBRARY_MAP_PINS, description = L.LIBRARY_MAP_PINS_DESC, added = "1.12.0" },
{ key = "hideDone", name = L.LIBRARY_HIDE_DONE, description = L.LIBRARY_HIDE_DONE_DESC, added = "1.12.0" },
}
module.internal = {}
local internal = module.internal

-- [book quest] = the book in the world (a QuestieDB object). set = 2: the second librarian's books.
-- unconfirmed: not found on Forever (Ataeric's old spot; The Liminal and the Arcane lay in the
-- Nightmare), so listed but left out of the totals, the route and the map.
internal.BOOKS = {
{ 78124, 409496 }, { 78127, 409501 }, { 78142, 409562 }, { 78143, 409692 }, { 78145, 409700 },
{ 78146, 409717 }, { 78147, 409735 }, { 78148, 409731 }, { 78149, 409711 }, { 79091, 386691 },
{ 79092, 386759 }, { 79093, 408014 }, { 79094, 405149 }, { 79095, 405879 }, { 79096, 410299, unconfirmed = true },
{ 79097, 407566 }, { 79535, 421526 }, { 79947, 423895 }, { 79948, 423896 }, { 79949, 423897 },
{ 79950, 423898 }, { 79951, 423899 }, { 79952, 423900 }, { 79953, 423901 }, { 81947, 441247 },
{ 81949, 441248 }, { 81951, 441249, unconfirmed = true }, { 81952, 441250 }, { 81953, 441251 }, { 81954, 441252 },
{ 81955, 441253 }, { 81956, 441254 },
{ 84395, 463213, set = 2 }, { 84396, 463206, set = 2 }, { 84397, 463209, set = 2 }, { 84398, 463207, set = 2 },
{ 84399, 463214, set = 2 }, { 84400, 463208, set = 2 }, { 84401, 463212, set = 2 }, { 84402, 463211, set = 2 },
}
-- The librarians' own quests: how many books of their set each one wants (nil: not a count), and
-- the items you choose from.
internal.MILESTONES = {
{ 78150, 10, rewards = { 277203, 277204 } },
{ 79536, 20, rewards = { 281635, 281634 } },
{ 82208, 25, rewards = { 277254, 277258, 277260 } },
{ 97286 },
{ 84394, set = 2 },
}
internal.LIBRARIAN = { Horde = 211022, Alliance = 211033 }
internal.LIBRARIAN2 = { Horde = 7825, Alliance = 5497 }
local BOOK_ICON = "Interface\\Icons\\INV_Misc_Book_09"

local function flagged(questID)
local check = _G.C_QuestLog.IsQuestFlaggedCompleted
return check and ns.IsTrue(check(questID)) or false
end
local function inLog(questID)
local index = _G.C_QuestLog.GetLogIndexForQuestID
return index and ns.IsNumber(index(questID)) or false
end
local function mapName(mapID)
local info = mapID and _G.C_Map.GetMapInfo(mapID)
return info and info.name or nil
end
-- One book: { quest, object, name, state ("done", "log", "find"), spot = { map, x, y }, zone }.
function internal.Book(entry)
local questID, objectID = entry[1], entry[2]
local quest = QuestieDB.Quest(questID)
local object = QuestieDB.Object(objectID)
local spot = object and object.spawns and object.spawns[1]
local book = {
quest = questID, object = objectID, set = entry.set or 1, unconfirmed = entry.unconfirmed or nil,
name = ns.Quests.Title(questID) or (quest and quest.name) or (object and object.name) or ("#" .. questID),
state = flagged(questID) and "done" or inLog(questID) and "log" or "find",
}
if spot then
book.spot = { map = spot.uiMapID, x = spot.x, y = spot.y }
book.zone = mapName(spot.uiMapID)
elseif object and object.instances and object.instances[1] then
book.zone = L.LIBRARY_IN_DUNGEON
end
return book
end
-- The sorted list, the first set's books handed in, and { [set] = { done =, total = } } without
-- the unconfirmed books.
function internal.Books()
local list, sets = {}, { { done = 0, total = 0 }, { done = 0, total = 0 } }
for _, entry in ipairs(internal.BOOKS) do
local book = internal.Book(entry)
list[#list + 1] = book
if not book.unconfirmed then
local set = sets[book.set]
set.total = set.total + 1
if book.state == "done" then
set.done = set.done + 1
end
end
end
local ORDER = { log = 1, find = 2, done = 3 }
table.sort(list, function(a, b)
if a.state ~= b.state then
return ORDER[a.state] < ORDER[b.state]
end
if (a.zone or "~") ~= (b.zone or "~") then
return (a.zone or "~") < (b.zone or "~")
end
return a.name < b.name
end)
return list, sets[1].done, sets
end
-- done: books of the first set handed in; done2: of the second.
function internal.Milestones(done, done2)
local out = {}
for _, entry in ipairs(internal.MILESTONES) do
local quest = QuestieDB.Quest(entry[1])
local have = entry.set == 2 and (done2 or 0) or done
out[#out + 1] = {
quest = entry[1], books = entry[2], set = entry.set or 1, rewards = entry.rewards,
name = ns.Quests.Title(entry[1]) or (quest and quest.name) or ("#" .. entry[1]),
done = flagged(entry[1]), log = inLog(entry[1]),
ready = entry[2] and have >= entry[2] or false,
}
end
return out
end
local function itemName(itemID)
local C_Item = _G.C_Item
local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
if ns.IsText(name) and name ~= "" then
return name
end
if C_Item and C_Item.RequestLoadItemDataByID then
C_Item.RequestLoadItemDataByID(itemID)
end
return "#" .. itemID
end
internal.ItemName = itemName
-- set 2: the second set's librarian.
function internal.Librarian(set)
local side = _G.UnitFactionGroup("player")
local npcs = set == 2 and internal.LIBRARIAN2 or internal.LIBRARIAN
local npc = QuestieDB.Npc(npcs[side == "Horde" and "Horde" or "Alliance"])
local spot = npc and npc.spawns and npc.spawns[1]
return npc and npc.name or "?", spot
end
local function waypoint(spot, title)
if spot and spot.map then
return ns.WorldMap.SetWaypoint(spot.map, spot.x, spot.y, title)
end
return false
end
internal.Waypoint = waypoint
-- Where a map spot is in the world: its continent and yards.
local function world(map, x, y)
local toWorld = _G.C_Map.GetWorldPosFromMapPos
if not (map and toWorld and _G.CreateVector2D) then
return nil
end
local continent, pos = toWorld(map, _G.CreateVector2D(x, y))
if continent and pos then
return continent, pos.x, pos.y
end
end
-- The nearest book still to find (the player's continent first), or nil when none is left.
function internal.Nearest()
local pm, px, py = ns.WorldMap.PlayerPosition()
local pc, pwx, pwy = world(pm, px, py)
local best, bestDistance
for i, entry in ipairs(internal.BOOKS) do
if not entry.unconfirmed and not flagged(entry[1]) and not inLog(entry[1]) then
local book = internal.Book(entry)
if book.spot then
local c, wx, wy = world(book.spot.map, book.spot.x, book.spot.y)
local d
if pc and c == pc then
d = math.sqrt((wx - pwx) ^ 2 + (wy - pwy) ^ 2)
else
d = 1e9 + i
end
if not bestDistance or d < bestDistance then
best, bestDistance = book, d
end
end
end
end
return best
end
-- The route: a waypoint on the nearest book; picking it up moves the waypoint on to the next,
-- and when no book is left to find it goes to the librarian.
internal.routing = false
function internal.RouteNext()
local book = internal.Nearest()
if book then
waypoint(book.spot, book.name)
ns.Print(format(L.LIBRARY_ROUTE_NEXT, book.name, book.zone or "?"))
return book
end
internal.routing = false
local name, spot = internal.Librarian()
if spot then
waypoint({ map = spot.uiMapID, x = spot.x, y = spot.y }, name)
end
ns.Print(format(L.LIBRARY_ROUTE_DONE, name))
return nil
end
function internal.ToggleRoute()
internal.routing = not internal.routing
if internal.routing then
internal.RouteNext()
end
end
local function isBook(questID)
for _, entry in ipairs(internal.BOOKS) do
if entry[1] == questID then
return true
end
end
return false
end
internal.IsBook = isBook

-- What a book's state says; a book in the log names who takes it.
function internal.StateText(book)
if book.state == "log" then
return format(L.LIBRARY_STATE_LOG_TO, (internal.Librarian(book.set)))
end
return L["LIBRARY_STATE_" .. book.state:upper()]
end
-- Map pins on the books you haven't handed in.
local pinInfos = {}
local function fill(mapID, add)
for _, entry in ipairs(internal.BOOKS) do
if not entry.unconfirmed and not flagged(entry[1]) then
local book = internal.Book(entry)
if book.spot and book.spot.map == mapID then
local info = pinInfos[entry[1]] or { texture = BOOK_ICON, round = true, trim = true, size = 16, waypoint = true,
clickHint = L.LIBRARY_CLICK }
info.click = function() waypoint(book.spot, book.name) end
pinInfos[entry[1]] = info
info.title = book.name
info.lines = { { book.state == "log" and internal.StateText(book) or L.LIBRARY_STATE_FIND, 1, 0.82, 0 } }
add(book.spot.x, book.spot.y, info)
end
end
end
end
local layer = ns.MapPins.New(fill, { zonesOnly = true })
local function applyPins()
if module.enabled and module.db.mapPins then
layer:Enable()
layer:Refresh()
else
layer:Disable()
end
end

-- The window.
local window
local rows = {}
local ROW = 20
local offset = 0
local shown = {}
local COLORS = { done = { 0.25, 1, 0.25 }, log = { 1, 0.82, 0 }, find = { 0.85, 0.85, 0.85 } }
local MARK = { done = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t", log = "|TInterface\\GossipFrame\\ActiveQuestIcon:14|t",
find = "|TInterface\\GossipFrame\\AvailableQuestIcon:14|t" }
local redraw
local function rowFor(i)
local r = rows[i]
if r then
return r
end
r = CreateFrame("Button", nil, window.list)
r:SetHeight(ROW)
r:SetPoint("LEFT", 0, 0)
r:SetPoint("RIGHT", 0, 0)
r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
r.text:SetPoint("LEFT", 4, 0)
r.text:SetJustifyH("LEFT")
r.where = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
r.where:SetPoint("RIGHT", -4, 0)
r.text:SetPoint("RIGHT", r.where, "LEFT", -6, 0)
r.text:SetWordWrap(false)
local hover = r:CreateTexture(nil, "HIGHLIGHT")
hover:SetAllPoints()
hover:SetColorTexture(1, 1, 1, 0.08)
r:SetScript("OnClick", function(self)
if self.book then
waypoint(self.book.spot, self.book.name)
end
end)
r:SetScript("OnEnter", function(self)
local book = self.book
if not book then
return
end
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(book.name, 1, 1, 1)
GameTooltip:AddLine(internal.StateText(book), 1, 0.82, 0)
if book.unconfirmed then
GameTooltip:AddLine(L.LIBRARY_UNCONFIRMED, 1, 0.5, 0.25, true)
end
if book.spot then
GameTooltip:AddLine(format("%s %.1f, %.1f", book.zone or "?", book.spot.x * 100, book.spot.y * 100), 1, 1, 1)
GameTooltip:AddLine(L.LIBRARY_CLICK, 0.25, 1, 0.25)
end
GameTooltip:Show()
end)
r:SetScript("OnLeave", function() GameTooltip:Hide() end)
rows[i] = r
return r
end
function redraw()
if not (window and window:IsShown()) then
return
end
local books, _, sets = internal.Books()
local librarian, spot = internal.Librarian()
window.librarianSpot = spot
window.summary:SetText(format(L.LIBRARY_SUMMARY, sets[1].done, sets[1].total, librarian) .. "\n"
.. format(L.LIBRARY_SUMMARY2, sets[2].done, sets[2].total, (internal.Librarian(2))))
window.route:SetText(internal.routing and L.LIBRARY_ROUTE_STOP or L.LIBRARY_ROUTE)
local parts = {}
for _, m in ipairs(internal.Milestones(sets[1].done, sets[2].done)) do
local mark = m.done and "|cff40ff40" or m.ready and "|cffffd100" or "|cff999999"
local line = mark .. (m.books and format(L.LIBRARY_MILESTONE, m.books, m.name) or m.name)
.. (m.done and " " .. L.LIBRARY_DONE or m.ready and " " .. L.LIBRARY_READY or "") .. "|r"
if m.rewards and not m.done then
local names = {}
for i, itemID in ipairs(m.rewards) do
names[i] = itemName(itemID)
end
line = line .. " |cffb0b0b0" .. table.concat(names, ", ") .. "|r"
end
parts[#parts + 1] = line
end
window.milestones:SetText(table.concat(parts, "\n"))
wipe(shown)
for _, book in ipairs(books) do
if not (module.db.hideDone and book.state == "done") then
shown[#shown + 1] = book
end
end
local fits = max(1, floor((window.list:GetHeight() or 300) / ROW))
offset = max(0, min(offset, #shown - fits))
for i = 1, fits do
local book = shown[offset + i]
local r = rowFor(i)
r:ClearAllPoints()
r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
r:SetPoint("TOPRIGHT", 0, -(i - 1) * ROW)
if book then
r.book = book
local c = COLORS[book.state]
r.text:SetText(MARK[book.state] .. " " .. book.name .. (book.unconfirmed and " " .. L.LIBRARY_UNCONFIRMED_MARK or ""))
r.text:SetTextColor(c[1], c[2], c[3])
r.where:SetText(book.spot and format("%s %d, %d", book.zone or "?", floor(book.spot.x * 100 + 0.5),
floor(book.spot.y * 100 + 0.5)) or (book.zone or L.LIBRARY_NO_SPOT))
r:Show()
else
r.book = nil
r:Hide()
end
end
for i = fits + 1, #rows do
rows[i]:Hide()
end
end
internal.Redraw = function() redraw() end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteLibrary", L.LIBRARY_TITLE, {
width = 560, height = 560, resize = { 420, 360, 1000, 1100 },
layout = function() return module.db.window end,
})
window.summary = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
window.summary:SetPoint("TOPLEFT", 16, -66)
window.summary:SetPoint("RIGHT", -150, 0)
window.summary:SetJustifyH("LEFT")
window.librarian = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
window.librarian:SetSize(130, 22)
window.librarian:SetPoint("TOPRIGHT", -14, -62)
window.route = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
window.route:SetSize(130, 22)
window.route:SetPoint("TOP", window.librarian, "BOTTOM", 0, -4)
window.route:SetScript("OnClick", function()
internal.ToggleRoute()
redraw()
end)
window.route:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.LIBRARY_ROUTE, 1, 1, 1)
GameTooltip:AddLine(L.LIBRARY_ROUTE_DESC, 1, 0.82, 0, true)
GameTooltip:Show()
end)
window.route:SetScript("OnLeave", function() GameTooltip:Hide() end)
window.librarian:SetText(L.LIBRARY_GO)
window.librarian:SetScript("OnClick", function()
local name = internal.Librarian()
waypoint(window.librarianSpot and { map = window.librarianSpot.uiMapID, x = window.librarianSpot.x,
y = window.librarianSpot.y }, name)
end)
window.milestones = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
window.milestones:SetPoint("TOPLEFT", window.summary, "BOTTOMLEFT", 0, -8)
window.milestones:SetPoint("RIGHT", -16, 0)
window.milestones:SetJustifyH("LEFT")
window.inset = ns.Frames.Inset(window)
window.inset:SetPoint("TOPLEFT", window.milestones, "BOTTOMLEFT", -6, -8)
window.inset:SetPoint("BOTTOMRIGHT", -10, 34)
window.list = CreateFrame("Frame", nil, window.inset)
window.list:SetPoint("TOPLEFT", 4, -4)
window.list:SetPoint("BOTTOMRIGHT", -4, 4)
window.list:EnableMouseWheel(true)
window.list:SetScript("OnMouseWheel", function(_, delta)
offset = offset - delta * 3
redraw()
end)
window.hideDone = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
window.hideDone:SetSize(22, 22)
window.hideDone:SetPoint("BOTTOMLEFT", 12, 6)
local label = window.hideDone.Text or window.hideDone.text
if label then
label:SetText(L.LIBRARY_HIDE_DONE)
label:SetFontObject("GameFontHighlightSmall")
end
window.hideDone:SetScript("OnShow", function(self) self:SetChecked(module.db.hideDone and true or false) end)
window.hideDone:SetScript("OnClick", function(self)
ns.SetOption(module.name, "hideDone", self:GetChecked() and true or false)
end)
window.source = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
window.source:SetPoint("BOTTOMRIGHT", -24, 12)
window.source:SetText(L.LIBRARY_SOURCE)
window:SetScript("OnShow", redraw)
window:SetScript("OnSizeChanged", function()
if window:IsShown() then
redraw()
end
end)
window:Hide()
end
function module.Toggle()
if not window then
makeWindow()
end
window:SetShown(not window:IsShown())
end
local refreshSoon = ns.Frames.Coalesce(function()
redraw()
if module.enabled and module.db.mapPins then
layer:Refresh()
end
end, 0.5, module)
local redrawSoon = ns.Frames.Coalesce(function() redraw() end, 0.5, module)
module.actions = {
{ name = L.LIBRARY_OPEN, button = L.LIBRARY_OPEN_BUTTON, description = L.LIBRARY_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.LIBRARY_MACRO_WHAT, "Library - MFS", "INV_Misc_Book_09", "/library"),
}
function module:OnEnable()
self:On("QUEST_TURNED_IN", refreshSoon)
self:On("QUEST_ACCEPTED", function(_, questID)
if internal.routing and isBook(questID) then
internal.RouteNext()
end
refreshSoon()
end)
self:On("QUEST_REMOVED", refreshSoon)
-- Reward names arrive after the first look: redraw an open window, nothing else.
self:On("GET_ITEM_INFO_RECEIVED", function()
if window and window:IsShown() then
redrawSoon()
end
end)
ns.Slash.Add("MFSLIBRARY", "/library", function() module.Toggle() end, L.LIBRARY_SLASH_HELP)
QuestieDB.OnReady(applyPins)
end
function module:OnDisable()
ns.Slash.Remove("MFSLIBRARY", "/library")
layer:Disable()
if window then
window:Hide()
end
end
function module:OnOptionChanged()
if self.enabled then
applyPins()
redraw()
end
end
