local _, ns = ...
local ipairs, pairs, type, setmetatable, GetLocale = ipairs, pairs, type, setmetatable, GetLocale
local gmatch, upper, concat = string.gmatch, string.upper, table.concat
local L = ns.L
local Fonts = {}
ns.Fonts = Fonts
Fonts.CHOICES = {
{ "Fonts\\FRIZQT__.TTF", L.FONT_FRIZQT },
{ "Fonts\\ARIALN.TTF", L.FONT_ARIALN },
{ "Fonts\\skurri.ttf", L.FONT_SKURRI },
{ "Fonts\\MORPHEUS.TTF", L.FONT_MORPHEUS },
}
local NON_ROMAN = { koKR = true, zhCN = true, zhTW = true, ruRU = true }
function Fonts.CanChange()
return not NON_ROMAN[GetLocale()]
end
function Fonts.ChoicesAfter(first)
local choices = { first }
for _, choice in ipairs(Fonts.CHOICES) do
choices[#choices + 1] = choice
end
return choices
end
Fonts.KEEP = "default"
Fonts.OUTLINES = {
{ "", L.FONT_OUTLINE_NONE },
{ "OUTLINE", L.FONT_OUTLINE_THIN },
{ "THICKOUTLINE", L.FONT_OUTLINE_THICK },
}
local OUTLINE_FLAGS = { OUTLINE = true, THICKOUTLINE = true, THICK = true }
local SLUG = "SLUG"
function Fonts.OutlineChoices(keep, has)
local choices = {}
if keep then
choices[1] = { Fonts.KEEP, L.FONT_OUTLINE_DEFAULT }
end
for _, choice in ipairs(Fonts.OUTLINES) do
if not has or has(choice[1]) then
choices[#choices + 1] = choice
end
end
return choices
end
local function withExtra(option, extra)
for key, value in pairs(extra or {}) do
option[key] = value
end
return option
end
function Fonts.OutlineOption(key, section, extra)
return withExtra({
key = key, name = L.FONT_OUTLINE, description = L.FONT_OUTLINE_DESC, section = section,
choices = Fonts.OutlineChoices(true),
}, extra)
end
function Fonts.SmoothOption(key, section, extra)
return withExtra({
key = key, name = L.FONT_SMOOTH, description = L.FONT_SMOOTH_DESC, section = section,
}, extra)
end
function Fonts.Flags(base, outline, smooth)
local keep = outline == nil or outline == Fonts.KEEP
local out, seen = {}, {}
local function add(flag)
if flag ~= "" and not seen[flag] then
seen[flag] = true
out[#out + 1] = flag
end
end
if type(base) == "string" then
for flag in gmatch(base, "[^,%s]+") do
flag = upper(flag)
if keep or not OUTLINE_FLAGS[flag] then
add(flag)
end
end
end
if not keep then
add(outline)
end
if smooth then
add(SLUG)
end
return concat(out, ", ")
end
local baseFlags = setmetatable({}, { __mode = "k" })
function Fonts.Set(region, file, size, outline, smooth)
local nowFile, nowSize, flags = region:GetFont()
if baseFlags[region] == nil then
baseFlags[region] = type(flags) == "string" and flags or ""
end
file, size = file or nowFile, size or nowSize
if not (file and size) then
return
end
region:SetFont(file, size, Fonts.Flags(baseFlags[region], outline, smooth))
end
function Fonts.Restore(region)
local flags = baseFlags[region]
if flags == nil then
return
end
baseFlags[region] = nil
local file, size = region:GetFont()
if file and size then
region:SetFont(file, size, flags)
end
end
function Fonts.BaseFlags(region)
return baseFlags[region]
end
