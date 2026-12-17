local _, ns = ...
local format, floor, max, type, _G = string.format, math.floor, math.max, type, _G
local gmatch, gsub, tonumber = string.gmatch, string.gsub, tonumber
local find, sub, match, ipairs = string.find, string.sub, string.match, ipairs
local pairs, tostring, concat = pairs, tostring, table.concat
local lower, byte, char = string.lower, string.byte, string.char
local BreakUpLargeNumbers = BreakUpLargeNumbers
local strtrim = strtrim or function(text)
return (gsub(text, "^%s*(.-)%s*$", "%1"))
end
local L = ns.L
local Text = {}
ns.Text = Text
function Text.Width(text)
return text.GetUnboundedStringWidth and text:GetUnboundedStringWidth() or text:GetStringWidth()
end
function Text.LeftLine(tooltip, i)
local name = tooltip.GetName and tooltip:GetName()
return type(name) == "string" and _G[name .. "TextLeft" .. i] or nil
end
function Text.RightLine(tooltip, i)
local name = tooltip.GetName and tooltip:GetName()
return type(name) == "string" and _G[name .. "TextRight" .. i] or nil
end
function Text.Number(n)
return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or n
end
function Text.Decimal(n, places)
places = places or 2
local text = format("%." .. places .. "f", n or 0)
if places > 0 then
text = gsub(gsub(text, "0+$", ""), "%.$", "")
end
if text == "-0" then
text = "0"
end
return text
end
function Text.StatusText(value, maxValue, mode)
local short = _G.AbbreviateLargeNumbers or Text.Number
local percent = math.ceil(value / maxValue * 100) .. "%"
if mode == "BOTH" then
return "", percent, tostring(short(value))
elseif mode == "PERCENT" then
return percent, "", ""
end
return short(value) .. " / " .. short(maxValue), "", ""
end
function Text.Plural(forms, n)
local count = #forms
if count < 3 then
return forms[(count == 2 and n ~= 1) and 2 or 1]
end
local ones, tens = n % 10, n % 100
if ones == 1 and tens ~= 11 then
return forms[1]
elseif ones >= 2 and ones <= 4 and (tens < 12 or tens > 14) then
return forms[2]
end
return forms[3]
end
function Text.Seconds(seconds)
return format(Text.Plural(L.TEXT_SECONDS, seconds), seconds)
end
function Text.Minutes(minutes)
return format(Text.Plural(L.TEXT_MINUTES, minutes), minutes)
end
function Text.Hours(hours)
return format(Text.Plural(L.TEXT_HOURS, hours), hours)
end
function Text.Yards(yards)
yards = floor(yards + 0.5)
local short = _G.AbbreviateNumbers
local text = yards >= 1000 and short and short(yards) or tostring(yards)
text = format(_G.IN_GAME_NAVIGATION_RANGE or L.TEXT_YARDS, text)
if find(text, "|4[^;]*$") then
text = text .. ";"
end
return text
end
function Text.Clock(seconds)
seconds = max(0, floor(seconds + 0.5))
if seconds >= 3600 then
return format("%d:%02d:%02d", floor(seconds / 3600), floor(seconds / 60) % 60, seconds % 60)
end
return format("%d:%02d", floor(seconds / 60), seconds % 60)
end
function Text.Ago(seconds, wholeDays)
if wholeDays and seconds < 86400 then
return L.TEXT_AGO_TODAY
elseif seconds < 60 then
return L.TEXT_AGO_NOW
elseif seconds < 3600 then
return format(L.TEXT_AGO_MINUTES, floor(seconds / 60))
elseif seconds < 86400 then
return format(L.TEXT_AGO_HOURS, floor(seconds / 3600))
end
return format(L.TEXT_AGO_DAYS, floor(seconds / 86400))
end
local function versionParts(text)
local parts = {}
for part in gmatch(text or "", "%d+") do
parts[#parts + 1] = tonumber(part)
end
return parts
end
local function comparePartLists(left, right)
for i = 1, max(#left, #right) do
local x, y = left[i] or 0, right[i] or 0
if x ~= y then
return x > y and 1 or -1
end
end
return 0
end
function Text.NewerVersion(a, b)
local coreA, preA = match(a, "^([^-]*)%-?(.*)$")
local coreB, preB = match(b, "^([^-]*)%-?(.*)$")
local order = comparePartLists(versionParts(coreA), versionParts(coreB))
if order ~= 0 then
return order > 0
end
if preA == "" or preB == "" then
return preA == "" and preB ~= ""
end
return comparePartLists(versionParts(preA), versionParts(preB)) > 0
end
function Text.Plain(text)
if not find(text, "|", 1, true) then
return text
end
text = gsub(text, "||", "\1")
text = gsub(text, "|c%x%x%x%x%x%x%x%x", "")
text = gsub(text, "|cn[^:|]*:", "")
text = gsub(text, "|r", "")
text = gsub(text, "|H[^|]*|h(.-)|h", "%1")
text = gsub(text, "|T[^|]*|t", "")
text = gsub(text, "|A[^|]*|a", "")
text = gsub(text, "\1", "|")
return text
end
local function lowerLatin(c)
local b = byte(c)
if b ~= 151 then
return char(195, b + 32)
end
end
local function lowerCyrillic(c)
local b = byte(c)
if b < 144 then
return char(209, b + 16)
elseif b < 160 then
return char(208, b + 32)
end
return char(209, b - 32)
end
function Text.Lower(text)
text = lower(text)
text = gsub(text, "\195([\128-\158])", lowerLatin)
text = gsub(text, "\208([\128-\175])", lowerCyrillic)
return text
end
local CAPTURES = { s = "(.+)", d = "(%d+)" }
local MATCHES = { s = ".-", d = "%d+" }
function Text.FormatPattern(formatString, capture)
local pattern = gsub(formatString, "%%%d+%$", "%%")
pattern = gsub(pattern, "[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0")
return (gsub(pattern, "%%([sd])", capture and CAPTURES or MATCHES))
end
local function formatPieces(formatString)
local pieces, n, i = {}, 0, 1
while i <= #formatString do
local first, last, number, spec = find(formatString, "%%(%d*)%$?([sd%%])", i)
if not first then
pieces[#pieces + 1] = sub(formatString, i)
break
end
if first > i then
pieces[#pieces + 1] = sub(formatString, i, first - 1)
end
if spec == "%" then
pieces[#pieces + 1] = "%"
else
if number ~= "" then
number = tonumber(number)
else
n = n + 1
number = n
end
pieces[#pieces + 1] = { number = number, spec = spec }
end
i = last + 1
end
return pieces
end
function Text.Fill(formatString, args)
local out = {}
for _, piece in ipairs(formatPieces(formatString)) do
if type(piece) == "table" then
out[#out + 1] = tostring(args[piece.number] or "")
else
out[#out + 1] = piece
end
end
return concat(out)
end
function Text.FormatArgs(formatString, text, known)
known = known or {}
local pattern, order = { "^" }, {}
for _, piece in ipairs(formatPieces(formatString)) do
if type(piece) == "table" then
local given = known[piece.number]
if type(given) == "string" then
pattern[#pattern + 1] = (gsub(given, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
else
pattern[#pattern + 1] = "(" .. (type(given) == "table" and given.pattern
or piece.spec == "d" and "%d+" or ".-") .. ")"
order[#order + 1] = piece.number
end
else
pattern[#pattern + 1] = (gsub(piece, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end
end
pattern[#pattern + 1] = "$"
local found = { match(text, concat(pattern)) }
if found[1] == nil then
return nil
end
local args = {}
for number, value in pairs(known) do
if type(value) == "string" then
args[number] = value
end
end
for i, number in ipairs(order) do
args[number] = found[i]
end
return args
end
local function linkSpans(text)
local spans, from = {}, 1
while true do
local s, e = find(text, "|H.-|h.-|h", from)
if not s then
return spans
end
local colorStart = find(sub(text, 1, s - 1), "|c%x%x%x%x%x%x%x%x$")
or find(sub(text, 1, s - 1), "|cn[^:|]*:$")
s = colorStart or s
if sub(text, e + 1, e + 2) == "|r" then
e = e + 2
end
spans[#spans + 1] = { s, e }
from = e + 1
end
end
function Text.Split(text, limit)
local pieces = {}
text = strtrim(text)
while #text > limit do
local spans = linkSpans(text)
local function inside(i)
for _, span in ipairs(spans) do
if span[1] < i and i <= span[2] then
return true
end
end
return false
end
local cut
for i = limit + 1, 2, -1 do
if sub(text, i, i) == " " and not inside(i) then
cut = i
break
end
end
if not cut then
cut = limit + 1
while cut > 2 and inside(cut) do
cut = cut - 1
end
for _, span in ipairs(spans) do
if span[1] < cut and cut <= span[2] then
cut = span[2] + 1
end
end
end
pieces[#pieces + 1] = strtrim(sub(text, 1, cut - 1))
text = strtrim(sub(text, cut))
end
if text ~= "" then
pieces[#pieces + 1] = text
end
return pieces
end
