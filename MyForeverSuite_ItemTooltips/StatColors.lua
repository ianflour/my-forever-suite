local _, ns = ...
local type, setmetatable, pcall = type, setmetatable, pcall
local Enum, C_Item, ITEM_SPELL_TRIGGER_ONEQUIP = Enum, C_Item, ITEM_SPELL_TRIGGER_ONEQUIP
local L = ns.L
local ItemTooltip, ItemStats, Colors, Text = ns.ItemTooltip, ns.ItemStats, ns.Colors, ns.Text
local module = ns.modules.ItemTooltips:NewPart({
key = "statColors", name = L.ITEMTOOLTIPS_STATCOLORS, description = L.STATCOLORS_DESC,
section = L.STATCOLORS_TITLE, added = "1.0.0-beta.1",
}, {
statColors = true,
})
local short = ns.modules.ItemTooltips:NewPart({
key = "shortStats", name = L.ITEMTOOLTIPS_SHORTSTATS, description = L.SHORTSTATS_DESC,
section = L.SHORTSTATS_TITLE, added = "1.9.0",
}, {
shortStats = true,
shortCombat = true,
shortSpell = true,
shortRegen = true,
shortSkill = true,
})
local GROUP_OPTIONS = { combat = "shortCombat", spell = "shortSpell", regen = "shortRegen", skill = "shortSkill" }
short:AddOptions({
{ key = "shortCombat", name = L.SHORTSTATS_COMBAT, description = L.SHORTSTATS_COMBAT_DESC },
{ key = "shortSpell", name = L.SHORTSTATS_SPELL, description = L.SHORTSTATS_SPELL_DESC },
{ key = "shortRegen", name = L.SHORTSTATS_REGEN, description = L.SHORTSTATS_REGEN_DESC },
{ key = "shortSkill", name = L.SHORTSTATS_SKILL, description = L.SHORTSTATS_SKILL_DESC },
})
local PLAIN = Enum.TooltipDataLineType and Enum.TooltipDataLineType.None or 0
local NONE = {}
local itemStats = setmetatable({}, { __mode = "k" })
local function statsOf(data)
local raw = itemStats[data]
if raw then
return raw ~= NONE and raw or nil
end
local link = ns.IsText(data.hyperlink, true) and data.hyperlink
if not link and ns.IsText(data.guid, true) and C_Item.GetItemLinkByGUID then
local ok, byGUID = pcall(C_Item.GetItemLinkByGUID, data.guid)
link = ok and ns.IsText(byGUID, true) and byGUID
end
local id = not link and ItemTooltip.ItemID(data)
link = link or (id and "item:" .. id)
raw = link and C_Item.GetItemStats and C_Item.GetItemStats(link)
raw = ns.IsReadable(raw) and type(raw) == "table" and raw or nil
itemStats[data] = raw or NONE
return raw
end
local function isEquip(plain)
local equip = ITEM_SPELL_TRIGGER_ONEQUIP
return type(equip) == "string" and equip ~= "" and plain:sub(1, #equip) == equip
end
local function drawLine(tooltip, data, lineData)
local colors, shorten = module.enabled, short.enabled
if not (colors or shorten) or lineData.type ~= PLAIN then
return
end
local text = lineData.leftText
if not ns.IsText(text, true) or ns.IsText(lineData.rightText, true) then
return
end
local plain = Text.Plain(text)
local raw = isEquip(plain) and statsOf(data) or nil
local key, effect = ItemStats.LineStat(plain, raw)
local color = colors and key and Colors.STATS[key]
local group = shorten and key and effect and GROUP_OPTIONS[ItemStats.LineGroup(key)]
local brief = group and short.db[group] and ItemStats.ShortEffect(key, effect, raw)
if not (color or brief) then
return
end
local wrap = lineData.wrapText
wrap = ns.IsReadable(wrap) and wrap == true
local own = lineData.leftColor
own = ns.IsReadable(own) and type(own) == "table" and own.r and own or nil
if brief then
local r, g, b = 1, 1, 1
if color then
r, g, b = color[1], color[2], color[3]
elseif own then
r, g, b = own.r, own.g, own.b
end
tooltip:AddLine(brief, r, g, b, wrap)
return true
end
local line = plain
if effect then
local lead = plain:sub(1, #plain - #effect)
if own then
lead = Colors.Text(own, lead)
end
line = lead .. Colors.Code(color[1], color[2], color[3]) .. effect .. "|r"
end
tooltip:AddLine(line, color[1], color[2], color[3], wrap)
return true
end
function module:OnEnable()
ItemTooltip.ReplaceLine(drawLine, module)
end
function short:OnEnable()
ItemTooltip.ReplaceLine(drawLine, module)
end
