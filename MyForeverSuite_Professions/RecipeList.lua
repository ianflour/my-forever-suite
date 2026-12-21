local _, ns = ...
local _G, ipairs, pairs, type = _G, ipairs, pairs, type
local C_TradeSkillUI = C_TradeSkillUI
local Professions = ns.Professions
local professions = ns.modules.Professions
local internal = professions.internal
local List = {
adder = nil,
order = nil,
flat = nil,
}
internal.RecipeList = List
local GROUP_FAVORITE, GROUP_LEARNED = 1, 2
List.GROUP_LEARNED = GROUP_LEARNED
local function craftingPage()
local frame = _G.ProfessionsFrame
return frame and frame.CraftingPage
end
List.Page = craftingPage
local function recipeList()
local page = craftingPage()
return page and page.RecipeList
end
function List.OwnList()
local T = C_TradeSkillUI
if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo and internal.ListHasSkillUps()) then
return false
end
if T.IsTradeSkillLinked and T.IsTradeSkillLinked() then
return false
end
return not (T.IsTradeSkillGuildMember and T.IsTradeSkillGuildMember())
end
local theirs
local ours
local swapping
local categories = {}
local function categoryOf(id)
if categories[id] then
return categories[id]
end
local T = C_TradeSkillUI
local info = T.GetCategoryInfo and T.GetCategoryInfo(id)
if type(info) ~= "table" then
return nil
end
local own = {}
for key, value in pairs(info) do
own[key] = value
end
own.group, own.unlearned = GROUP_LEARNED, false
if type(own.uiOrder) ~= "number" then
own.uiOrder = 0
end
return own
end
local function recipeOf(node)
local data = node:GetData()
return data and data.recipeInfo
end
local function copyNode(parent, source, order)
local node = parent:Insert(source:GetData())
if source:IsCollapsed() then
node:SetCollapsed(true, false, true)
end
local children = source:GetNodes()
if order then
children = Professions.OrderAmong(children, recipeOf, order)
end
for _, child in ipairs(children) do
copyNode(node, child, order)
end
end
local function attach(parent, branch, collapses)
local info = branch.info
local node = parent:Insert({ categoryInfo = info, group = GROUP_LEARNED })
if collapses and collapses[info.categoryID] then
node:SetCollapsed(true, false, true)
end
for _, child in ipairs(branch.categories) do
attach(node, child, collapses)
end
if #branch.recipes > 0 then
node:Insert({ topPadding = true, order = -1 })
for _, recipe in ipairs(branch.recipes) do
node:Insert({ recipeInfo = recipe, order = 0 })
end
node:Insert({ bottomPadding = true, order = 1 })
end
end
local function read(provider)
local favorites, learned, ids, names = {}, {}, {}, {}
categories = {}
local function walk(node)
local data = node:GetData()
local category, info = data and data.categoryInfo, data and data.recipeInfo
if category and category.categoryID then
categories[category.categoryID] = category
end
if info then
if not info.learned then
return false
end
learned[#learned + 1] = info
ids[info.recipeID] = true
if type(info.name) == "string" then
names[info.name] = true
end
end
for _, child in ipairs(node:GetNodes()) do
if walk(child) == false then
return false
end
end
end
for _, top in ipairs(provider:GetRootNode():GetNodes()) do
local data = top:GetData()
if data and data.group == GROUP_FAVORITE then
favorites[#favorites + 1] = top
elseif walk(top) == false then
return nil
end
end
return { favorites = favorites, learned = learned, ids = ids, names = names }
end
local function gather(node, into, seen)
local info = recipeOf(node)
if info and not seen[info.recipeID] then
seen[info.recipeID] = true
into[#into + 1] = info
end
for _, child in ipairs(node:GetNodes()) do
gather(child, into, seen)
end
end
local function attachFlat(root, recipes, order)
table.sort(recipes, order)
for _, recipe in ipairs(recipes) do
root:Insert({ recipeInfo = recipe, order = 0 })
end
end
-- "No results" follows the list on screen: the game sets it from its own list after handing it over,
-- which a filter can leave empty while ours (with recipes it adds) isn't.
local fixingNoResults
local function noResults()
local list = recipeList()
local box = list and list.ScrollBox
local provider = box and box.GetDataProvider and box:GetDataProvider() or ours or theirs
if fixingNoResults or not (provider and list and list.NoResultsText) then
return
end
fixingNoResults = true
list.NoResultsText:SetShown(provider:IsEmpty())
fixingNoResults = false
end
List.NoResults = noResults
-- When the game's own list comes up empty it clears the recipe form, header and all, even though ours
-- shows recipes: pick the first one of ours again so the form isn't left blank.
local function firstRecipe(node)
for _, child in ipairs(node:GetNodes()) do
local data = child:GetData()
if data and data.recipeInfo then
return data.recipeInfo
end
local found = firstRecipe(child)
if found then
return found
end
end
end
local function afterPageInit()
noResults()
local page = craftingPage()
local form = page and page.SchematicForm
local list = page and page.RecipeList
if not (ours and form and list and list.SelectRecipe and form.GetRecipeInfo) or form:GetRecipeInfo() then
return
end
local box = list.ScrollBox
if not (box and box:GetDataProvider() == ours) then
return
end
local info = firstRecipe(ours:GetRootNode())
if info then
list:SelectRecipe(info)
end
end
local function give(box, provider, retain)
swapping = true
box:SetDataProvider(provider, retain)
swapping = false
end
local function build(box, retain)
local was = ours
ours = nil
local own = theirs and List.OwnList()
local order = own and List.order and List.order() or nil
local adder = List.adder
local spec, has
if own and adder and adder.wants() then
has = read(theirs)
spec = has and adder.add(has)
end
if adder and not spec then
adder.clear()
end
if not (own and (spec or order)) then
if was and theirs and box:GetDataProvider() == was then
give(box, theirs, retain)
noResults()
end
return
end
local provider = CreateTreeDataProvider()
local root = provider:GetRootNode()
if order and List.flat and List.flat() then
local recipes, seen = {}, {}
if not spec or spec.learned then
gather(theirs:GetRootNode(), recipes, seen)
end
for _, info in ipairs(spec and spec.recipes or {}) do
if not seen[info.recipeID] then
seen[info.recipeID] = true
recipes[#recipes + 1] = info
end
end
attachFlat(root, recipes, order)
elseif spec then
local recipes = {}
if spec.learned then
for i, info in ipairs(has.learned) do
recipes[i] = info
end
for _, favorite in ipairs(has.favorites) do
copyNode(root, favorite, order)
end
end
for _, info in ipairs(spec.recipes) do
recipes[#recipes + 1] = info
end
local page = craftingPage()
local collapses = page.GetCollapses and page:GetCollapses()
for _, branch in ipairs(Professions.RecipeTree(recipes, categoryOf, spec.searching, order)) do
attach(root, branch, collapses)
end
else
for _, top in ipairs(theirs:GetRootNode():GetNodes()) do
copyNode(root, top, order)
end
end
ours = provider
give(box, provider, retain)
noResults()
end
local function onSetDataProvider(box, provider, retain)
if swapping or not provider then
return
end
if provider == ours then
return
end
theirs = provider
build(box, retain)
end
function List.Refresh()
local list = recipeList()
local box = list and list.ScrollBox
if not box then
return
end
local current = box.GetDataProvider and box:GetDataProvider()
if current and current ~= ours then
theirs = current
end
if theirs then
build(box, ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition)
elseif List.adder then
List.adder.clear()
end
end
function List.Hook()
local page = craftingPage()
local box = page and page.RecipeList and page.RecipeList.ScrollBox
if not box then
return false
end
professions:Hook(box, "SetDataProvider", onSetDataProvider)
professions:Hook(page, "Init", afterPageInit)
local text = page.RecipeList.NoResultsText
if text then
professions:Hook(text, "SetShown", noResults)
professions:Hook(text, "Show", noResults)
end
return true
end
