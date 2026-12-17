local _, ns = ...
local setmetatable, ipairs, pairs, pcall = setmetatable, ipairs, pairs, pcall
local L = ns.L
local Professions = ns.Professions
local professions = ns.modules.Professions
local internal = professions.internal
local module = professions:NewPart({
key = "recipeColors", name = L.PROFESSIONS_COLORS, description = L.PROFESSIONS_COLORS_DESC,
section = L.PROFESSIONS_COLORS,
}, {
highlight = true,
gray = true,
})
module:AddOptions({
{ key = "highlight", name = L.PROFESSIONS_HIGHLIGHT, description = L.PROFESSIONS_HIGHLIGHT_DESC },
{ key = "gray", name = L.PROFESSIONS_GRAY, description = L.PROFESSIONS_GRAY_DESC },
})
local HIGHLIGHTS = { "SelectedOverlay", "HighlightOverlay" }
local tinted = setmetatable({}, { __mode = "k" })
local function tint(row, r, g, b)
tinted[row] = r and true or nil
for _, key in ipairs(HIGHLIGHTS) do
local texture = row[key]
if texture and texture.SetVertexColor then
if r then
texture:SetDesaturated(true)
texture:SetVertexColor(r, g, b)
else
texture:SetDesaturated(false)
texture:SetVertexColor(1, 1, 1)
end
end
end
end
local function paint(row, node)
if not (row and row.Label) then
return
end
if not module.enabled then
tint(row)
return
end
local info = Professions.RowRecipe(row, node)
local all = internal.DifficultyColors()
if not (all and info and info.learned and not info.disabled and internal.ListHasSkillUps()) then
tint(row)
return
end
local color
if info.canSkillUp then
color = all[info.relativeDifficulty]
elseif module.db.gray then
color = all[Enum.TradeskillRelativeDifficulty.Trivial]
end
if not color then
tint(row)
return
end
local r, g, b = color:GetRGB()
tint(row, module.db.highlight and r or nil, g, b)
if row.IsMouseOver and row:IsMouseOver() then
return
end
row.Label:SetVertexColor(r, g, b)
if row.Count then
row.Count:SetVertexColor(r, g, b)
end
end
local function onLeave(row)
paint(row)
end
local ROW_HOOKS = { Init = paint, OnLeave = onLeave }
local function catchUp()
Professions.EachRecipeRow(paint)
end
local catchUpSoon = ns.Frames.Coalesce(catchUp, nil, module)
local function hook()
return Professions.HookRecipeRows(module, ROW_HOOKS)
end
function module:OnEnable()
Professions.WatchWindow(self, hook, catchUpSoon)
catchUp()
end
function module:OnDisable()
for row in pairs(tinted) do
tint(row)
end
local page = _G.ProfessionsFrame and _G.ProfessionsFrame.CraftingPage
local hideCount = page and page.RecipeList and page.RecipeList.hideCraftableCount
Professions.EachRecipeRow(function(row)
if row.Init and row.GetElementData then
local node = row:GetElementData()
if node then
pcall(row.Init, row, node, hideCount)
end
end
end)
end
function module:OnOptionChanged()
catchUp()
end
