local _, ns = ...
local ipairs, type, gsub = ipairs, type, string.gsub
local GameTooltip = GameTooltip
local NORMAL_FONT_COLOR, HIGHLIGHT_FONT_COLOR = NORMAL_FONT_COLOR, HIGHLIGHT_FONT_COLOR
local MapTooltip = {}
ns.MapTooltip = MapTooltip
local NBSP = "\194\160"
function MapTooltip.NoBreak(text)
return (gsub(text, " ", NBSP))
end
function MapTooltip.Detail(text)
return { text, HIGHLIGHT_FONT_COLOR }
end
function MapTooltip.Hint(text)
return { text, GREEN_FONT_COLOR }
end
function MapTooltip.Note(text)
local gray = ns.Colors.GRAY
return { text, { r = gray[1], g = gray[2], b = gray[3] } }
end
function MapTooltip.Side(side)
local name = ns.WorldMap.SideName(side or "")
if name then
return { name, ns.Colors.Faction(side) }
end
end
function MapTooltip.Pair(label, value, color)
return { label, HIGHLIGHT_FONT_COLOR, right = value, rightColor = color }
end
-- A colour may come as a colour object ({ r =, g =, b = }), as a list
-- ({ 1, 0.8, 0 }), or as the numbers right after the text in a line.
local function rgb(color, line, fallback)
if type(color) == "table" then
return color.r or color[1] or 1, color.g or color[2] or 1, color.b or color[3] or 1
elseif type(color) == "number" and line then
return color, line[3] or color, line[4] or color
end
return fallback.r, fallback.g, fallback.b
end
MapTooltip.RGB = rgb
function MapTooltip.AddLines(tooltip, lines)
local white, gold = HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR
for _, line in ipairs(lines or {}) do
local text, color = line, gold
if type(line) == "table" then
text, color = line[1] or line.text, line[2] or line.color or gold
end
if text ~= nil then
local r, g, b = rgb(color, type(line) == "table" and line or nil, gold)
if type(line) == "table" and line.right then
local rr, rg, rb = rgb(line.rightColor, nil, white)
tooltip:AddDoubleLine(tostring(text), tostring(line.right), r, g, b, rr, rg, rb)
else
tooltip:AddLine(tostring(text), r, g, b, true)
end
end
end
end
function MapTooltip.Show(owner, title, lines, kind, atCursor)
GameTooltip:SetOwner(owner, atCursor and "ANCHOR_CURSOR" or "ANCHOR_RIGHT")
local white, gold = HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR
local color = white
if type(title) == "table" then
title, color = title[1], title[2]
end
local r, g, b = rgb(color, nil, white)
title = tostring(title or "")
if kind then
GameTooltip:AddDoubleLine(title, tostring(kind), r, g, b, gold.r, gold.g, gold.b)
else
GameTooltip:SetText(title, r, g, b)
end
MapTooltip.AddLines(GameTooltip, lines)
GameTooltip:Show()
end
