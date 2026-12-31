local _, ns = ...
-- Darkmoon Decks: beside the auction house, what each Darkmoon Card trinket costs you right now. The trinkets
-- are soulbound (a deck's turn-in at the Faire gives one), so the cost is the cheaper of buying the finished
-- deck or the cards you're missing; cards and decks you or your other characters have count as free.
-- Prices: the suite's price source (Auctionator when it's installed). A click puts what to buy on an
-- Auctionator shopping list.
local ipairs, format, concat, pcall, type, sort, min = ipairs, string.format, table.concat, pcall, type, table.sort,
math.min
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local module = ns.NewModule("DarkmoonDecks", L.DARKMOONDECKS_DESC, {
enabled = false,
windowHidden = false,
})
module.title = L.DARKMOONDECKS_TITLE
module.category = "items"
module.added = "1.52.0"
module.loadWhen = "auction"
module.internal = {}
local internal = module.internal

-- trinket, deck (both the old and the new deck item: combining the cards makes either), cards Ace to Eight
local DECKS = {
{ trinket = 19288, decks = { 19228, 235278 }, cards = { 19227, 19230, 19231, 19232, 19233, 19234, 19235, 19236 } },
{ trinket = 19287, decks = { 19257, 235277 }, cards = { 19258, 19259, 19260, 19261, 19262, 19263, 19264, 19265 } },
{ trinket = 19289, decks = { 19267, 235276 }, cards = { 19268, 19269, 19270, 19271, 19272, 19273, 19274, 19275 } },
{ trinket = 19290, decks = { 19277, 235275 }, cards = { 19276, 19278, 19279, 19280, 19281, 19282, 19283, 19284 } },
}
internal.DECKS = DECKS

local function price(id)
local ok, copper = pcall(ns.Prices.Auction, id)
return ok and type(copper) == "number" and copper > 0 and copper or nil
end
internal.price = price

