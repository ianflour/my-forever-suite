local _, ns = ...
-- Sell or Keep: beside the auction house, every tradeable item in your bags sorted three ways.
-- Keep: a quest in your log needs it (QuestieDB), a recipe you know uses it, a Waylaid crate or
-- writ in your bags takes it, or a faction you haven't maxed takes it for reputation (Item Uses'
-- data). Sell: worth more at auction after the cut than at a vendor. Vendor: the rest.
local _G, ipairs, pairs, type, format, floor, max, sort = _G, ipairs, pairs, type, string.format, math.floor,
math.max, table.sort
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local QuestieDB = ns.QuestieDB
local module = ns.NewModule("SellOrKeep", L.SELLORKEEP_DESC, {
enabled = false,
margin = 20,
keepRecipes = true,
keepQuests = true,
keepWaylaid = true,
keepReputation = true,
shown = true,
})
module.title = L.SELLORKEEP_TITLE
module.category = "items"
module.added = "1.12.0"
module.options = {
{ key = "margin", name = L.SELLORKEEP_MARGIN, description = L.SELLORKEEP_MARGIN_DESC, min = 0, max = 200, step = 5,
format = "%d%%" },
{ key = "keepQuests", name = L.SELLORKEEP_QUESTS, description = L.SELLORKEEP_QUESTS_DESC },
{ key = "keepRecipes", name = L.SELLORKEEP_RECIPES, description = L.SELLORKEEP_RECIPES_DESC },
{ key = "keepWaylaid", name = L.SELLORKEEP_WAYLAID, description = L.SELLORKEEP_WAYLAID_DESC },
{ key = "keepReputation", name = L.SELLORKEEP_REPUTATION, description = L.SELLORKEEP_REPUTATION_DESC },
}
for _, option in ipairs(module.options) do
option.added = "1.12.0"
end
module.internal = {}
local internal = module.internal

local function uses()
local other = ns.modules.ItemUses
return other and other.internal
end
local function count(item)
return _G.C_Item.GetItemCount(item, true) or 0
end
local function itemName(id)
local name = _G.C_Item.GetItemNameByID(id)
return ns.IsText(name, true) and name or ("item:" .. id)
end
local function knows(spell)
local fn = _G.IsPlayerSpell or _G.IsSpellKnown
return fn and ns.IsTrue(fn(spell)) or false
end

