local _, ns = ...
-- Extra rows in the auction house's category list, each listing a set of items: hover shows what's
-- needed and whether any is listed, a click searches the auction house for all of them. Rows from
-- several modules stack (top or bottom of the list) instead of covering each other.
local _G, ipairs, pairs, format = _G, ipairs, pairs, string.format
local CreateFrame, GameTooltip, Enum, C_AuctionHouse = CreateFrame, GameTooltip, Enum, C_AuctionHouse
local GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR, GREEN_FONT_COLOR = GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR,
GREEN_FONT_COLOR
local L = ns.L
local AuctionCategory = {}
ns.AuctionCategory = AuctionCategory

local ROW_WIDTH, ROW_HEIGHT = 132, 21
local RETRIES, RETRY_DELAY = 3, 0.5
local categories = {}
local listAnchors = {}

local function categoryList()
local frame = _G.AuctionHouseFrame
local list = frame and frame.CategoriesList
return list, list and list.ScrollBox
end
local function anchorOf(box, point)
for i = 1, box:GetNumPoints() do
local p, relativeTo, relativePoint, x, y = box:GetPoint(i)
if p == point then
return { relativeTo, relativePoint, x, y }
end
end
end
local function restoreList(box)
for point, anchor in pairs(listAnchors) do
box:SetPoint(point, anchor[1], anchor[2], anchor[3], anchor[4])
end
end
-- Shown rows stack in the order they were made: top rows down from the top, bottom rows up from the bottom.
local function layout()
local _, box = categoryList()
if not (box and listAnchors.TOPLEFT) then
return
end
restoreList(box)
local top, bottom = listAnchors.TOPLEFT, listAnchors.BOTTOMRIGHT
local above, below = {}, {}
for _, cat in ipairs(categories) do
if cat.row and cat.active then
local where = cat.config.position()
if where == "top" then
above[#above + 1] = cat
elseif where == "bottom" then
below[#below + 1] = cat
else
cat.row:Hide()
end
end
end
for i, cat in ipairs(above) do
cat.row:ClearAllPoints()
cat.row:SetPoint("TOPLEFT", top[1], top[2], top[3] + 3, top[4] - (i - 1) * ROW_HEIGHT)
cat.row:Show()
end
if #above > 0 then
box:SetPoint("TOPLEFT", top[1], top[2], top[3], top[4] - #above * ROW_HEIGHT)
end
if #below > 0 then
box:SetPoint("BOTTOMRIGHT", bottom[1], bottom[2], bottom[3], bottom[4] + #below * ROW_HEIGHT)
end
for i, cat in ipairs(below) do
cat.row:ClearAllPoints()
cat.row:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 3, -(i - 1) * ROW_HEIGHT)
cat.row:Show()
end
end
AuctionCategory.Layout = layout

local Category = {}
Category.__index = Category

function Category:Searchable()
for _, need in ipairs(self.needs) do
if need.itemID then
return true
end
end
return false
end
function Category:Refresh()
self.needs, self.empty = self.config.read()
self.needs = self.needs or {}
self.row:SetNormalFontObject(self:Searchable() and "GameFontNormalSmall" or "GameFontDisableSmall")
end
function Category:SetSelected(selected)
self.row.selected = selected
self.row.SelectedTexture:SetShown(selected)
end
function Category:Search()
local module = self.module
module:Off("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", self.onReady)
local ready = C_AuctionHouse.IsThrottledMessageSystemReady
if ready and not ready() then
module:On("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", self.onReady)
return
end
local keys = {}
for _, need in ipairs(self.needs) do
if need.itemID then
keys[#keys + 1] = C_AuctionHouse.MakeItemKey(need.itemID)
end
end
if #keys == 0 then
return
end
if self.tries == 0 then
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
end
for _, other in ipairs(categories) do
if other ~= self and other.row and other.row.selected then
other.awaiting = false
other:SetSelected(false)
end
end
local order = Enum.AuctionHouseSortOrder
local sorts = order and { { sortOrder = order.Name, reverseSort = false } } or {}
self.tries = self.tries + 1
self.listed, self.awaiting = nil, true
self:SetSelected(true)
C_AuctionHouse.SearchForItemKeys(keys, sorts)
end
function Category:AddResults(results)
self.listed = self.listed or {}
local empty = false
for _, result in ipairs(results or {}) do
local itemID = result.itemKey and result.itemKey.itemID
if itemID and (result.totalQuantity or 0) > 0 then
self.listed[itemID] = true
elseif itemID then
empty = true
end
end
self.awaiting = not C_AuctionHouse.HasFullBrowseResults()
return empty
end
function Category:ShowTooltip(owner)
local config = self.config
GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
GameTooltip:SetText(config.title, HIGHLIGHT_FONT_COLOR:GetRGB())
if #self.needs == 0 and self.empty then
GameTooltip:AddLine(self.empty, GRAY_FONT_COLOR:GetRGB(), true)
end
local wr, wg, wb = HIGHLIGHT_FONT_COLOR:GetRGB()
local gr, gg, gb = GRAY_FONT_COLOR:GetRGB()
for _, need in ipairs(self.needs) do
local right = need.count and format("%d", need.count) or ""
if need.note then
right = right ~= "" and (right .. "  " .. need.note) or need.note
end
if not need.itemID then
GameTooltip:AddDoubleLine(need.name, L.AUCTIONCATEGORY_NOT_FOUND, gr, gg, gb, gr, gg, gb)
elseif self.listed and not self.awaiting and not self.listed[need.itemID] then
GameTooltip:AddDoubleLine(need.name, format("%s  %s", right,
GRAY_FONT_COLOR:WrapTextInColorCode(L.AUCTIONCATEGORY_NONE_LISTED)), wr, wg, wb, wr, wg, wb)
else
GameTooltip:AddDoubleLine(need.name, right, wr, wg, wb, wr, wg, wb)
end
end
if self:Searchable() then
GameTooltip:AddLine(" ")
GameTooltip:AddLine(ns.Gamepad.Hint(L.AUCTIONCATEGORY_HINT), GREEN_FONT_COLOR:GetRGB())
end
GameTooltip:Show()
end

local function texture(row, layer, atlas, width, height, point, x)
local tex = row:CreateTexture(nil, layer)
tex:SetAtlas(atlas, false)
tex:SetSize(width, height)
tex:SetPoint(point, x, 0)
return tex
end
function Category:MakeRow(list)
local row = CreateFrame("Button", nil, list)
self.row = row
row:SetSize(ROW_WIDTH, ROW_HEIGHT)
texture(row, "BACKGROUND", "auctionhouse-nav-button", 136, 32, "TOPLEFT", -2)
row.HighlightTexture = texture(row, "BORDER", "auctionhouse-nav-button-highlight", ROW_WIDTH, ROW_HEIGHT, "LEFT", 0)
row.HighlightTexture:Hide()
row.SelectedTexture = texture(row, "ARTWORK", "auctionhouse-nav-button-select", ROW_WIDTH, ROW_HEIGHT, "LEFT", 0)
row.SelectedTexture:SetBlendMode("ADD")
row.SelectedTexture:Hide()
local text = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
text:SetPoint("LEFT", 8, 0)
text:SetPoint("RIGHT", -4, 0)
text:SetJustifyH("LEFT")
text:SetShadowOffset(1, -1)
row:SetFontString(text)
row:SetText(self.config.text)
row:SetPushedTextOffset(1, -1)
row:SetScript("OnClick", function()
self.tries = 0
self:Refresh()
self:Search()
end)
row:SetScript("OnEnter", function(button)
button.HighlightTexture:Show()
self:Refresh()
self:ShowTooltip(button)
end)
row:SetScript("OnLeave", function(button)
button.HighlightTexture:Hide()
GameTooltip:Hide()
end)
row:SetScript("OnShow", function()
self:Refresh()
for _, event in ipairs(self.config.refreshOn or {}) do
self.module:On(event, self.onRefresh)
end
end)
row:SetScript("OnHide", function()
for _, event in ipairs(self.config.refreshOn or {}) do
self.module:Off(event, self.onRefresh)
end
self.module:Off("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", self.onReady)
self.awaiting = false
self:SetSelected(false)
end)
end

function Category:Setup()
local list, box = categoryList()
if not (box and C_AuctionHouse.SearchForItemKeys and C_AuctionHouse.MakeItemKey) then
return
end
if not listAnchors.TOPLEFT then
local top, bottom = anchorOf(box, "TOPLEFT"), anchorOf(box, "BOTTOMRIGHT")
if not (top and bottom) then
return
end
listAnchors.TOPLEFT, listAnchors.BOTTOMRIGHT = top, bottom
end
if not self.row then
self:MakeRow(list)
self.module:Hook(list, "SetSelectedCategory", function()
if self.row.selected and not self.awaiting then
self:SetSelected(false)
end
end)
end
self.active = true
layout()
end
function Category:Enable()
local module = self.module
module:On("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", self.onUpdated)
module:On("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", self.onAdded)
ns.AddOns.WhenLoaded("Blizzard_AuctionHouseUI", self.setup)
end
function Category:Disable()
local module = self.module
ns.AddOns.Cancel("Blizzard_AuctionHouseUI", self.setup)
module:Off("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", self.onUpdated)
module:Off("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", self.onAdded)
module:Off("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", self.onReady)
self.listed, self.awaiting, self.active = nil, false, false
if self.row then
self.row:Hide()
end
layout()
end
-- Call after the row's position option changes.
function Category:Place()
if self.active then
layout()
end
end

-- config: text (row label), title (tooltip header), position() -> "top" | "bottom" | "off",
-- read() -> needs, emptyText. needs: { { name, itemID, count?, note? }, ... }; refreshOn: events
-- that change the needs while the auction house is open.
function AuctionCategory.New(module, config)
local cat = setmetatable({ module = module, config = config, needs = {}, tries = 0 }, Category)
categories[#categories + 1] = cat
local retryTimer = ns.Frames.Timer(module)
cat.setup = function()
cat:Setup()
end
cat.onReady = function()
cat:Search()
end
cat.onRefresh = function()
cat:Refresh()
end
local function retry()
if cat.row and cat.row.selected and not cat.awaiting then
cat:Search()
end
end
cat.onUpdated = function()
if cat.awaiting then
cat.listed = nil
local empty = cat:AddResults(C_AuctionHouse.GetBrowseResults())
if empty and not cat.awaiting and cat.tries < RETRIES then
cat.listed = nil
retryTimer:Start(RETRY_DELAY, retry)
end
elseif cat.row and cat.row.selected then
cat:SetSelected(false)
end
end
cat.onAdded = function(_, added)
if cat.awaiting then
cat:AddResults(added)
end
end
return cat
end
