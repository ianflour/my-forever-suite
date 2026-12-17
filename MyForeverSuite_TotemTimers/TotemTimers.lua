local _, ns = ...
local ipairs, pairs, next, min, max = ipairs, pairs, next, math.min, math.max
local L = ns.L
local EditMode = ns.EditMode
local module = ns.NewModule("TotemTimers", L.TOTEMTIMERS_DESC, {
enabled = false,
x = false,
y = false,
scale = 100,
dir = "RIGHT",
timer = "BELOW",
spacing = 0,
})
module.title = L.TOTEMTIMERS_TITLE
module.category = "units"
module.added = "1.11.0"
module.options = {
{
key = "dir", name = L.TOTEMTIMERS_DIR, description = L.TOTEMTIMERS_DIR_DESC, editMode = true,
choices = {
{ "RIGHT", L.LOOTROLLS_GROW_RIGHT }, { "LEFT", L.LOOTROLLS_GROW_LEFT },
{ "UP", L.LOOTROLLS_GROW_UP }, { "DOWN", L.LOOTROLLS_GROW_DOWN },
},
},
{
key = "timer", name = L.TOTEMTIMERS_TIMER, description = L.TOTEMTIMERS_TIMER_DESC, editMode = true,
choices = {
{ "BELOW", L.TOTEMTIMERS_BELOW }, { "ABOVE", L.TOTEMTIMERS_ABOVE },
{ "LEFT", L.LOOTROLLS_GROW_LEFT }, { "RIGHT", L.LOOTROLLS_GROW_RIGHT },
},
},
{
key = "spacing", name = L.TOTEMTIMERS_SPACING, description = L.TOTEMTIMERS_SPACING_DESC,
editMode = true, min = 0, max = 20, step = 1, format = L.ICONMARK_PIXELS,
},
}
local BUTTON = 37
local HALF = BUTTON / 2
local BLIZZ_SPACING = -6
local BLIZZ_LEFT, BLIZZ_TOP = 15, 2
local HAWK_SPELL = 1293241
local DIRS = { RIGHT = { 1, 0 }, LEFT = { -1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }
local TIMER_POINTS = {
BELOW = { "TOP", "BOTTOM", 0, 5 },
ABOVE = { "BOTTOM", "TOP", 0, -5 },
RIGHT = { "LEFT", "RIGHT", -4, 0 },
LEFT = { "RIGHT", "LEFT", 4, 0 },
}
local holder
local taken = setmetatable({}, { __mode = "k" })
local preview = {}
local editing = false
local function geometry(count)
local db = module.db
local step = BUTTON + BLIZZ_SPACING + db.spacing
local d = DIRS[db.dir] or DIRS.RIGHT
local centers = {}
local left, right, top, bottom = -HALF, HALF, HALF, -HALF
for i = 1, count do
local cx, cy = (i - 1) * step * d[1], (i - 1) * step * d[2]
centers[i] = { cx, cy }
left, right = min(left, cx - HALF), max(right, cx + HALF)
top, bottom = max(top, cy + HALF), min(bottom, cy - HALF)
end
return centers, left, right, top, bottom
end
local function setTimerPoint(button, timer)
local p = TIMER_POINTS[timer] or TIMER_POINTS.BELOW
button.Duration:ClearAllPoints()
button.Duration:SetPoint(p[1], button, p[2], p[3], p[4])
end
local function activeButtons()
local list = {}
local pool = TotemFrame and TotemFrame.totemPool
if pool then
for button in pool:EnumerateActive() do
if button:IsShown() then
list[#list + 1] = button
end
end
end
table.sort(list, function(a, b) return (a.layoutIndex or 0) < (b.layoutIndex or 0) end)
return list
end
local function blizzardSpot()
if TotemFrame and TotemFrame:IsShown() and TotemFrame:GetLeft() then
return TotemFrame, "TOPLEFT", 0, 0
end
local container = PlayerBottomManagedFrameContainer
local inner = container and container.BottomManagedLayoutContainer
if inner and inner:GetLeft() then
return inner, "TOPLEFT", 0, 0
end
local width = (inner and inner.fixedWidth) or 160
if container and container:GetTop() then
return container, "TOP", -width / 2, 0
end
return PlayerFrame, "BOTTOM", 30 - width / 2, 25
end
local function layout(buttons)
local db = module.db
local centers, left, right, top, bottom = geometry(max(#buttons, 1))
holder:SetSize(right - left, top - bottom)
for i, button in ipairs(buttons) do
button:ClearAllPoints()
button:SetPoint("CENTER", holder, "TOPLEFT", centers[i][1] - left, centers[i][2] - top)
setTimerPoint(button, db.timer)
end
local s = db.scale / 100
local moved = type(db.x) == "number" and type(db.y) == "number"
local ref, point, ox, oy = blizzardSpot()
local relScale = moved and UIParent:GetEffectiveScale() or ref:GetEffectiveScale()
holder:SetScale(relScale * s / holder:GetParent():GetEffectiveScale())
if moved then
EditMode.Place(holder, db.x, db.y)
else
holder:ClearAllPoints()
holder:SetPoint("TOPLEFT", ref, point, (ox + BLIZZ_LEFT) / s + HALF + left, (oy + BLIZZ_TOP) / s - HALF + top)
end
return moved, right, bottom, s
end
local function restore()
for button in pairs(taken) do
button:SetParent(TotemFrame)
setTimerPoint(button, "BELOW")
taken[button] = nil
end
local buttons = activeButtons()
for i, button in ipairs(buttons) do
button:ClearAllPoints()
button:SetPoint("TOPLEFT", TotemFrame, "TOPLEFT", BLIZZ_LEFT + (i - 1) * (BUTTON + BLIZZ_SPACING), BLIZZ_TOP)
end
if #buttons > 0 then
TotemFrame:SetSize(BLIZZ_LEFT + #buttons * BUTTON + (#buttons - 1) * BLIZZ_SPACING, BUTTON - BLIZZ_TOP)
end
end
local function examples()
local _, class = UnitClass("player")
if class == "SHAMAN" then
return {
{ icon = "Interface\\Icons\\Spell_Fire_SearingTotem", time = 42 },
{ icon = "Interface\\Icons\\Spell_Nature_StoneSkinTotem", time = 95 },
{ icon = "Interface\\Icons\\INV_Spear_04", time = 58 },
{ icon = "Interface\\Icons\\Spell_Nature_Windfury", time = 110 },
}
end
local icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(HAWK_SPELL)
or "Interface\\Icons\\Ability_Hunter_AnimalHandler"
return { { icon = icon, time = 9 }, { icon = icon, time = 17 } }
end
local function showPreview(on)
if on and #preview == 0 then
for i, sample in ipairs(examples()) do
local ok, button = pcall(CreateFrame, "Button", nil, holder, "TotemButtonTemplate")
if not ok then
break
end
button:EnableMouse(false)
for _, script in ipairs({ "OnClick", "OnEnter", "OnLeave", "OnUpdate" }) do
button:SetScript(script, nil)
end
button.Icon.Texture:SetTexture(sample.icon)
button.Icon.Texture:Show()
button.Icon.Cooldown:Hide()
button.Duration:SetText(SecondsToTimeAbbrev(sample.time))
button.Duration:Show()
preview[i] = button
end
end
for _, button in ipairs(preview) do
button:SetShown(on)
end
end
local function apply()
if not (TotemFrame and TotemFrame.totemPool and holder) then
return
end
holder:SetFrameStrata(TotemFrame:GetFrameStrata())
holder:SetFrameLevel(TotemFrame:GetFrameLevel())
local buttons = activeButtons()
for _, button in ipairs(buttons) do
if button:GetParent() ~= holder then
button:SetParent(holder)
taken[button] = true
end
end
local usePreview = editing and #buttons == 0
showPreview(usePreview)
local moved, right, bottom, s = layout(usePreview and preview or buttons)
if #buttons > 0 then
if moved then
TotemFrame:SetSize(0, 0)
else
TotemFrame:SetSize(BLIZZ_LEFT + (right + HALF) * s, (HALF - bottom) * s - BLIZZ_TOP)
end
end
end
local function onEditMode(active)
editing = active
apply()
end
function module:IsAvailable()
return TotemFrame ~= nil and TotemFrame.totemPool ~= nil
end
function module:OnEnable()
if not holder then
holder = CreateFrame("Frame", nil, PlayerFrame)
end
holder:Show()
EditMode.RegisterModule(self, holder, L.TOTEMTIMERS_TITLE, apply, onEditMode)
self:Hook(TotemFrame, "Layout", apply)
apply()
end
function module:OnDisable()
if holder then
EditMode.Unregister(holder)
showPreview(false)
holder:Hide()
end
if next(taken) then
restore()
end
end
function module:OnOptionChanged()
apply()
end
