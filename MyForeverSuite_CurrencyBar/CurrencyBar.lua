local _, ns = ...
local GetMoney, GetTime, C_CurrencyInfo, GameTooltip = GetMoney, GetTime, C_CurrencyInfo, GameTooltip
local CreateFrame, UIParent = CreateFrame, UIParent
local format, max, floor, abs, tconcat = string.format, math.max, math.floor, math.abs, table.concat
local L = ns.L
local Colors = ns.Colors
local number = ns.Text.Number
local module = ns.NewModule("CurrencyBar", L.CURRENCYBAR_DESC, {
enabled = false,
money = true,
currencies = false,
tooltip = true,
session = true,
perHour = true,
vertical = false,
mouseover = false,
scale = 120,
x = 977,
y = -462,
})
module.title = L.CURRENCYBAR_TITLE
module.category = "interface"
module.presets = { developer = { enabled = true } }
module.options = {
{ key = "money", name = L.CURRENCYBAR_MONEY, description = L.CURRENCYBAR_MONEY_DESC },
{ key = "currencies", name = L.CURRENCYBAR_CURRENCIES, description = L.CURRENCYBAR_CURRENCIES_DESC },
{ key = "vertical", name = L.CURRENCYBAR_VERTICAL, description = L.CURRENCYBAR_VERTICAL_DESC,
editMode = true },
{ key = "mouseover", name = L.CURRENCYBAR_MOUSEOVER, description = L.CURRENCYBAR_MOUSEOVER_DESC,
added = "1.8.0" },
{ key = "tooltip", name = L.CURRENCYBAR_TOOLTIP, description = L.CURRENCYBAR_TOOLTIP_DESC },
{
key = "session", requires = "tooltip",
name = L.CURRENCYBAR_SESSION, description = L.CURRENCYBAR_SESSION_DESC,
},
{
key = "perHour", requires = "tooltip", added = "1.1.0",
name = L.CURRENCYBAR_PER_HOUR, description = L.CURRENCYBAR_PER_HOUR_DESC,
},
}
local PAD = 10
local ICON = 14
local HINT_WIDTH = 200
local MAX_CURRENCIES = 10
local frame
local function coins(amount)
local gold = floor(amount / 10000)
local silver = floor(amount / 100) % 100
local copper = amount % 100
local icon = "|TInterface/MoneyFrame/UI-%sIcon:" .. ICON .. ":" .. ICON .. ":2:0|t"
return number(gold) .. format(icon, "Gold")
.. " " .. silver .. format(icon, "Silver") .. " " .. copper .. format(icon, "Copper")
end
local function backpackCurrency(index)
return C_CurrencyInfo and C_CurrencyInfo.GetBackpackCurrencyInfo
and C_CurrencyInfo.GetBackpackCurrencyInfo(index)
end
local startMoney, startTime
local startCurrency = {}
local RATE_AFTER = 60
local function noteCurrencies()
for index = 1, MAX_CURRENCIES do
local info = backpackCurrency(index)
if not info then
return
end
local id = info.currencyTypesID
if id and startCurrency[id] == nil then
startCurrency[id] = info.quantity or 0
end
end
end
local function signed(change, text)
if change > 0 then
return Colors.Code(0.1, 1, 0.1) .. "+" .. text .. "|r"
elseif change < 0 then
return Colors.Code(1, 0.2, 0.2) .. "-" .. text .. "|r"
end
return "0"
end
local function perHour(money)
local elapsed = startTime and GetTime() - startTime
if not (elapsed and elapsed >= RATE_AFTER) then
return nil
end
local rate = abs(money - startMoney) * 3600 / elapsed
rate = rate >= 10000 and floor(rate / 100 + 0.5) * 100 or floor(rate + 0.5)
if rate == 0 then
return nil
end
return signed(money - startMoney, format(L.CURRENCYBAR_PER_HOUR_VALUE, ns.Money(rate)))
end
local function parts()
local list = {}
if module.db.money then
list[#list + 1] = coins(GetMoney())
end
if module.db.currencies then
for index = 1, MAX_CURRENCIES do
local info = backpackCurrency(index)
if not info then
break
end
list[#list + 1] = format("%d |T%s:%d|t", info.quantity or 0, info.iconFileID or 134400, ICON)
end
end
return list
end
local function update()
if not frame then
return
end
local list = parts()
local text = frame.text
if #list == 0 then
text:SetWidth(HINT_WIDTH)
text:SetText(Colors.Code(0.8, 0.8, 0.8) .. L.CURRENCYBAR_HINT .. "|r")
else
text:SetWidth(0)
text:SetText(tconcat(list, module.db.vertical and "\n" or "   "))
end
local width = #list == 0 and HINT_WIDTH or text:GetStringWidth()
local scale = module.db.scale / 100
frame.inner:SetScale(scale)
frame:SetSize(max(width, 24) * scale + PAD * 2,
max(text:GetStringHeight(), 12) * scale + PAD * 2)
end
local function place()
frame:ClearAllPoints()
frame:SetPoint("CENTER", UIParent, "CENTER", module.db.x, module.db.y)
end
local function showTooltip(owner)
GameTooltip:SetOwner(owner, "ANCHOR_TOP")
GameTooltip:SetText(L.CURRENCYBAR_TITLE)
local money = GetMoney()
GameTooltip:AddDoubleLine(L.CURRENCYBAR_MONEY, ns.Money(money), 1, 1, 1)
if module.db.session and startMoney then
local change = money - startMoney
GameTooltip:AddDoubleLine(L.CURRENCYBAR_SESSION, signed(change, ns.Money(abs(change))),
0.8, 0.8, 0.8)
end
local rate = module.db.perHour and perHour(money)
if rate then
GameTooltip:AddDoubleLine(L.CURRENCYBAR_PER_HOUR_LINE, rate, 0.8, 0.8, 0.8)
end
local header
for index = 1, MAX_CURRENCIES do
local info = backpackCurrency(index)
if not info then
break
end
if not header then
header = true
GameTooltip:AddLine(" ")
GameTooltip:AddLine(L.CURRENCYBAR_CURRENCIES)
end
local quantity = info.quantity or 0
local text = number(quantity)
local change = quantity - (startCurrency[info.currencyTypesID] or quantity)
if module.db.session and change ~= 0 then
text = text .. "  " .. signed(change, number(abs(change)))
end
GameTooltip:AddDoubleLine(format("|T%s:%d|t %s", info.iconFileID or 134400, ICON, info.name or ""),
text, 1, 1, 1, 1, 1, 1)
end
if not header then
GameTooltip:AddLine(L.CURRENCYBAR_HINT, 0.8, 0.8, 0.8, true)
end
GameTooltip:Show()
end
local function fade()
if not frame then
return
end
local hide = module.db.mouseover and not frame:IsMouseOver() and not ns.EditMode.IsActive()
and not ns.Gamepad.On()
frame:SetAlpha(hide and 0 or 1)
end
local function newFrame()
local box = ns.Frames.TooltipBox(UIParent)
box:SetFrameStrata("MEDIUM")
box.inner = CreateFrame("Frame", nil, box)
box.inner:SetSize(1, 1)
box.inner:SetPoint("CENTER")
box.text = box.inner:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
box.text:SetPoint("CENTER")
box.text:SetJustifyH("CENTER")
box:SetClampedToScreen(true)
box:EnableMouse(true)
box:SetScript("OnEnter", function(self)
fade()
if module.db.tooltip then
showTooltip(self)
end
end)
box:SetScript("OnLeave", function()
GameTooltip:Hide()
fade()
end)
box:Hide()
return box
end
local function layout()
place()
update()
end
local function onCurrencies()
noteCurrencies()
update()
end
function module:OnEnable()
if not frame then
frame = newFrame()
end
startMoney = startMoney or GetMoney()
startTime = startTime or GetTime()
noteCurrencies()
layout()
frame:Show()
self:On("PLAYER_MONEY", update)
self:On("CURRENCY_DISPLAY_UPDATE", onCurrencies)
self:On("PLAYER_ENTERING_WORLD", onCurrencies)
ns.EditMode.RegisterModule(self, frame, L.CURRENCYBAR_TITLE, layout, fade)
fade()
end
function module:OnDisable()
if frame then
ns.EditMode.Unregister(frame)
frame:Hide()
end
end
function module:OnOptionChanged()
update()
fade()
end