-- How many of an item you have (bags, bank) and your other characters have (Syndicator, else Alt Items).
local function altCount(id)
local api = _G.Syndicator and _G.Syndicator.API
if api and api.GetInventoryInfoByItemID then
local ok, info = pcall(api.GetInventoryInfoByItemID, id, true, false)
if ok and type(info) == "table" and type(info.characters) == "table" then
local me, list = _G.UnitName("player"), {}
for _, c in ipairs(info.characters) do
local n = (c.bags or 0) + (c.bank or 0) + (c.mail or 0)
if n > 0 and c.character ~= me then
list[#list + 1] = c.character
end
end
return list
end
end
local alt = ns.modules and ns.modules.AltItems
if alt and alt.enabled and alt.internal and alt.internal.Holders then
local ok, holders = pcall(alt.internal.Holders, id, true)
if ok and type(holders) == "table" then
local list = {}
for _, h in ipairs(holders) do
list[#list + 1] = (h.key or "?"):match("^([^%-]+)") or h.key
end
return list
end
end
return {}
end
-- "mine", the name of another character that has it, or nil
function internal.Holder(id)
local getCount = _G.C_Item and _G.C_Item.GetItemCount
if getCount then
local ok, n = pcall(getCount, id, true, false, true, true)
if ok and ns.IsNumber(n) and n > 0 then
return "mine"
end
end
return altCount(id)[1]
end

-- What one trinket costs: { cost, how = "have"/"deck"/"cards", deck = price, cards = price of the missing ones,
-- owned = cards you have, missing = { card ids }, unknown = missing cards without a price, deckID, holder }.
function internal.Cost(entry, holder)
holder = holder or internal.Holder
local r = { owned = 0, missing = {}, unknown = 0, cards = 0 }
for _, deck in ipairs(entry.decks) do
local who = holder(deck)
if who then
r.cost, r.how, r.holder = 0, "have", who
return r
end
local p = price(deck)
if p and (not r.deck or p < r.deck) then
r.deck, r.deckID = p, deck
end
end
for _, card in ipairs(entry.cards) do
if holder(card) then
r.owned = r.owned + 1
else
r.missing[#r.missing + 1] = card
local p = price(card)
if p then
r.cards = r.cards + p
else
r.unknown = r.unknown + 1
end
end
end
local cardsKnown = r.unknown == 0
if r.deck and (not cardsKnown or r.deck <= r.cards) then
r.cost, r.how = r.deck, "deck"
elseif cardsKnown then
r.cost, r.how = r.cards, "cards"
end
return r
end

local function itemName(id)
local C = _G.C_Item
local name = C and C.GetItemNameByID and C.GetItemNameByID(id)
if not ns.IsText(name, true) and C and C.RequestLoadItemDataByID then
C.RequestLoadItemDataByID(id)
end
return ns.IsText(name, true) and name or ("item:" .. id)
end
-- "Blue Dragon" from "Darkmoon Card: Blue Dragon"
local function shortName(id)
local name = itemName(id)
return name:match(":%s*(.+)$") or name
end
local function money(copper)
return copper and ns.MoneyShort(copper) or "?"
end

-- Puts what to buy for one trinket on an Auctionator shopping list: the deck when it's the cheaper way, else
-- the missing cards.
local SHOPPING_LIST = "Darkmoon Decks - MFS"
function internal.Shop(entry)
local api = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
if not (api and api.CreateShoppingList and api.ConvertToSearchString) then
ns.Print(L.DARKMOONDECKS_NO_AUCTIONATOR)
return false
end
local r = internal.Cost(entry)
local ids = r.how == "deck" and { r.deckID } or r.missing
if r.how == "have" or #ids == 0 then
ns.Print(format(L.DARKMOONDECKS_NOTHING, shortName(entry.trinket)))
return false
end
local terms = {}
for _, id in ipairs(ids) do
local ok, term = pcall(api.ConvertToSearchString, "MyForeverSuite", { searchString = itemName(id), isExact = true })
if ok and type(term) == "string" then
terms[#terms + 1] = term
end
end
local ok = pcall(api.CreateShoppingList, "MyForeverSuite", SHOPPING_LIST, terms)
if ok then
ns.Print(format(L.DARKMOONDECKS_SHOPPING, shortName(entry.trinket), SHOPPING_LIST))
end
return ok
end

-- The panel beside the auction house.
local WIDTH, ROW = 250, 34
local panel, reopen
local rows = {}
local function tooltip(row)
local entry = row.entry
local r = internal.Cost(entry)
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
GameTooltip:SetText(itemName(entry.trinket), 1, 1, 1)
for _, deck in ipairs(entry.decks) do
local p = price(deck)
if p or deck == entry.decks[1] then
GameTooltip:AddDoubleLine(itemName(deck), money(p), 1, 0.82, 0, 1, 1, 1)
break
end
end
for _, card in ipairs(entry.cards) do
local who = internal.Holder(card)
local right = who == "mine" and L.DARKMOONDECKS_OWNED or who or money(price(card))
local g = who and 1 or 0.82
GameTooltip:AddDoubleLine(itemName(card), right, 0.8, 0.8, 0.8, who and 0.3 or 1, g, who and 0.3 or 1)
end
GameTooltip:AddLine(L.DARKMOONDECKS_CLICK, 0.5, 0.5, 0.5)
GameTooltip:Show()
end
local function newRow(i)
local row = CreateFrame("Button", nil, panel.content)
row:SetHeight(ROW)
row:SetPoint("TOPLEFT", 10, -32 - (i - 1) * (ROW + 4))
row:SetPoint("RIGHT", -10, 0)
row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(28, 28)
row.icon:SetPoint("LEFT", 2, 0)
row.cost = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
row.cost:SetPoint("TOPRIGHT", -2, -3)
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, -1)
row.name:SetPoint("RIGHT", row.cost, "LEFT", -4, 0)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.note = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
row.note:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
row.note:SetPoint("RIGHT", -2, 0)
row.note:SetJustifyH("LEFT")
row.note:SetWordWrap(false)
row:SetScript("OnEnter", tooltip)
row:SetScript("OnLeave", function() GameTooltip:Hide() end)
row:SetScript("OnClick", function(self) internal.Shop(self.entry) end)
return row
end
function internal.Note(r)
if r.how == "have" then
return r.holder == "mine" and L.DARKMOONDECKS_HAVE_DECK or format(L.DARKMOONDECKS_ALT_DECK, r.holder)
end
local cards = #r.missing == 0 and L.DARKMOONDECKS_ALL_CARDS
or format(L.DARKMOONDECKS_CARDS, r.owned, #r.missing, r.unknown == 0 and money(r.cards) or "?")
return cards .. "  ·  " .. format(L.DARKMOONDECKS_DECK, money(r.deck))
end
local function refresh()
if not (panel and panel:IsShown()) then
return
end
local list = {}
for _, entry in ipairs(DECKS) do
list[#list + 1] = { entry = entry, r = internal.Cost(entry) }
end
-- cheapest first; unknown cost last
sort(list, function(a, b)
local x, y = a.r.cost or math.huge, b.r.cost or math.huge
if x ~= y then
return x < y
end
return a.entry.trinket < b.entry.trinket
end)
for i, item in ipairs(list) do
local row = rows[i] or newRow(i)
rows[i] = row
row.entry = item.entry
local C = _G.C_Item
row.icon:SetTexture(C and C.GetItemIconByID and C.GetItemIconByID(item.entry.trinket) or 134400)
row.name:SetText(shortName(item.entry.trinket))
local r = item.r
local color = r.how == "have" and "|cff40ff40" or (r.cost and "|cffffffff" or "|cff808080")
row.cost:SetText(color .. (r.how == "have" and L.DARKMOONDECKS_FREE or money(r.cost)) .. "|r")
row.note:SetText(internal.Note(r))
row:Show()
end
panel.status:SetText(ns.Prices.Available() and L.DARKMOONDECKS_HINT or L.DARKMOONDECKS_NO_PRICES)
end
internal.refresh = refresh
local queue = ns.Frames.Coalesce(refresh, 0.3, module)

local function makePanel(ah)
panel = CreateFrame("Frame", "MyForeverSuiteDarkmoonDecks", ah)
panel:SetWidth(WIDTH)
panel:EnableMouse(true)
panel.box = ns.Frames.StyledBox(panel)
panel.box:SetAllPoints()
ns.Frames.StyleBox(panel.box, true, 92)
panel.content = CreateFrame("Frame", nil, panel.box)
panel.content:SetFrameLevel(panel.box:GetFrameLevel() + 10)
panel.content:SetAllPoints(panel)
panel.title = panel.content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
panel.title:SetPoint("TOPLEFT", 12, -10)
panel.title:SetText(L.DARKMOONDECKS_TITLE)
panel.close = CreateFrame("Button", nil, panel.content, "UIPanelCloseButton")
panel.close:SetPoint("TOPRIGHT", 2, 2)
panel.close:SetScript("OnClick", function()
module.db.windowHidden = true
panel:Hide()
reopen:Show()
end)
panel.status = panel.content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
panel.status:SetPoint("TOPLEFT", 12, -32 - #DECKS * (ROW + 4) - 4)
panel.status:SetPoint("RIGHT", -12, 0)
panel.status:SetJustifyH("LEFT")
panel:SetScript("OnShow", refresh)
reopen = ns.Frames.Button(ah, L.DARKMOONDECKS_TITLE, 110, function()
module.db.windowHidden = false
reopen:Hide()
panel:Show()
end)
ns.Dock.Side(ah, panel)
ns.Dock.Below(ah, reopen)
end
internal.makePanel = makePanel
local function setup()
local ah = _G.AuctionHouseFrame
if not ah then
return
end
if not panel then
makePanel(ah)
end
local closed = module.db.windowHidden and true or false
panel:SetShown(not closed)
reopen:SetShown(closed)
refresh()
end
ns.Prices.OnChanged(function()
if module.enabled then
queue()
end
end)
function module:OnEnable()
ns.AddOns.WhenLoaded("Blizzard_AuctionHouseUI", setup)
self:On("AUCTION_HOUSE_SHOW", queue)
self:On("BAG_UPDATE_DELAYED", queue)
self:On("GET_ITEM_INFO_RECEIVED", queue)
end
function module:OnDisable()
ns.AddOns.Cancel("Blizzard_AuctionHouseUI", setup)
if panel then
panel:Hide()
reopen:Hide()
end
end
