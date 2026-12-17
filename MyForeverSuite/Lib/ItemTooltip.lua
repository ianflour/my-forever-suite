local _, ns = ...
local ipairs, next, setmetatable, format, type = ipairs, next, setmetatable, string.format, type
local pcall = pcall
local floor, max, UIParent = math.floor, math.max, UIParent
local TooltipDataProcessor, Enum, C_Item, GameTooltip = TooltipDataProcessor, Enum, C_Item, GameTooltip
local IsShiftKeyDown = IsShiftKeyDown
local HIGHLIGHT_FONT_COLOR, GRAY_FONT_COLOR = HIGHLIGHT_FONT_COLOR, GRAY_FONT_COLOR
local NORMAL_FONT_COLOR = NORMAL_FONT_COLOR
local L = ns.L
local money = ns.Money
local ItemTooltip = {}
ns.ItemTooltip = ItemTooltip
local providers = {}
local noteProviders = {}
local lineReplacers = {}
local infoProviders = {}
local replacer
local done = setmetatable({}, { __mode = "k" })
local infoDone = setmetatable({}, { __mode = "k" })
local current = setmetatable({}, { __mode = "k" })
local widest = setmetatable({}, { __mode = "k" })
local sellLine = setmetatable({}, { __mode = "k" })
local NO_LINE = {}
local function itemData(tooltip)
if current[tooltip] then
return current[tooltip]
end
local data = tooltip.GetPrimaryTooltipData and tooltip:GetPrimaryTooltipData()
if data and data.type == Enum.TooltipDataType.Item then
return data
end
end
local owners = setmetatable({}, { __mode = "k" })
local function run(fn, ...)
local profiler = ns.Profiler
if profiler and profiler.recording then
return profiler.CallFrom(owners[fn], profiler.SOURCE_TOOLTIP, ns.Call, fn, ...)
end
return ns.Call(fn, ...)
end
local function addPrices(tooltip, data)
done[tooltip] = true
if replacer and not sellLine[tooltip] then
run(replacer, tooltip, data, NO_LINE)
end
for _, fn in ipairs(providers) do
run(fn, tooltip, data)
end
for _, fn in ipairs(noteProviders) do
run(fn, tooltip, data)
end
end
local function addInfo(tooltip, data)
infoDone[tooltip] = true
for _, fn in ipairs(infoProviders) do
run(fn, tooltip, data)
end
end
local function onSellPricePre(tooltip, lineData)
sellLine[tooltip] = true
local data = itemData(tooltip)
if data and not infoDone[tooltip] then
addInfo(tooltip, data)
end
if data and replacer and run(replacer, tooltip, data, lineData) then
addPrices(tooltip, data)
return true
end
end
local function onSellPricePost(tooltip)
local data = not done[tooltip] and itemData(tooltip)
if data then
addPrices(tooltip, data)
end
end
local function onAnyLinePost(tooltip, lineData)
local data = not done[tooltip] and current[tooltip]
local lines = data and data.lines
if lines and lines[#lines] == lineData then
if not infoDone[tooltip] then
addInfo(tooltip, data)
end
addPrices(tooltip, data)
end
end
local function onAnyLinePre(tooltip, lineData)
local data = lineReplacers[1] and current[tooltip]
if not data then
return
end
for _, fn in ipairs(lineReplacers) do
if run(fn, tooltip, data, lineData) then
onAnyLinePost(tooltip, lineData)
return true
end
end
end
local function reset(tooltip)
done[tooltip] = nil
infoDone[tooltip] = nil
current[tooltip] = nil
widest[tooltip] = nil
sellLine[tooltip] = nil
end
local function onItemPre(tooltip, data)
reset(tooltip)
current[tooltip] = data
end
local function onItem(tooltip, data)
if not infoDone[tooltip] and data then
addInfo(tooltip, data)
end
if not done[tooltip] and data then
addPrices(tooltip, data)
end
reset(tooltip)
end
local function onModifier(_, key)
local shift = key == "LSHIFT" or key == "RSHIFT"
if shift and GameTooltip:IsShown() and GameTooltip.RefreshData
and (not GameTooltip.GetPrimaryTooltipData or itemData(GameTooltip)) then
GameTooltip:RefreshData()
end
end
local hooked = false
local function hook()
if hooked then
return
end
hooked = true
local lineType = Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
if lineType and TooltipDataProcessor.AddLinePreCall then
TooltipDataProcessor.AddLinePreCall(lineType, onSellPricePre)
end
if lineType and TooltipDataProcessor.AddLinePostCall then
TooltipDataProcessor.AddLinePostCall(lineType, onSellPricePost)
end
if TooltipDataProcessor.AddTooltipPreCall then
TooltipDataProcessor.AddTooltipPreCall(Enum.TooltipDataType.Item, onItemPre)
if TooltipDataProcessor.AllTypes and TooltipDataProcessor.AddLinePostCall then
TooltipDataProcessor.AddLinePostCall(TooltipDataProcessor.AllTypes, onAnyLinePost)
end
if TooltipDataProcessor.AllTypes and TooltipDataProcessor.AddLinePreCall then
TooltipDataProcessor.AddLinePreCall(TooltipDataProcessor.AllTypes, onAnyLinePre)
end
end
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, onItem)
end
local shiftUsers = {}
function ItemTooltip.RedrawOnShift(owner, on)
shiftUsers[owner] = on or nil
if next(shiftUsers) then
ns.On("MODIFIER_STATE_CHANGED", onModifier)
else
ns.Off("MODIFIER_STATE_CHANGED", onModifier)
end
end
local function addProvider(list, fn)
for i = 1, #list do
if list[i] == fn then
return
end
end
list[#list + 1] = fn
end
function ItemTooltip.OnPrices(fn, owner)
hook()
owners[fn] = owner
addProvider(providers, fn)
end
function ItemTooltip.OnPriceNotes(fn, owner)
hook()
owners[fn] = owner
addProvider(noteProviders, fn)
end
function ItemTooltip.OnInfo(fn, owner)
hook()
owners[fn] = owner
addProvider(infoProviders, fn)
end
function ItemTooltip.ReplaceLine(fn, owner)
hook()
owners[fn] = owner
addProvider(lineReplacers, fn)
end
function ItemTooltip.ReplaceSellPrice(fn, owner)
hook()
owners[fn] = owner
replacer = fn
end
local function inBagsOrWorn(location)
if not location then
return false
end
local bag = location.IsBagAndSlot and location:IsBagAndSlot()
local worn = location.IsEquipmentSlot and location:IsEquipmentSlot()
return (bag or worn) and location:IsValid() or false
end
local function reagentCount(tooltip)
local owner = tooltip and tooltip.GetOwner and tooltip:GetOwner()
for _ = 1, 2 do
if type(owner) ~= "table" then
return nil
end
if owner.GetReagentSlotSchematic then
local ok, schematic = pcall(owner.GetReagentSlotSchematic, owner)
local count = ok and type(schematic) == "table" and schematic.quantityRequired
return type(count) == "number" and count > 0 and count or nil
end
owner = owner.GetParent and owner:GetParent()
end
end
local function questItemCount(tooltip)
local owner = tooltip and tooltip.GetOwner and tooltip:GetOwner()
if type(owner) ~= "table" or owner.objectType ~= "item" or type(owner.type) ~= "string" then
return nil
end
local count = owner.count
return ns.IsNumber(count) and count > 0 and count or nil
end
local function mergedCount(tooltip, location, data, count)
local owner = tooltip and tooltip.GetOwner and tooltip:GetOwner()
local bagAddons = ns.BagAddons
if not bagAddons or type(owner) ~= "table"
or not (location.IsBagAndSlot and location:IsBagAndSlot()) then
return nil
end
local bag, slot = location:GetBagAndSlot()
local merged = bagAddons.MergedCount(owner, bag, slot, ItemTooltip.ItemID(data))
return merged and merged > count and merged or nil
end
function ItemTooltip.StackCount(data, tooltip)
local reagent = reagentCount(tooltip) or questItemCount(tooltip)
if reagent then
return reagent
end
if data.guid and C_Item.GetItemLocation and C_Item.GetStackCount then
local location = C_Item.GetItemLocation(data.guid)
if inBagsOrWorn(location) then
local count = C_Item.GetStackCount(location) or 1
return mergedCount(tooltip, location, data, count) or count
end
end
return 1
end
function ItemTooltip.ItemID(data)
local id = data.id
if ns.IsReadable(id) then
return id
end
end
local function priceCount(tooltip, data, mode)
local stack = (mode == "one") == IsShiftKeyDown()
return stack and ItemTooltip.StackCount(data, tooltip) or 1
end
local SPACER = "|TInterface\\Common\\spacer:1:%d|t"
local measure
local COLORS = { gray = GRAY_FONT_COLOR, white = HIGHLIGHT_FONT_COLOR, gold = NORMAL_FONT_COLOR }
local function width(text)
if not measure then
measure = UIParent:CreateFontString(nil, "BACKGROUND", "GameTooltipText")
measure:Hide()
end
measure:SetText(text)
return measure:GetStringWidth()
end
local function padding(tooltip, name)
local own = width(name)
local gap = floor((widest[tooltip] or own) - own + 0.5)
widest[tooltip] = max(widest[tooltip] or 0, own)
return gap > 0 and format(SPACER, gap) or ""
end
local function emit(tooltip, align, label, value)
local r, g, b = HIGHLIGHT_FONT_COLOR:GetRGB()
if align == "inline" then
tooltip:AddLine(format(L.PRICE_INLINE, label, value), r, g, b)
else
tooltip:AddDoubleLine(label, value, r, g, b, r, g, b)
end
end
local function addPriceLine(tooltip, name, unitPrice, count, align, color, note)
local amount = unitPrice * count
local quantity = (COLORS[color] or GRAY_FONT_COLOR):WrapTextInColorCode(format(L.PRICE_QUANTITY, count))
local label = format(L.PRICE_LINE, name .. padding(tooltip, name), quantity)
local value = money(amount)
emit(tooltip, align, label, note and (note .. "  " .. value) or value)
end
function ItemTooltip.AddPrice(tooltip, data, name, unitPrice, mode, align, color, note)
if mode == "both" then
local stack = ItemTooltip.StackCount(data, tooltip) or 1
addPriceLine(tooltip, name, unitPrice, 1, align, color, stack > 1 and nil or note)
if stack > 1 then
addPriceLine(tooltip, name, unitPrice, stack, align, color, note)
end
return
end
addPriceLine(tooltip, name, unitPrice, priceCount(tooltip, data, mode), align, color, note)
end
function ItemTooltip.ColorText(text, color)
if type(color) == "table" then
return ns.Colors.Code(color[1], color[2], color[3]) .. text .. "|r"
end
return (COLORS[color] or GRAY_FONT_COLOR):WrapTextInColorCode(text)
end
function ItemTooltip.AddInfo(tooltip, name, text, align, color)
local label = format(L.PRICE_INFO_LINE, name) .. padding(tooltip, name)
emit(tooltip, align, label, ItemTooltip.ColorText(text, color))
end
local borderColors = {}
function ItemTooltip.OnBorderColor(fn)
borderColors[#borderColors + 1] = fn
end
function ItemTooltip.BorderColor(item)
for i = 1, #borderColors do
local r, g, b = borderColors[i](item)
if r then
return r, g, b
end
end
end
