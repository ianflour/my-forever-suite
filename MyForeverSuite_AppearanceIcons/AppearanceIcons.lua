local _, ns = ...
local _G, pairs, wipe = _G, pairs, wipe
local C_Item, C_TradeSkillUI = C_Item, C_TradeSkillUI
local GetTime = GetTime
local L = ns.L
local ItemButtons = ns.ItemButtons
local module = ns.NewModule("AppearanceIcons", L.APPEARANCEICONS_DESC, {
enabled = false,
corner = "TOPRIGHT",
size = 18,
padding = 1,
bags = true,
bank = true,
merchant = true,
auction = true,
loot = true,
professions = true,
recipeSpot = "right",
hideLine = false,
})
module.title = L.APPEARANCEICONS_TITLE
module.category = "items"
module.presets = { developer = { options = { hideLine = true } } }
module.added = "1.2.0"
local ATLAS = "poi-transmogrifier"
module.options = {
ItemButtons.CornerOption(L.APPEARANCEICONS_CORNER_DESC, L.APPEARANCEICONS_SECTION_ICON, {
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
module = "AlreadyKnown", key = "corner", text = L.APPEARANCEICONS_CONFLICT_KNOWN,
when = function(db, other)
return db.corner == other.corner and other.style ~= "tint"
end,
},
},
}),
ItemButtons.SizeOption(L.APPEARANCEICONS_SIZE, L.APPEARANCEICONS_SIZE_DESC, L.APPEARANCEICONS_SECTION_ICON),
ItemButtons.PaddingOption(L.APPEARANCEICONS_SECTION_ICON),
ItemButtons.PlaceOption("bags", L.APPEARANCEICONS_BAGS_DESC),
ItemButtons.PlaceOption("bank", L.APPEARANCEICONS_BANK_DESC),
ItemButtons.PlaceOption("merchant", L.APPEARANCEICONS_MERCHANT_DESC),
ItemButtons.PlaceOption("auction", L.APPEARANCEICONS_AUCTION_DESC),
ItemButtons.PlaceOption("loot", L.APPEARANCEICONS_LOOT_DESC),
{ key = "professions", name = L.APPEARANCEICONS_PROFESSIONS, description = L.APPEARANCEICONS_PROFESSIONS_DESC,
section = L.ICONMARK_SECTION_SHOW },
{
key = "recipeSpot", name = L.APPEARANCEICONS_RECIPE_SPOT, description = L.APPEARANCEICONS_RECIPE_SPOT_DESC,
section = L.ICONMARK_SECTION_SHOW, requires = "professions",
choices = {
{ "right", L.APPEARANCEICONS_RECIPE_SPOT_RIGHT },
{ "before", L.APPEARANCEICONS_RECIPE_SPOT_BEFORE },
{ "after", L.APPEARANCEICONS_RECIPE_SPOT_AFTER },
},
},
{
key = "hideLine", name = L.APPEARANCEICONS_HIDE_LINE, description = L.APPEARANCEICONS_HIDE_LINE_DESC,
section = L.APPEARANCEICONS_SECTION_TOOLTIP, added = "1.5.0",
},
}
local RECHECK = 10
local WEAPON, ARMOR = 2, 4
local function tooltipUncollected(link)
local unknown = _G.TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN
if not unknown then
return false
end
local lines = ItemButtons.TooltipLines(link)
if not lines then
return nil
end
for i = 2, #lines do
local text = lines[i].leftText
if ns.IsText(text) and text == unknown then
return true
end
end
return false
end
local function skipLine(_, line)
if not module.db.hideLine then
return false
end
local unknown, text = _G.TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN, line and line.leftText
return unknown ~= nil and ns.IsText(text) and text == unknown
end
local results = {}
local checkedAt = {}
local MAX_ANSWERS = 1000
local answers = 0
local waiting = {}
local Profiler = ns.Profiler
local PART_LOOKUP = Profiler.Part(module, L.APPEARANCEICONS_PART_LOOKUP)
local function uncollected(link)
if not link then
return false
end
local itemID, _, _, _, _, classID = C_Item.GetItemInfoInstant(link)
if not itemID or (classID ~= WEAPON and classID ~= ARMOR) then
return false
end
local now = GetTime()
local result = results[link]
if result ~= nil and now - (checkedAt[link] or 0) < RECHECK then
return result
end
result = Profiler.Call(PART_LOOKUP, tooltipUncollected, link)
if result == nil then
waiting[itemID] = true
return false
end
if results[link] == nil then
if answers >= MAX_ANSWERS then
wipe(results)
wipe(checkedAt)
answers = 0
end
answers = answers + 1
end
results[link], checkedAt[link] = result, now
return result
end
local function forget()
wipe(results)
wipe(checkedAt)
answers = 0
end
local marks = ItemButtons.Overlays(function(icon)
return icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 7)
end)
local hasAtlas = false
local function setMark(icon, on)
local mark = marks:Set(icon, on and hasAtlas)
if not mark then
return
end
mark:SetAtlas(ATLAS)
ItemButtons.PlaceMark(mark, icon, module.db)
end
local walk = ItemButtons.Walk(module, function(icon, link, place, itemID)
if place == "auction" then
link = link and itemID and "item:" .. itemID
end
setMark(icon, link and uncollected(link))
end)
local ROW_SIZE = 14
local ARROW_LEFT = -9 + 26 - 13
local endColumn = ns.Professions.NewRowColumn(10, ROW_SIZE, 2)
local rowMarks = ItemButtons.Overlays(function(row)
return row:CreateTexture(nil, "OVERLAY", nil, 7)
end)
local outputs = {}
local function outputOf(recipeID)
local item = outputs[recipeID]
if item == nil then
local T = C_TradeSkillUI
local schematic = T and T.GetRecipeSchematic and T.GetRecipeSchematic(recipeID, false)
item = schematic and schematic.outputItemID or false
outputs[recipeID] = item
end
return item or nil
end
local function markRow(row, node)
if not (row and row.Label) then
return
end
local on = module.enabled and module.db.professions and hasAtlas
local recipeID
if on then
local info = ns.Professions.RowRecipe(row, node)
recipeID = info and info.recipeID
end
local spot = module.db.recipeSpot
local atEnd = spot ~= "after" and spot ~= "before"
endColumn:Use(on and atEnd)
local item = recipeID and outputOf(recipeID)
local mark = rowMarks:Set(row, item and uncollected("item:" .. item))
if not mark then
endColumn:Place(row, nil)
return
end
mark:SetAtlas(ATLAS)
mark:SetSize(ROW_SIZE, ROW_SIZE)
if atEnd then
endColumn:Place(row, mark)
return
end
endColumn:Place(row, nil)
mark:ClearAllPoints()
if spot == "after" then
local after = row.Count and row.Count:IsShown() and row.Count or row.Label
mark:SetPoint("LEFT", after, "RIGHT", 2, 0)
elseif spot == "before" then
local skillUps = row.SkillUps
local text = skillUps and skillUps:IsShown() and skillUps.Text
if text and text:IsShown() then
mark:SetPoint("RIGHT", text, "LEFT", -1, 0)
else
mark:SetPoint("RIGHT", row, "LEFT", ARROW_LEFT - 1, 0)
end
end
end
local ROW_HOOKS = { Init = markRow }
local function updateRecipes()
ns.Professions.EachRecipeRow(markRow)
end
local function hookRecipes()
ns.Professions.HookRecipeRows(module, ROW_HOOKS)
end
local function refresh()
updateRecipes()
walk:Refresh()
end
local refreshSoon = ns.Frames.Coalesce(function()
if module.enabled then
refresh()
end
end, 0.5, module)
local function onItemInfo(_, itemID)
local merchant = _G.MerchantFrame
if not ((itemID and waiting[itemID]) or (merchant and merchant:IsShown())) then
return
end
if itemID then
waiting[itemID] = nil
end
refreshSoon()
end
local function onCollectionChanged()
forget()
refreshSoon()
end
function module:OnEnable()
hasAtlas = ns.Frames.HasAtlas(ATLAS)
self:TooltipLinePreCall(TooltipDataProcessor and TooltipDataProcessor.AllTypes, skipLine)
ns.Professions.WatchWindow(self, hookRecipes, refreshSoon)
walk:Hook()
self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
self:On("PLAYER_EQUIPMENT_CHANGED", onCollectionChanged)
for _, event in pairs({ "TRANSMOG_COLLECTION_UPDATED", "TRANSMOG_COLLECTION_SOURCE_ADDED" }) do
if ns.HasEvent(event) then
self:On(event, onCollectionChanged)
end
end
refresh()
end
function module:OnDisable()
walk:Stop()
marks:HideAll()
rowMarks:HideAll()
endColumn:Use(false)
forget()
wipe(waiting)
end
function module:OnOptionChanged()
if self.enabled then
refresh()
end
end
