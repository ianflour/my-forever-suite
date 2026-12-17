local _, ns = ...
local ipairs, pairs = ipairs, pairs
local format, tostring, type, sort, concat = string.format, tostring, type, table.sort, table.concat
local C_TradeSkillUI = C_TradeSkillUI
local L = ns.L
local Professions = ns.Professions
local professions = ns.modules.Professions
local internal = professions.internal
local module = professions:NewPart({
key = "skillUps", name = L.PROFESSIONS_SKILLUPS, description = L.PROFESSIONS_SKILLUPS_DESC,
section = L.PROFESSIONS_SKILLUPS,
}, {
skillUpsRows = "left",
skillUpsDetail = true,
})
module:AddOptions({
{
key = "skillUpsRows", name = L.PROFESSIONS_POINTS, description = L.PROFESSIONS_POINTS_DESC,
choices = {
{ "left", L.PROFESSIONS_POINTS_LEFT },
{ "gray", L.PROFESSIONS_POINTS_GRAY },
{ "off", L.PROFESSIONS_POINTS_OFF },
},
},
{ key = "skillUpsDetail", name = L.PROFESSIONS_DETAIL, description = L.PROFESSIONS_DETAIL_DESC },
})
local skillOf = internal.SkillOf
local function grayAt(info)
local level = info and info.maxTrivialLevel
if type(level) == "number" and level > 0 then
return level
end
end
local function counts(info)
return info and info.learned and not info.disabled and grayAt(info) and internal.ListHasSkillUps()
end
local numberColumn = Professions.NewRowColumn(20, 20, 2)
local numbers = ns.ItemButtons.Overlays(function(row)
local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
text:SetJustifyH("RIGHT")
text:SetTextColor(GRAY_FONT_COLOR:GetRGB())
return text
end)
local function numbersOn()
return module.enabled and module.db.skillUpsRows ~= "off"
end
local function rowNumber(row, node)
if not (row and row.Label) then
return
end
local value
if numbersOn() then
local info = Professions.RowRecipe(row, node)
local gray = counts(info) and info.canSkillUp and grayAt(info)
value = gray
if gray and module.db.skillUpsRows == "left" then
local skill = skillOf(info.recipeID)
value = skill and gray - skill
if value and value <= 0 then
value = nil
end
end
end
numberColumn:Use(numbersOn() and internal.ListHasSkillUps())
local text = numbers:Set(row, value)
if text then
text:SetText(value)
end
numberColumn:Place(row, text)
end
local ROW_HOOKS = { Init = rowNumber }
local DETAIL_ORDER = 20
local detail
local function detailText(info)
local gray = counts(info) and grayAt(info)
if not gray then
return nil
elseif not info.canSkillUp then
return format(L.PROFESSIONS_DETAIL_DONE, gray)
end
local skill = skillOf(info.recipeID)
local left = skill and gray - skill
if left and left > 0 then
return format(L.PROFESSIONS_DETAIL_MORE, gray,
GRAY_FONT_COLOR:WrapTextInColorCode(format(L.PROFESSIONS_DETAIL_LEFT, left)))
elseif left then
return format(L.PROFESSIONS_DETAIL_DONE, gray)
end
return format(L.PROFESSIONS_DETAIL_UNTIL, gray)
end
local function drawDetail(form, info)
local icon, name = form and form.OutputIcon, form and form.OutputText
local text = module.enabled and module.db.skillUpsDetail and not internal.barOnForm and icon
and name and icon:IsShown() and name:IsShown() and detailText(info)
if not text then
if detail then
detail:Hide()
internal.PlaceOnForm(form, DETAIL_ORDER, nil)
end
return
end
if not detail then
local font = _G.GameFontHighlightSmall2 and "GameFontHighlightSmall2" or "GameFontHighlightSmall"
detail = form:CreateFontString(nil, "OVERLAY", font)
detail:SetJustifyH("LEFT")
end
detail:SetText(text)
detail:Show()
internal.PlaceOnForm(form, DETAIL_ORDER, detail)
end
internal.RedrawDetail = drawDetail
local function catchUp()
Professions.EachRecipeRow(rowNumber)
local form = Professions.RecipeForm()
if form then
drawDetail(form, form.currentRecipeInfo)
end
end
local function hook()
module:Hook(Professions.RecipeForm(), "Init", drawDetail)
return Professions.HookRecipeRows(module, ROW_HOOKS)
end
local catchUpSoon = ns.Frames.Coalesce(catchUp, nil, module)
function module:OnEnable()
Professions.WatchWindow(self, hook, catchUpSoon)
self:On("SKILL_LINES_CHANGED", catchUpSoon)
self:On("CHAT_MSG_SKILL", catchUpSoon)
catchUp()
end
function module:OnDisable()
numbers:HideAll()
numberColumn:Use(false)
if detail then
detail:Hide()
internal.PlaceOnForm(Professions.RecipeForm(), DETAIL_ORDER, nil)
end
end
function module:OnOptionChanged()
catchUp()
end
local DUMP_ROWS = 10
local function fields(info)
local list = {}
for key, value in pairs(info) do
if type(value) ~= "table" and type(value) ~= "function" then
list[#list + 1] = tostring(key) .. "=" .. tostring(value)
end
end
sort(list)
return concat(list, ", ")
end
local function dumpRecipes()
local T = C_TradeSkillUI
local ids = T and T.GetAllRecipeIDs and T.GetAllRecipeIDs()
if not (ids and #ids > 0 and T.GetRecipeInfo) then
ns.Print(L.PROFESSIONS_DUMP_NONE)
return
end
for _, get in ipairs({ "GetBaseProfessionInfo", "GetChildProfessionInfo" }) do
local profession = T[get] and T[get]()
if profession then
ns.Print(format(L.PROFESSIONS_DUMP_SKILL, get, tostring(profession.professionName),
tostring(profession.professionID), tostring(profession.skillLevel),
tostring(profession.maxSkillLevel)))
end
end
local form = Professions.RecipeForm()
local selected = form and form.currentRecipeInfo
local known, given, listed = 0, 0, 0
for _, id in ipairs(ids) do
local info = T.GetRecipeInfo(id)
if info and info.learned then
known = known + 1
selected = selected or info
if type(info.maxTrivialLevel) == "number" and info.maxTrivialLevel > 0 then
given = given + 1
end
if listed < DUMP_ROWS then
listed = listed + 1
ns.Print(format(L.PROFESSIONS_DUMP_ROW, tostring(info.name), id,
tostring(info.maxTrivialLevel), tostring(info.relativeDifficulty),
tostring(info.numSkillUps)))
end
end
end
if selected then
ns.Print(format(L.PROFESSIONS_DUMP_FIELDS, tostring(selected.name), fields(selected)))
local line, parent
if T.GetTradeSkillLineForRecipe then
local first, _, third = T.GetTradeSkillLineForRecipe(selected.recipeID)
line, parent = first, third
end
ns.Print(format(L.PROFESSIONS_DUMP_LINE, tostring(line), tostring(parent),
tostring(skillOf(selected.recipeID))))
end
ns.Print(format(L.PROFESSIONS_DUMP_COUNT, given, known))
end
professions.debugActions = {
{
name = L.PROFESSIONS_DUMP, button = L.PROFESSIONS_DUMP_BUTTON,
description = L.PROFESSIONS_DUMP_DESC, section = L.DEBUG_SECTION_DIAGNOSTICS,
whileOff = true, fn = dumpRecipes,
},
}
