local _, ns = ...
local GetMoneyString, C_CurrencyInfo = GetMoneyString, C_CurrencyInfo
local floor = math.floor
local GOLD = 10000
function ns.Money(amount)
if GetMoneyString then
return GetMoneyString(amount, true)
end
return C_CurrencyInfo.GetCoinTextureString(amount)
end
function ns.MoneyShort(amount)
local size = floor((amount < 0 and -amount or amount) + 0.5)
if size >= GOLD then
size = floor(size / GOLD + 0.5) * GOLD
end
local text = ns.Money(size)
if amount < 0 and size > 0 then
return "-" .. text
end
return text
end
