local _, ns = ...
local ipairs, pairs, format, time, floor, ceil = ipairs, pairs, string.format, time, math.floor, math.ceil
local CreateFrame, select, tostring, wipe = CreateFrame, select, tostring, wipe
local C_Item, C_TradeSkillUI, Enum = C_Item, C_TradeSkillUI, Enum
local GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR = GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR
local L = ns.L
local Professions = ns.Professions
local professions = ns.modules.Professions
local module = professions:NewPart({
key = "crafting", name = L.PROFESSIONS_CRAFTING, description = L.PROFESSIONS_CRAFTING_DESC,
section = L.PROFESSIONS_CRAFTING,
}, {
craftingRows = true,
craftingSort = "off",
craftingFlat = false,
craftingTooltip = true,
craftingWrits = true,
craftingSell = "auction",
vendor = {},
})
local SORT_CHOICES = {
{ "off", L.PROFESSIONS_CRAFTING_SORT_DEFAULT },
{ "profit", L.PROFESSIONS_CRAFT_PROFIT },
{ "cost", L.PROFESSIONS_CRAFT_COST },
}
module:AddOptions({
{
key = "craftingRows", name = L.PROFESSIONS_CRAFTING_ROWS, description = L.PROFESSIONS_CRAFTING_ROWS_DESC,
added = "1.5.0",
},
{
key = "craftingSort", name = L.PROFESSIONS_CRAFTING_SORT, description = L.PROFESSIONS_CRAFTING_SORT_DESC,
added = "1.10.0", choices = SORT_CHOICES,
},
{
key = "craftingFlat", name = L.PROFESSIONS_CRAFTING_FLAT, description = L.PROFESSIONS_CRAFTING_FLAT_DESC,
added = "1.10.0", requires = "craftingSort",
},
{
key = "craftingTooltip", name = L.PROFESSIONS_CRAFTING_TOOLTIP,
description = L.PROFESSIONS_CRAFTING_TOOLTIP_DESC, added = "1.9.0",
},
{
key = "craftingWrits", name = L.PROFESSIONS_CRAFTING_WRITS,
description = L.PROFESSIONS_CRAFTING_WRITS_DESC, added = "1.9.0",
},
{
key = "craftingSell", name = L.PROFESSIONS_CRAFTING_SELL, description = L.PROFESSIONS_CRAFTING_SELL_DESC,
added = "1.7.0",
choices = {
{ "auction", L.PROFESSIONS_CRAFTING_SELL_AUCTION },
{ "vendor", L.PROFESSIONS_CRAFTING_SELL_VENDOR },
{ "best", L.PROFESSIONS_CRAFTING_SELL_BEST },
},
},
})
local auctionPrice = ns.Prices.Auction
local sumsOf = {}
local function merchantItem(index)
local C_MerchantFrame = _G.C_MerchantFrame
if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
local info = C_MerchantFrame.GetItemInfo(index)
if info then
return info.price, info.stackCount, info.numAvailable, info.hasExtendedCost
end
elseif _G.GetMerchantItemInfo then
local _, _, price, stack, available, _, _, extended = _G.GetMerchantItemInfo(index)
return price, stack, available, extended
end
end
local function recordMerchant()
local count = _G.GetMerchantNumItems and _G.GetMerchantNumItems() or 0
local getID = _G.GetMerchantItemID
if not getID then
return
end
local vendor = module.db.vendor
for i = 1, count do
local id = getID(i)
local price, stack, available, extended = merchantItem(i)
if id and price and price > 0 and available == -1 and not extended then
vendor[id] = price / ((stack and stack > 0) and stack or 1)
end
end
wipe(sumsOf)
end
local function reagentCost(itemID)
local auction, seenAt = auctionPrice(itemID)
local vendor = module.db.vendor[itemID]
if auction and (not vendor or auction < vendor) then
return auction, seenAt
end
return vendor
end
local AUCTION_CUT = ns.Prices.CUT
local function craftedValue(itemID)
local sell = ns.Prices.Vendor(itemID)
if not (sell and sell > 0) then
sell = nil
end
local mode = module.db.craftingSell
if mode == "vendor" then
return sell, true
end
local price, seenAt = auctionPrice(itemID)
if price and not (mode == "best" and sell and sell >= price * (1 - AUCTION_CUT)) then
return price, false, seenAt, sell
end
return sell, true
end
local function basicReagent(slot)
local basic = Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
local isBasic
if basic and slot.reagentType ~= nil then
isBasic = slot.reagentType == basic
else
isBasic = slot.required
end
local reagent = slot.reagents and slot.reagents[1]
if isBasic and reagent and reagent.itemID and (slot.quantityRequired or 0) > 0 then
return reagent.itemID, slot.quantityRequired
end
end
local function basicReagents(schematic)
local list = {}
for _, slot in ipairs(schematic.reagentSlotSchematics or {}) do
local itemID, count = basicReagent(slot)
if itemID then
list[#list + 1] = { itemID, count }
end
end
return list
end
local GRAY, WHITE = GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR
local GREEN, RED = GREEN_FONT_COLOR, RED_FONT_COLOR
local function coins(amount)
amount = floor(amount + 0.5)
if amount < 0 then
return "-" .. ns.Money(-amount)
end
return ns.Money(amount)
end
local function profitColor(profit)
return profit > 0 and GREEN or profit < 0 and RED or WHITE
end
local function craftSums(recipeID)
local schematic = recipeID and C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic
and C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
local reagents = schematic and basicReagents(schematic)
if not (reagents and #reagents > 0) then
return nil
end
local cost, missing, oldest = 0, false, nil
for _, reagent in ipairs(reagents) do
local unit, seenAt = reagentCost(reagent[1])
if unit then
cost = cost + unit * reagent[2]
else
missing = true
end
if seenAt and (not oldest or seenAt < oldest) then
oldest = seenAt
end
end
local sums = { cost = cost, missing = missing }
local output = schematic.outputItemID
if output then
sums.output = output
local low, high = schematic.quantityMin or 1, schematic.quantityMax or 1
sums.low, sums.high = low, high
local unit, fromVendor, seenAt, sell = craftedValue(output)
if seenAt and (not oldest or seenAt < oldest) then
oldest = seenAt
end
if unit then
local count = (low + high) / 2
local value = unit * count
sums.value, sums.fromVendor = value, fromVendor
sums.vendor = sell and sell * count
if not missing then
sums.profit = (fromVendor and value or value * (1 - AUCTION_CUT)) - cost
end
elseif C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(output) then
sums.loading = true
end
end
sums.oldest = oldest
return sums
end
local recipeOfItem
local function recipeSpell(itemID)
if not recipeOfItem then
recipeOfItem = {}
for _, recipe in pairs(professions.internal.recipes or {}) do
if recipe[5] and recipe[4] then
recipeOfItem[recipe[5]] = recipe[4]
end
end
end
return recipeOfItem[itemID]
end
local function addRecipeCost(tooltip, data)
if not (module.enabled and module.db.craftingTooltip and ns.Prices.Available()) then
return
end
local itemID = ns.ItemTooltip.ItemID(data)
local spell = itemID and recipeSpell(itemID)
local sums = spell and craftSums(spell)
if not sums then
return
end
local text
if not sums.missing then
text = coins(sums.cost)
elseif sums.cost > 0 then
text = format(L.PROFESSIONS_CRAFT_EACH, coins(sums.cost),
GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_PARTIAL))
else
text = GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_NO_PRICE)
end
ns.ItemTooltip.AddInfo(tooltip, L.PROFESSIONS_CRAFT_TOOLTIP, text,
ns.Prices.Inline() and "inline" or "right", "white")
end
local function writCount(writ)
local getObjectives = _G.C_QuestLog and _G.C_QuestLog.GetQuestObjectives
local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(writ.item)
local objectives = getObjectives and ns.IsText(name) and getObjectives(writ.quest)
for _, objective in ipairs(objectives or {}) do
local text, count = objective.text, objective.numRequired
if ns.IsText(text) and ns.IsNumber(count) and count > 1 and text:find(name, 1, true) then
return count
end
end
return 1
end
local function forCount(text, count)
if count > 1 then
return format(L.PROFESSIONS_CRAFT_EACH, text,
GRAY:WrapTextInColorCode(format(L.PROFESSIONS_WRIT_COUNT, count)))
end
return text
end
local function addWritCost(tooltip, data)
if not (module.enabled and module.db.craftingWrits and ns.Prices.Available()) then
return
end
local itemID = ns.ItemTooltip.ItemID(data)
local writ = itemID and (professions.internal.writs or {})[itemID]
if not writ then
return
end
local count = writCount(writ)
local align = ns.Prices.Inline() and "inline" or "right"
local sums = writ.spell and craftSums(writ.spell)
if sums then
local made = sums.low and (sums.low + sums.high) / 2 or 1
local crafts = ceil(count / (made > 0 and made or 1))
local text
if not sums.missing then
text = coins(sums.cost * crafts)
elseif sums.cost > 0 then
text = format(L.PROFESSIONS_CRAFT_EACH, coins(sums.cost * crafts),
GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_PARTIAL))
else
text = GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_NO_PRICE)
end
ns.ItemTooltip.AddInfo(tooltip, L.PROFESSIONS_CRAFT_TOOLTIP, forCount(text, count), align, "white")
end
local price = auctionPrice(writ.item)
local text = price and coins(price * count) or GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_NO_PRICE)
ns.ItemTooltip.AddInfo(tooltip, L.PROFESSIONS_WRIT_BUY, forCount(text, count), align, "white")
end
local CRAFT_WIDTH, ROW_HEIGHT = 280, 14
local panel
local reagentsAnchor
local function getPanel(form)
if not panel then
panel = CreateFrame("Frame", nil, form)
panel:SetSize(CRAFT_WIDTH, ROW_HEIGHT)
panel.rows = {}
end
return panel
end
local function placeAtTop(form)
local reagents = form.Reagents
if not (reagents and reagents:GetNumPoints() == 1) then
return false
end
local point, relativeTo, relativePoint, x, y = reagents:GetPoint(1)
if relativeTo ~= panel then
if point ~= "TOPLEFT" then
return false
end
reagentsAnchor = { relativeTo or form, relativePoint, x, y }
elseif not reagentsAnchor then
return false
end
local anchor = reagentsAnchor
panel:ClearAllPoints()
local description = form.Description
local text = description and description.GetText and description:GetText()
if anchor[1] == description and (text == nil or text == "") then
panel:SetPoint("TOPLEFT", description, "TOPLEFT", anchor[3], 0)
else
panel:SetPoint("TOPLEFT", anchor[1], anchor[2], anchor[3], anchor[4] / 2)
end
reagents:ClearAllPoints()
reagents:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, -14)
return true
end
local function restoreReagents(form)
local reagents = form.Reagents
if not (reagentsAnchor and reagents) then
return
end
local _, relativeTo = reagents:GetPoint(1)
if relativeTo == panel then
local anchor = reagentsAnchor
reagents:ClearAllPoints()
reagents:SetPoint("TOPLEFT", anchor[1], anchor[2], anchor[3], anchor[4])
end
end
local function setRow(i, y, label, value)
local row = panel.rows[i]
if not row then
row = {
left = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"),
right = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"),
}
row.left:SetJustifyH("LEFT")
row.left:SetWordWrap(false)
row.right:SetJustifyH("RIGHT")
panel.rows[i] = row
end
row.right:ClearAllPoints()
row.right:SetPoint("TOPRIGHT", 0, y)
row.left:ClearAllPoints()
row.left:SetPoint("TOPLEFT", 0, y)
row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
row.left:SetText(label)
row.right:SetText(value)
row.left:Show()
row.right:Show()
end
local function noPrice()
return GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_NO_PRICE)
end
local function refreshCrafting(recipeInfo)
local form = Professions.RecipeForm()
if not form then
return
end
recipeInfo = recipeInfo or (form.GetRecipeInfo and form:GetRecipeInfo())
local recipeID = module.enabled and recipeInfo and recipeInfo.recipeID
local sums = recipeID and craftSums(recipeID)
if not (sums and form.Reagents) then
if panel then
panel:Hide()
restoreReagents(form)
end
return
end
getPanel(form)
if not placeAtTop(form) then
restoreReagents(form)
local below = form.OptionalReagents
if not (below and below:IsShown()) then
below = form.Reagents
end
panel:ClearAllPoints()
panel:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -12)
end
local i, y = 0, 0
if sums.oldest then
local age = time() - sums.oldest
local text = ns.ItemTooltip.ColorText(ns.Prices.AgeText(age), ns.Prices.AgeColor(age))
i = i + 1
setRow(i, y, L.PROFESSIONS_CRAFT_AGE, text)
y = y - ROW_HEIGHT
end
i = i + 1
setRow(i, y, L.PROFESSIONS_CRAFT_COST, sums.missing and noPrice() or coins(sums.cost))
y = y - ROW_HEIGHT
if sums.output then
local low, high = sums.low, sums.high
local label = L.PROFESSIONS_CRAFT_VALUE
if high > 1 then
local amount = low == high and tostring(low) or format(L.PROFESSIONS_CRAFT_RANGE, low, high)
label = format(L.PROFESSIONS_CRAFT_VALUE_COUNT, amount)
end
local valueText = noPrice()
if sums.value then
valueText = coins(sums.value)
if sums.fromVendor then
valueText = format(L.PROFESSIONS_CRAFT_EACH, valueText,
GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_VENDOR))
end
end
i = i + 1
setRow(i, y, label, valueText)
y = y - ROW_HEIGHT
if sums.vendor then
i = i + 1
setRow(i, y, L.PROFESSIONS_CRAFT_VENDOR_VALUE, GRAY:WrapTextInColorCode(coins(sums.vendor)))
y = y - ROW_HEIGHT
end
local profit = sums.profit
local profitText = noPrice()
if profit then
profitText = profitColor(profit):WrapTextInColorCode(coins(profit))
end
i = i + 1
setRow(i, y, L.PROFESSIONS_CRAFT_PROFIT, profitText)
y = y - ROW_HEIGHT
end
for j = i + 1, #panel.rows do
panel.rows[j].left:Hide()
panel.rows[j].right:Hide()
end
panel:SetHeight(-y)
panel:Show()
end
local function onRecipeInit(_, recipeInfo)
refreshCrafting(recipeInfo)
end
local profitColumn = Professions.NewRowColumn(30, 0, 4)
local rowTexts = ns.ItemButtons.Overlays(function(row)
local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
text:SetJustifyH("RIGHT")
return text
end)
local waiting = {}
local function sorting()
local by = module.enabled and module.db.craftingSort
return (by == "profit" or by == "cost") and by or nil
end
local function rowsOn()
return module.enabled and (module.db.craftingRows or sorting() ~= nil)
end
local function rowSums(recipeID)
local sums = sumsOf[recipeID]
if sums == nil then
sums = craftSums(recipeID) or false
if sums and sums.loading then
waiting[sums.output] = true
return sums
end
sumsOf[recipeID] = sums
end
return sums or nil
end
local function profitOf(recipeID)
local sums = rowSums(recipeID)
return sums and sums.profit
end
local function costOf(recipeID)
local sums = rowSums(recipeID)
return sums and not sums.missing and sums.cost or nil
end
local function rowValue(info, by)
if not (info and info.learned and info.recipeID) then
return nil
end
if by == "cost" then
return costOf(info.recipeID)
end
return profitOf(info.recipeID)
end
local function profitRow(row, node)
if not (row and row.Label) then
return
end
local by, value = sorting(), nil
if rowsOn() then
value = rowValue(Professions.RowRecipe(row, node), by)
end
profitColumn:Use(rowsOn())
local text = rowTexts:Set(row, value)
if text then
local color = by == "cost" and WHITE or profitColor(value)
text:SetText(color:WrapTextInColorCode(ns.MoneyShort(value)))
end
profitColumn:Place(row, text, text and text:GetStringWidth())
end
local List = professions.internal.RecipeList
List.order = function()
local by = sorting()
if not by then
return nil
end
return Professions.RecipeOrder(function(info)
return rowValue(Professions.BestRank(info), by)
end, by == "profit")
end
List.flat = function()
return sorting() ~= nil and module.db.craftingFlat
end
local ROW_HOOKS = { Init = profitRow }
local function redrawRows()
profitColumn:Use(rowsOn())
Professions.EachRecipeRow(profitRow)
end
local redrawSoon = ns.Frames.Coalesce(function()
refreshCrafting()
redrawRows()
if sorting() then
List.Refresh()
end
end, 0.5, module)
local function hookRows()
if rowsOn() then
Professions.HookRecipeRows(module, ROW_HOOKS)
end
if sorting() then
List.Hook()
end
end
ns.Prices.OnChanged(function()
wipe(sumsOf)
if module.enabled then
redrawSoon()
end
end)
local function onTradeSkillShow()
wipe(sumsOf)
hookRows()
redrawSoon()
end
local function onItemInfo(_, itemID)
if itemID and waiting[itemID] then
waiting[itemID] = nil
redrawSoon()
end
end
module:OnWhile(function(db)
return db.craftingRows or db.craftingSort ~= "off"
end, {
TRADE_SKILL_SHOW = onTradeSkillShow,
GET_ITEM_INFO_RECEIVED = onItemInfo,
})
local TAG = "MENU_PROFESSIONS_FILTER"
local function addSort(owner, root)
local page = module.enabled and List.Page()
if not (page and page.RecipeList and owner == page.RecipeList.FilterDropdown and List.OwnList()) then
return
end
root:CreateDivider()
local menu = root:CreateButton(L.PROFESSIONS_CRAFTING_SORT)
for _, choice in ipairs(SORT_CHOICES) do
local value = choice[1]
menu:CreateRadio(choice[2], function()
return module.db.craftingSort == value
end, function()
ns.SetOption(module.name, "craftingSort", value)
end)
end
menu:CreateDivider()
local flat = menu:CreateCheckbox(L.PROFESSIONS_CRAFTING_FLAT, function()
return module.db.craftingFlat
end, function()
ns.SetOption(module.name, "craftingFlat", not module.db.craftingFlat)
end)
flat:SetEnabled(function()
return sorting() ~= nil
end)
end
if Menu and Menu.ModifyMenu then
Menu.ModifyMenu(TAG, addSort)
end
local function hookProfessions()
local form = Professions.RecipeForm()
if form then
module:Hook(form, "Init", onRecipeInit)
refreshCrafting()
end
hookRows()
redrawRows()
end
function module:OnEnable()
self:On("MERCHANT_SHOW", recordMerchant)
self:On("MERCHANT_UPDATE", recordMerchant)
ns.AddOns.WhenLoaded("Blizzard_Professions", hookProfessions)
ns.ItemTooltip.OnPrices(addRecipeCost, module)
ns.ItemTooltip.OnPrices(addWritCost, module)
end
function module:OnDisable()
ns.AddOns.Cancel("Blizzard_Professions", hookProfessions)
if panel then
panel:Hide()
end
local form = Professions.RecipeForm()
if form then
restoreReagents(form)
end
rowTexts:HideAll()
profitColumn:Use(false)
wipe(sumsOf)
wipe(waiting)
List.Refresh()
end
function module:OnOptionChanged(key)
if key == "craftingRows" then
wipe(sumsOf)
wipe(waiting)
hookRows()
redrawRows()
elseif key == "craftingSort" or key == "craftingFlat" then
hookRows()
List.Refresh()
redrawRows()
elseif key == "craftingSell" then
wipe(sumsOf)
refreshCrafting()
redrawRows()
if sorting() then
List.Refresh()
end
end
end