-- Items quests in your log still need: item id -> quest title.
function internal.QuestItems()
local need = {}
if not (QuestieDB.IsReady and QuestieDB.IsReady()) then
return need
end
local Q = _G.C_QuestLog
for i = 1, (Q.GetNumQuestLogEntries()) do
local info = Q.GetInfo(i)
local questID = type(info) == "table" and not info.isHeader and info.questID
if type(questID) == "number" and questID > 0 then
local quest = QuestieDB.Quest(questID)
for _, objective in ipairs(quest and quest.objectives or {}) do
if objective.kind == "item" and objective.id then
need[objective.id] = ns.IsText(info.title, true) and info.title or quest.name
end
end
for _, item in ipairs(quest and quest.requiredSourceItems or {}) do
need[item] = need[item] or quest.name
end
end
end
return need
end
-- Why to keep an item, or nil: a short reason and the details for its tooltip.
function internal.KeepReason(item, questItems)
local db = module.db
if db.keepQuests and questItems[item] then
return format(L.SELLORKEEP_WHY_QUEST, questItems[item])
end
local data = uses()
if not data then
return nil
end
if db.keepWaylaid then
local crates = data.crates and data.crates[item]
for i = 1, crates and #crates or 0, 2 do
if count(crates[i]) > 0 then
return format(L.SELLORKEEP_WHY_CRATE, itemName(crates[i]))
end
end
for _, writ in ipairs(data.writs and data.writs[item] or {}) do
if count(writ) > 0 then
return format(L.SELLORKEEP_WHY_WRIT, itemName(writ))
end
end
end
if db.keepRecipes and data.Recipes then
for _, group in ipairs(data.Recipes(item, true)) do
local known = 0
for _, recipe in ipairs(group.list) do
if knows(recipe.spell) then
known = known + 1
end
end
if known > 0 then
return format(L.SELLORKEEP_WHY_RECIPE, group.name, known)
end
end
end
if db.keepReputation then
local reps = data.reps and data.reps[item]
local R = _G.C_Reputation
for i = 1, reps and #reps or 0, 2 do
local faction = R and R.GetFactionDataByID and R.GetFactionDataByID(reps[i])
if type(faction) == "table" and ns.IsText(faction.name, true) and (faction.reaction or 0) < 8 then
return format(L.SELLORKEEP_WHY_REP, faction.name)
end
end
end
return nil
end
-- Every tradeable item in your bags, one row per item: { item, count, bag, slot, verdict
-- ("keep", "sell", "vendor"), reason, each (copper a unit the verdict gets), value }.
function internal.Rows()
local byItem, list = {}, {}
ns.Bags.Each(function(bag, slot, info)
local item = type(info) == "table" and info.itemID
if item and not ns.IsTrue(info.isBound) and not ns.IsTrue(info.hasNoValue) then
local row = byItem[item]
if not row then
row = { item = item, count = 0, bag = bag, slot = slot, icon = info.iconFileID, quality = info.quality }
byItem[item] = row
list[#list + 1] = row
end
row.count = row.count + (info.stackCount or 1)
end
end)
local questItems = internal.QuestItems()
local margin = 1 + (module.db.margin or 0) / 100
for _, row in ipairs(list) do
local auction = ns.Prices.Auction(row.item)
local vendor = ns.Prices.Vendor(row.item) or 0
local afterCut = auction and ns.Prices.AfterCut(auction) or nil
row.auction, row.vendor = auction, vendor
local reason = internal.KeepReason(row.item, questItems)
if reason then
row.verdict, row.reason, row.each = "keep", reason, max(afterCut or 0, vendor)
elseif afterCut and afterCut > vendor * margin then
row.verdict, row.each = "sell", afterCut
row.reason = vendor > 0 and format(L.SELLORKEEP_WHY_SELL, floor(afterCut / vendor * 10 + 0.5) / 10)
or L.SELLORKEEP_WHY_SELL_ONLY
elseif vendor > 0 then
row.verdict, row.each = "vendor", vendor
row.reason = afterCut and L.SELLORKEEP_WHY_VENDOR or L.SELLORKEEP_WHY_NO_PRICE
else
row.verdict, row.each = "keep", 0
row.reason = L.SELLORKEEP_WHY_NO_VALUE
end
row.value = (row.each or 0) * row.count
end
local ORDER = { sell = 1, vendor = 2, keep = 3 }
sort(list, function(a, b)
if a.verdict ~= b.verdict then
return ORDER[a.verdict] < ORDER[b.verdict]
end
if a.value ~= b.value then
return a.value > b.value
end
return a.item < b.item
end)
return list
end

-- The panel.
local panel, reopen
local rows = {}
local ROW, ICON = 22, 18
local COLORS = { sell = { 0.25, 1, 0.25 }, vendor = { 1, 0.82, 0 }, keep = { 0.5, 0.75, 1 } }
local offset = 0
local data = {}
local function onRowClick(self, mouse)
local row = self.row
if not row then
return
end
if _G.IsModifiedClick and _G.IsModifiedClick("CHATLINK") then
local link = select(2, _G.C_Item.GetItemInfo(row.item))
if link and _G.ChatEdit_InsertLink then
_G.ChatEdit_InsertLink(link)
end
return
end
-- Pick the stack up, to drop on the auction house's sell slot.
if mouse == "LeftButton" and not _G.InCombatLockdown() and _G.C_Container.PickupContainerItem then
_G.C_Container.PickupContainerItem(row.bag, row.slot)
end
end
local function onRowEnter(self)
local row = self.row
if not row then
return
end
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetItemByID(row.item)
GameTooltip:AddLine(" ")
local c = COLORS[row.verdict]
GameTooltip:AddLine(L["SELLORKEEP_" .. row.verdict:upper()] .. ": " .. row.reason, c[1], c[2], c[3], true)
if row.auction then
GameTooltip:AddDoubleLine(L.SELLORKEEP_AUCTION, ns.Money(floor(ns.Prices.AfterCut(row.auction))), 1, 1, 1, 1, 1, 1)
end
if row.vendor and row.vendor > 0 then
GameTooltip:AddDoubleLine(L.SELLORKEEP_VENDOR_PRICE, ns.Money(row.vendor), 1, 1, 1, 1, 1, 1)
end
GameTooltip:AddLine(L.SELLORKEEP_HINT, 0.6, 0.6, 0.6)
GameTooltip:Show()
end
local function newRow(i)
local r = CreateFrame("Button", nil, panel.list)
r:SetHeight(ROW)
r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
r:SetPoint("RIGHT", panel.list, "RIGHT", 0, 0)
r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
r.icon = r:CreateTexture(nil, "ARTWORK")
r.icon:SetSize(ICON, ICON)
r.icon:SetPoint("LEFT", 2, 0)
r.value = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.value:SetPoint("RIGHT", -4, 0)
r.verdict = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
r.verdict:SetPoint("RIGHT", r.value, "LEFT", -8, 0)
r.verdict:SetWidth(50)
r.verdict:SetJustifyH("LEFT")
r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.name:SetPoint("LEFT", r.icon, "RIGHT", 4, 0)
r.name:SetPoint("RIGHT", r.verdict, "LEFT", -4, 0)
r.name:SetJustifyH("LEFT")
r.name:SetWordWrap(false)
local hover = r:CreateTexture(nil, "HIGHLIGHT")
hover:SetAllPoints()
hover:SetColorTexture(1, 1, 1, 0.08)
r:SetScript("OnClick", onRowClick)
r:SetScript("OnEnter", onRowEnter)
r:SetScript("OnLeave", function() GameTooltip:Hide() end)
rows[i] = r
return r
end
local function draw()
if not (panel and panel:IsShown()) then
return
end
local fits = max(1, floor((panel.list:GetHeight() or 300) / ROW))
offset = max(0, math.min(offset, #data - fits))
for i = 1, fits do
local row = data[offset + i]
local r = rows[i] or newRow(i)
if row then
r.row = row
r.icon:SetTexture(row.icon or _G.C_Item.GetItemIconByID(row.item))
local quality = row.quality and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[row.quality]
local name = itemName(row.item)
r.name:SetText((quality and quality.hex or "") .. name .. "|r" .. (row.count > 1 and (" x" .. row.count) or ""))
local c = COLORS[row.verdict]
r.verdict:SetText(L["SELLORKEEP_" .. row.verdict:upper()])
r.verdict:SetTextColor(c[1], c[2], c[3])
r.value:SetText(row.value > 0 and ns.Money(floor(row.value)) or "")
r:Show()
else
r.row = nil
r:Hide()
end
end
for i = fits + 1, #rows do
rows[i]:Hide()
end
local totals = { sell = 0, vendor = 0, keep = 0 }
local counts = { sell = 0, vendor = 0, keep = 0 }
for _, row in ipairs(data) do
totals[row.verdict] = totals[row.verdict] + row.value
counts[row.verdict] = counts[row.verdict] + 1
end
panel.summary:SetText(format(L.SELLORKEEP_SUMMARY, counts.sell, ns.Money(floor(totals.sell)), counts.vendor,
ns.Money(floor(totals.vendor)), counts.keep))
panel.empty:SetShown(#data == 0)
end
local function refresh()
if panel and panel:IsShown() then
data = internal.Rows()
draw()
end
end
internal.Refresh = refresh
local refreshSoon = ns.Frames.Coalesce(refresh, 0.3, module)
-- Beside the auction house, lined up with the other modules' panels (Waylaid Crates).
local function dock()
ns.Dock.Layout(_G.AuctionHouseFrame)
end
local function makePanel(ah)
panel = CreateFrame("Frame", "MyForeverSuiteSellOrKeep", ah)
panel:SetWidth(330)
panel:EnableMouse(true)
-- Its frame: the same dark box with a border as the Waylaid Crates panel beside it. (StyleBox on
-- the bare panel did nothing: it only styles a box made by StyledBox.)
panel.box = ns.Frames.StyledBox(panel)
panel.box:SetAllPoints()
ns.Frames.StyleBox(panel.box, true, 92)
panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
panel.title:SetPoint("TOPLEFT", 12, -10)
panel.title:SetText(L.SELLORKEEP_TITLE)
panel.close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
panel.close:SetPoint("TOPRIGHT", 2, 2)
panel.close:SetScript("OnClick", function()
module.db.shown = false
panel:Hide()
reopen:Show()
end)
panel.summary = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
panel.summary:SetPoint("TOPLEFT", 12, -32)
panel.summary:SetPoint("RIGHT", -12, 0)
panel.summary:SetJustifyH("LEFT")
-- One line: a wrapped second line would run over the list below it.
panel.summary:SetWordWrap(false)
panel.list = CreateFrame("Frame", nil, panel)
panel.list:SetPoint("TOPLEFT", 10, -54)
panel.list:SetPoint("BOTTOMRIGHT", -10, 28)
panel.list:EnableMouseWheel(true)
panel.list:SetScript("OnMouseWheel", function(_, delta)
offset = offset - delta * 3
draw()
end)
panel.empty = panel:CreateFontString(nil, "OVERLAY", "GameFontDisable")
panel.empty:SetPoint("CENTER", panel.list)
panel.empty:SetText(L.SELLORKEEP_EMPTY)
panel.note = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
panel.note:SetPoint("BOTTOMLEFT", 12, 10)
panel.note:SetPoint("RIGHT", -12, 0)
panel.note:SetJustifyH("LEFT")
panel.note:SetText(L.SELLORKEEP_NOTE)
panel:SetScript("OnShow", refresh)
panel:SetScript("OnSizeChanged", draw)
reopen = CreateFrame("Button", nil, ah, "UIPanelButtonTemplate")
reopen:SetSize(110, 22)
reopen:SetText(L.SELLORKEEP_TITLE)
reopen:SetScript("OnClick", function()
module.db.shown = true
reopen:Hide()
dock()
panel:Show()
end)
ns.Dock.Side(ah, panel)
ns.Dock.Below(ah, reopen)
end
local function setup()
local ah = _G.AuctionHouseFrame
if not ah then
return
end
if not panel then
makePanel(ah)
module:HookScript(ah, "OnShow", function()
if module.enabled then
dock()
refreshSoon()
end
end)
end
dock()
panel:SetShown(module.db.shown)
reopen:SetShown(not module.db.shown)
end
function module:OnEnable()
ns.AddOns.WhenLoaded("Blizzard_AuctionHouseUI", setup)
self:On("BAG_UPDATE_DELAYED", refreshSoon)
self:On("QUEST_LOG_UPDATE", refreshSoon)
end
ns.Prices.OnChanged(function()
if module.enabled then
refreshSoon()
end
end)
function module:OnDisable()
ns.AddOns.Cancel("Blizzard_AuctionHouseUI", setup)
if panel then
panel:Hide()
reopen:Hide()
end
end
function module:OnOptionChanged()
refreshSoon()
end
