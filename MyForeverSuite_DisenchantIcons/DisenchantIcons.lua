local _, ns = ...
local _G, pairs, ipairs, wipe, strfind, setmetatable, type = _G, pairs, ipairs, wipe, strfind, setmetatable, type
local C_Item, C_Spell, GetFileIDFromPath = C_Item, C_Spell, GetFileIDFromPath
local L = ns.L
local ItemButtons = ns.ItemButtons
local Disenchant = ns.Disenchant
local Prices = ns.Prices
local module = ns.NewModule("DisenchantIcons", L.DISENCHANTICONS_DESC, {
enabled = false,
enchanter = true,
skipSold = false,
icon = "roll",
opacity = 100,
border = "off",
tooltip = true,
corner = "BOTTOMRIGHT",
size = 18,
padding = 1,
bags = true,
bank = true,
auction = false,
loot = true,
})
module.title = L.DISENCHANTICONS_TITLE
module.presets = { developer = { options = { border = "purple" } } }
module.category = "items"
module.added = "1.10.0"
local SECTION_ITEMS, SECTION_ICON = L.DISENCHANTICONS_SECTION_ITEMS, L.DISENCHANTICONS_SECTION_ICON
local DISENCHANT = ns.Data.Spell("DISENCHANT")
ns.Spellbook.RequireSpell(module, DISENCHANT, L.DISENCHANT_NEEDS_ENCHANTING)
local SPELL_ICON = { "spell", L.DISENCHANTICONS_ICON_SPELL, spell = DISENCHANT,
file = "Interface\\Icons\\INV_Enchant_Disenchant", crop = { 0.08, 0.92, 0.08, 0.92 } }
local ICONS = {
{ "roll", L.DISENCHANTICONS_ICON_ROLL, atlas = "lootroll-toast-icon-disenchant-up" },
{ "rune", L.DISENCHANTICONS_ICON_RUNE, atlas = "worldquest-icon-enchanting" },
}
local ICON_BY_KEY, ICON_CHOICES = {}, {}
for _, icon in ipairs(ICONS) do
if ns.Frames.HasAtlas(icon.atlas) then
ICON_BY_KEY[icon[1]] = icon
ICON_CHOICES[#ICON_CHOICES + 1] = { icon[1], icon[2] }
end
end
if not ICON_CHOICES[1] then
ICON_BY_KEY.spell = SPELL_ICON
ICON_CHOICES[1] = { SPELL_ICON[1], SPELL_ICON[2] }
end
module.defaults.icon = ICON_CHOICES[1][1]
ICON_CHOICES[#ICON_CHOICES + 1] = { "none", L.DISENCHANTICONS_ICON_NONE }
local BORDER_FILE = "Interface\\Common\\WhiteIconFrame"
local COLORS = {
purple = { 0.64, 0.21, 0.93 },
blue = { 0, 0.44, 0.87 },
green = { 0.12, 1, 0 },
gold = { 1, 0.82, 0 },
white = { 1, 1, 1 },
}
local hasBorder = not GetFileIDFromPath or GetFileIDFromPath(BORDER_FILE) ~= nil
module.options = {
{
key = "enchanter", name = L.DISENCHANTICONS_ENCHANTER, description = L.DISENCHANTICONS_ENCHANTER_DESC,
section = SECTION_ITEMS,
},
{
key = "skipSold", name = L.DISENCHANTICONS_SKIP_SOLD, description = L.DISENCHANTICONS_SKIP_SOLD_DESC,
section = SECTION_ITEMS,
available = function()
return Prices.Available()
end,
needs = L.DISENCHANTICONS_NEEDS_PRICES,
},
{
key = "icon", name = L.DISENCHANTICONS_ICON, description = L.DISENCHANTICONS_ICON_DESC,
section = SECTION_ICON, choices = ICON_CHOICES,
},
{
key = "opacity", name = L.DISENCHANTICONS_OPACITY, description = L.DISENCHANTICONS_OPACITY_DESC,
section = SECTION_ICON, min = 10, max = 100, step = 5, format = "%d%%",
shown = function(db)
return db.icon ~= "none"
end,
},
{
key = "border", name = L.DISENCHANTICONS_BORDER, description = L.DISENCHANTICONS_BORDER_DESC,
section = SECTION_ICON,
choices = {
{ "off", L.DISENCHANTICONS_BORDER_NONE },
{ "purple", L.DISENCHANTICONS_COLOR_PURPLE },
{ "blue", L.DISENCHANTICONS_COLOR_BLUE },
{ "green", L.DISENCHANTICONS_COLOR_GREEN },
{ "gold", L.DISENCHANTICONS_COLOR_GOLD },
{ "white", L.DISENCHANTICONS_COLOR_WHITE },
},
available = function()
return hasBorder
end,
needs = L.SETTINGS_NEEDS_CLIENT,
},
{
key = "tooltip", name = L.DISENCHANTICONS_TOOLTIP, description = L.DISENCHANTICONS_TOOLTIP_DESC,
section = SECTION_ICON, requires = "border",
},
ItemButtons.CornerOption(L.DISENCHANTICONS_CORNER_DESC, SECTION_ICON, {
conflicts = {
{
module = "UpgradeArrows", key = "corner", text = L.ICONMARK_CONFLICT_ARROW,
when = function(db, other)
return db.corner == other.corner
end,
},
{
module = "UpgradeArrows", key = "downCorner", text = L.ICONMARK_CONFLICT_DOWN,
when = function(db, other)
return other.downgrades and db.corner == other.downCorner and other.downCorner ~= other.corner
end,
},
{
module = "AppearanceIcons", key = "corner", text = L.DISENCHANTICONS_CONFLICT_APPEARANCE,
when = function(db, other)
return db.corner == other.corner
end,
},
},
}),
ItemButtons.SizeOption(L.DISENCHANTICONS_SIZE, L.DISENCHANTICONS_SIZE_DESC, SECTION_ICON),
ItemButtons.PaddingOption(SECTION_ICON),
ItemButtons.PlaceOption("bags", L.DISENCHANTICONS_BAGS_DESC),
ItemButtons.PlaceOption("bank", L.DISENCHANTICONS_BANK_DESC),
ItemButtons.PlaceOption("auction", L.DISENCHANTICONS_AUCTION_DESC),
ItemButtons.PlaceOption("loot", L.DISENCHANTICONS_LOOT_DESC),
}
local knowsEnchanting = false
local minSkill = _G.ITEM_DISENCHANT_MIN_SKILL and ns.Text.FormatPattern(_G.ITEM_DISENCHANT_MIN_SKILL)
local function tooltipAllows(link)
local lines = ItemButtons.TooltipLines(link)
if not lines then
return nil
end
local never = _G.ITEM_DISENCHANT_NOT_DISENCHANTABLE
for i = 2, #lines do
local text = lines[i].leftText
if ns.IsText(text) then
if never and text == never then
return false
end
if knowsEnchanting and minSkill and strfind(text, minSkill) and ItemButtons.IsRedLine(lines[i]) then
return false
end
end
end
return true
end
local Profiler = ns.Profiler
local PART_LOOKUP = Profiler.Part(module, L.DISENCHANTICONS_PART_LOOKUP)
local results = {}
local waiting = {}
local function lookup(link)
local itemID = C_Item.GetItemInfoInstant(link)
if not itemID then
return false
end
local result = results[itemID]
if result ~= nil then
return result
end
local _, _, quality, itemLevel, _, _, _, _, equipLoc, _, _, classID = C_Item.GetItemInfo(itemID)
if not quality then
waiting[itemID] = true
return false
end
local outcomes, bracket = Disenchant.ForItem(classID, quality, equipLoc, itemLevel)
if not bracket then
results[itemID] = false
return false
end
result = { itemID = itemID, outcomes = outcomes }
local allows = Profiler.Call(PART_LOOKUP, tooltipAllows, link)
if allows == nil then
waiting[itemID] = true
return result
end
results[itemID] = allows and result
return results[itemID]
end
local function soldBetter(result)
if not (module.db.skipSold and Prices.Available() and result.outcomes) then
return false
end
local sell = Prices.Vendor(result.itemID)
if not (sell and sell > 0) then
return false
end
local value, missing = Disenchant.Value(result.outcomes, Prices.Auction)
return missing == 0 and sell > value
end
local function disenchantable(link)
if not link then
return false
end
local result = lookup(link)
return result and not soldBetter(result) or false
end
local marks = ItemButtons.Overlays(function(icon)
return icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 7)
end)
local borders = ItemButtons.Overlays(function(icon)
local border = icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 6)
border:SetTexture(BORDER_FILE)
return border
end)
local styled = setmetatable({}, { __mode = "k" })
local function style(mark)
local db = module.db
local key = db.icon .. "|" .. db.opacity
if styled[mark] == key then
return
end
styled[mark] = key
local icon = ICON_BY_KEY[db.icon] or ICON_BY_KEY[module.defaults.icon]
if icon.atlas then
mark:SetAtlas(icon.atlas)
mark:SetTexCoord(0, 1, 0, 1)
else
local texture = icon.spell and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(icon.spell)
mark:SetTexture(texture or icon.file)
mark:SetTexCoord(icon.crop[1], icon.crop[2], icon.crop[3], icon.crop[4])
end
mark:SetAlpha(db.opacity / 100)
end
local function placeBorder(border, icon, color)
border:SetAllPoints(icon)
border:SetVertexColor(color[1], color[2], color[3])
end
local walk = ItemButtons.Walk(module, function(icon, link, place, a)
if place == "auction" then
link = link and a and "item:" .. a
end
local db = module.db
local can = link and disenchantable(link) or false
local mark = marks:Set(icon, can and db.icon ~= "none")
if mark then
style(mark)
ItemButtons.PlaceMark(mark, icon, db)
end
local color = hasBorder and COLORS[db.border] or nil
local border = borders:Set(icon, can and color and true or false)
if border then
placeBorder(border, icon, color)
end
end, {
places = { "bags", "bank", "auction", "loot" },
shows = function(place)
local db = module.db
return db[place] and (knowsEnchanting or not db.enchanter)
end,
})
ns.ItemTooltip.OnBorderColor(function(item)
local db = module.db
if not (module.enabled and db.tooltip and (knowsEnchanting or not db.enchanter)) then
return nil, nil, nil
end
local color = hasBorder and COLORS[db.border]
if not color then
return nil, nil, nil
end
local link = type(item) == "number" and "item:" .. item or item
if type(link) == "string" and disenchantable(link) then
return color[1], color[2], color[3]
end
return nil, nil, nil
end)
local function refresh()
walk:Refresh()
end
local forget
local function forgetNo()
for itemID, result in pairs(results) do
if not result then
results[itemID] = nil
end
end
end
local refreshSoon = ns.Frames.Coalesce(function()
if forget then
forget = false
forgetNo()
end
if module.enabled then
refresh()
end
end, 0.5, module)
local function onSkillChanged()
knowsEnchanting = ns.Spellbook.IsKnown(DISENCHANT)
forget = true
refreshSoon()
end
local function onItemInfo(_, itemID)
if itemID and waiting[itemID] then
waiting[itemID] = nil
refreshSoon()
end
end
Prices.OnChanged(function()
if module.enabled and module.db.skipSold then
refreshSoon()
end
end)
function module:OnEnable()
knowsEnchanting = ns.Spellbook.IsKnown(DISENCHANT)
walk:Hook()
self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
self:On("SKILL_LINES_CHANGED", onSkillChanged)
self:On("LEARNED_SPELL_IN_SKILL_LINE", onSkillChanged)
refresh()
end
function module:OnDisable()
walk:Stop()
forget = false
wipe(results)
wipe(waiting)
marks:HideAll()
borders:HideAll()
end
function module:OnOptionChanged()
if self.enabled then
refresh()
end
end
