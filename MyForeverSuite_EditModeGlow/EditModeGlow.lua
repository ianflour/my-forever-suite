local _, ns = ...
local ipairs, type, pcall = ipairs, type, pcall
local format = string.format
local CreateFrame, UIParent = CreateFrame, UIParent
local L = ns.L
local module = ns.NewModule("EditModeGlow", L.EDITMODEGLOW_DESC, {
enabled = false,
opacity = 40,
panel = true,
})
module.title = L.EDITMODEGLOW_TITLE
module.presets = { developer = { options = { opacity = 100 } } }
module.category = "interface"
module.added = "1.10.0"
module.options = {
{ key = "opacity", name = L.EDITMODEGLOW_OPACITY, description = L.EDITMODEGLOW_OPACITY_DESC,
min = 0, max = 100, step = 5, format = "%d%%" },
{ key = "panel", name = L.EDITMODEGLOW_PANEL, description = L.EDITMODEGLOW_PANEL_DESC },
}
function module:IsAvailable()
return EditModeManagerFrame ~= nil and type(EditModeManagerFrame.registeredSystemFrames) == "table"
end
local hidden = false
local panel
local function strength()
if not module.enabled then
return 1
end
if hidden then
return 0
end
return module.db.opacity / 100
end
local function dim(selection)
local alpha = strength()
ns.EditMode.DimBox(selection, alpha)
ns.EditMode.DimBox(selection.MouseOverHighlight, alpha)
end
local function apply()
for _, system in ipairs(EditModeManagerFrame.registeredSystemFrames) do
local selection = type(system) == "table" and system.Selection
if type(selection) == "table" then
module:HookScript(selection, "OnShow", dim)
dim(selection)
end
end
ns.EditMode.SetGlow(strength())
end
local function syncPanel()
if not panel then
return
end
panel.check:SetChecked(not hidden)
if panel.slider then
panel.refreshing = true
local formatter = CreateMinimalSliderFormatter and MinimalSliderWithSteppersMixin.Label
and CreateMinimalSliderFormatter(MinimalSliderWithSteppersMixin.Label.Right,
function(value) return format("%d%%", value) end)
panel.slider:Init(module.db.opacity, 0, 100, 20,
formatter and { [MinimalSliderWithSteppersMixin.Label.Right] = formatter } or nil)
panel.refreshing = false
end
end
local function newPanel()
local frame = ns.Frames.TemplateBox(UIParent, "DialogBorderTranslucentTemplate")
frame:SetFrameStrata("DIALOG")
frame:SetHeight(56)
frame:EnableMouse(true)
frame:SetPoint("TOPLEFT", EditModeManagerFrame, "BOTTOMLEFT", 0, 2)
frame:SetPoint("TOPRIGHT", EditModeManagerFrame, "BOTTOMRIGHT", 0, 2)
local check = CreateFrame("CheckButton", nil, frame)
check:SetSize(32, 32)
check:SetPoint("LEFT", 20, 0)
check:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
check:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
check:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
check:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
check:SetScript("OnClick", function(self)
hidden = not self:GetChecked()
apply()
end)
frame.check = check
local label = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
label:SetSize(96, 32)
label:SetJustifyH("LEFT")
label:SetWordWrap(false)
label:SetPoint("LEFT", check, "RIGHT", 5, 0)
label:SetText(L.EDITMODEGLOW_SHOW)
local ok, slider = pcall(CreateFrame, "Frame", nil, frame, "MinimalSliderWithSteppersTemplate")
if ok and slider and slider.Init and slider.RegisterCallback and MinimalSliderWithSteppersMixin then
slider:SetSize(300, 32)
slider:SetPoint("LEFT", label, "RIGHT", 2, 0)
slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
if not frame.refreshing and value ~= module.db.opacity then
frame.adjusting = true
ns.SetOption(module.name, "opacity", value)
frame.adjusting = false
end
end, frame)
frame.slider = slider
end
frame:Hide()
return frame
end
local function showPanel()
local want = module.enabled and module.db.panel and ns.EditMode.BlizzardActive()
if want then
panel = panel or newPanel()
syncPanel()
panel:Show()
elseif panel then
panel:Hide()
end
end
local function onEnter()
hidden = false
apply()
showPanel()
end
local function onExit()
hidden = false
showPanel()
end
function module:OnEnable()
self:Hook(EditModeManagerFrame, "EnterEditMode", onEnter)
self:Hook(EditModeManagerFrame, "ExitEditMode", onExit)
hidden = false
apply()
showPanel()
end
function module:OnDisable()
hidden = false
apply()
showPanel()
end
function module:OnOptionChanged(key)
if key == "opacity" then
hidden = false
apply()
if panel and not panel.adjusting then
syncPanel()
elseif panel then
panel.check:SetChecked(true)
end
else
showPanel()
end
end
