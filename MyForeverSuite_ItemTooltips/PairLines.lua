local _, ns = ...
local type, setmetatable, ipairs = type, setmetatable, ipairs
local find, gsub = string.find, string.gsub
local ARMOR_TEMPLATE, SHIELD_BLOCK_TEMPLATE = ARMOR_TEMPLATE, SHIELD_BLOCK_TEMPLATE
local ITEM_UNIQUE, ITEM_UNIQUE_MULTIPLE, ITEM_UNIQUE_EQUIPPABLE = ITEM_UNIQUE, ITEM_UNIQUE_MULTIPLE, ITEM_UNIQUE_EQUIPPABLE
local ITEM_BIND_QUEST, ITEM_SOULBOUND = ITEM_BIND_QUEST, ITEM_SOULBOUND
local ITEM_BIND_ON_PICKUP, ITEM_BIND_ON_EQUIP, ITEM_BIND_ON_USE = ITEM_BIND_ON_PICKUP, ITEM_BIND_ON_EQUIP, ITEM_BIND_ON_USE
local L = ns.L
local ItemTooltip, Text = ns.ItemTooltip, ns.Text
local module = ns.modules.ItemTooltips:NewPart({
key = "pairLines", name = L.ITEMTOOLTIPS_PAIRLINES, description = L.PAIRLINES_DESC,
section = L.PAIRLINES_TITLE, added = "1.10.0",
}, {
pairLines = true,
})
local LINE_BINDING = 20
local BINDINGS = {}
for _, text in ipairs({ ITEM_BIND_QUEST, ITEM_SOULBOUND, ITEM_BIND_ON_PICKUP, ITEM_BIND_ON_EQUIP, ITEM_BIND_ON_USE }) do
BINDINGS[text] = true
end
local function linePattern(text)
if type(text) ~= "string" or text == "" then
return nil
end
text = gsub(text, "%%%d*%$?[sd]", "\1")
text = gsub(text, "[%(%)%.%+%-%*%?%[%]%^%$%%]", "%%%0")
return "^" .. gsub(text, "\1", ".+") .. "$"
end
local ARMOR, BLOCK = linePattern(ARMOR_TEMPLATE), linePattern(SHIELD_BLOCK_TEMPLATE)
local UNIQUE_MANY = linePattern(ITEM_UNIQUE_MULTIPLE)
local function matches(plain, pattern)
return pattern ~= nil and find(plain, pattern) ~= nil
end
local function plainOf(lineData)
local text = lineData.leftText
if not ns.IsText(text, true) or ns.IsText(lineData.rightText, true) then
return nil
end
return Text.Plain(text)
end
local function isBinding(lineData, plain)
local kind = lineData.type
return (ns.IsReadable(kind) and kind == LINE_BINDING) or BINDINGS[plain] == true
end
local function isUnique(plain)
return plain == ITEM_UNIQUE or plain == ITEM_UNIQUE_EQUIPPABLE or matches(plain, UNIQUE_MANY)
end
local pairings = setmetatable({}, { __mode = "k" })
local drawn = setmetatable({}, { __mode = "k" })
local function pairsOf(data)
local found = pairings[data]
if found then
return found
end
found = {}
pairings[data] = found
local lines = ns.IsReadable(data.lines) and type(data.lines) == "table" and data.lines or {}
local i = 2
while i < #lines do
local first, second = lines[i], lines[i + 1]
local a, b = plainOf(first), plainOf(second)
if a and b and ((isBinding(first, a) and isUnique(b)) or (matches(a, ARMOR) and matches(b, BLOCK))) then
found[first] = second
i = i + 1
end
i = i + 1
end
return found
end
local function colorOf(lineData)
local color = lineData.leftColor
if ns.IsReadable(color) and type(color) == "table" and color.r then
return color.r, color.g, color.b
end
return 1, 1, 1
end
local function drawLine(tooltip, data, lineData)
if drawn[tooltip] == lineData then
drawn[tooltip] = nil
return true
end
if not module.enabled then
return
end
local second = pairsOf(data)[lineData]
if not second then
return
end
local r, g, b = colorOf(lineData)
local r2, g2, b2 = colorOf(second)
tooltip:AddDoubleLine(lineData.leftText, second.leftText, r, g, b, r2, g2, b2)
drawn[tooltip] = second
return true
end
function module:OnEnable()
ItemTooltip.ReplaceLine(drawLine, module)
end
