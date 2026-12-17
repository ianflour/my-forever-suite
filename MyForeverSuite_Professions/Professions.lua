local _, ns = ...
local type, ipairs, pairs, sort = type, ipairs, pairs, table.sort
local C_TradeSkillUI = C_TradeSkillUI
local L = ns.L
local module = ns.NewModule("Professions", L.PROFESSIONS_DESC, {
enabled = false,
})
module.title = L.PROFESSIONS_TITLE
module.presets = { developer = { options = { craftingFlat = true } } }
module.category = "character"
module.added = "1.5.0"
ns.Migrate(7, function(db)
for _, root in ipairs(ns.Store.Roots(db)) do
local settings = type(root.settings) == "table" and root.settings
local colors = settings and type(settings.RecipeColors) == "table" and settings.RecipeColors
local tooltips = settings and type(settings.ItemTooltips) == "table" and settings.ItemTooltips
if colors or (tooltips and (tooltips.crafting ~= nil or tooltips.enabled == false
or tooltips.auction == false)) then
local new = type(settings.Professions) == "table" and settings.Professions or {}
settings.Professions = new
if colors then
ns.MoveSettings(colors, new, { recipeColors = "enabled", "highlight", "gray" })
if colors.enabled == false then
new.skillUps = false
end
end
if tooltips then
local shown = tooltips.enabled ~= false and tooltips.auction ~= false
if not shown then
new.crafting = false
elseif tooltips.crafting ~= nil then
new.crafting = tooltips.crafting
end
end
local any = false
for _, key in ipairs({ "recipeColors", "skillUps", "crafting" }) do
any = any or new[key] ~= false
end
if not any then
new.enabled = false
end
end
if settings then
settings.RecipeColors = nil
if tooltips then
tooltips.crafting, tooltips.craftingRows = nil, nil
end
end
local data = type(root.data) == "table" and root.data
local minimap = data and type(data.MinimapButton) == "table" and data.MinimapButton
local picks = minimap and type(minimap.quickToggles) == "table" and minimap.quickToggles
if picks then
if picks.RecipeColors ~= nil and picks.Professions == nil then
picks.Professions = picks.RecipeColors
end
picks.RecipeColors = nil
end
end
local data = type(db.data) == "table" and db.data
local tooltips = data and type(data.ItemTooltips) == "table" and data.ItemTooltips
if tooltips and type(tooltips.vendor) == "table" then
local new = type(data.Professions) == "table" and data.Professions or {}
data.Professions = new
if type(new.vendor) ~= "table" then
new.vendor = tooltips.vendor
end
tooltips.vendor = nil
end
local seen = type(db.seenModules) == "table" and db.seenModules
if seen and seen.RecipeColors ~= nil then
if seen.Professions == nil then
seen.Professions = seen.RecipeColors
end
seen.RecipeColors = nil
end
end)
local internal = {}
module.internal = internal
function internal.ListHasSkillUps()
local T = C_TradeSkillUI
if not T then
return false
end
if T.IsTradeSkillGuild and T.IsTradeSkillGuild() then
return false
end
if T.IsNPCCrafting and T.IsNPCCrafting() then
return false
end
if T.IsRuneforging and T.IsRuneforging() then
return false
end
return true
end
function internal.SkillOf(recipeID)
local T = C_TradeSkillUI
if not (T and T.GetTradeSkillLineForRecipe and recipeID) then
return nil
end
local line, _, parent = T.GetTradeSkillLineForRecipe(recipeID)
local progress = ns.Professions.Progress
return (parent and progress(parent)) or (line and progress(line)) or nil
end
local difficultyColors
function internal.DifficultyColors()
if difficultyColors == nil then
difficultyColors = false
local E = Enum and Enum.TradeskillRelativeDifficulty
if E and DIFFICULT_DIFFICULTY_COLOR and FAIR_DIFFICULTY_COLOR and EASY_DIFFICULTY_COLOR then
difficultyColors = {
[E.Optimal] = DIFFICULT_DIFFICULTY_COLOR,
[E.Medium] = FAIR_DIFFICULTY_COLOR,
[E.Easy] = EASY_DIFFICULTY_COLOR,
[E.Trivial] = TRIVIAL_DIFFICULTY_COLOR or GRAY_FONT_COLOR,
}
end
end
return difficultyColors
end
local ROW_X, ROW_Y, ROW_GAP = 14, -17, 10
local ROW_RIGHT = 16
local onRow = {}
local fitRow = {}
local function rowWidth(form, icon)
local right, left = form.GetRight and form:GetRight(), icon.GetRight and icon:GetRight()
if right and left then
return right - left - ROW_X - ROW_RIGHT
end
end
function internal.PlaceOnForm(form, order, region, fit)
onRow[order] = region
fitRow[order] = region and fit or nil
local icon = form and form.OutputIcon
if not icon then
return
end
local orders = {}
for key in pairs(onRow) do
orders[#orders + 1] = key
end
sort(orders)
local room = rowWidth(form, icon)
if room then
for _, key in ipairs(orders) do
if not fitRow[key] then
room = room - onRow[key]:GetWidth() - ROW_GAP
end
end
for _, key in ipairs(orders) do
if fitRow[key] then
fitRow[key](room)
end
end
end
local previous
for _, key in ipairs(orders) do
local item = onRow[key]
item:ClearAllPoints()
if previous then
item:SetPoint("LEFT", previous, "RIGHT", ROW_GAP, 0)
else
item:SetPoint("LEFT", icon, "RIGHT", ROW_X, ROW_Y)
end
previous = item
end
end
local provider = {
Levels = function(abilityID)
local entry = type(abilityID) == "number" and internal.recipes and internal.recipes[abilityID]
if not entry then
return nil
end
return ns.Professions.RecipeLevels(entry[1], entry[2]), entry[3]
end,
}
function module:OnEnable()
ns.Providers.Set("recipeLevels", provider)
end
function module:OnDisable()
ns.Providers.Set("recipeLevels", nil)
end
module.notice = {
{
text = L.PROFESSIONS_NO_PRICES,
description = L.PROFESSIONS_NO_PRICES_DESC,
shown = function()
return ns.PartOn(module, "crafting") and not ns.Prices.Available()
end,
},
}
