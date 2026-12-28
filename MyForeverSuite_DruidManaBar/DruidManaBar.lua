local _, ns = ...
local select, pcall = select, pcall
local CreateFrame, C_CVar = CreateFrame, C_CVar
local UnitClass, UnitPower, UnitPowerMax, UnitPowerType = UnitClass, UnitPower, UnitPowerMax, UnitPowerType
local UnitIsDeadOrGhost, UnitPowerPercent = UnitIsDeadOrGhost, UnitPowerPercent
local L = ns.L
local module = ns.NewModule("DruidManaBar", L.DRUIDMANABAR_DESC, {
enabled = false,
everyForm = false,
formColor = true,
text = true,
})
module.title = L.DRUIDMANABAR_TITLE
module.category = "units"
module.added = "1.0.2"
module.options = {
{ key = "everyForm", name = L.DRUIDMANABAR_EVERY_FORM, description = L.DRUIDMANABAR_EVERY_FORM_DESC },
{ key = "formColor", name = L.DRUIDMANABAR_FORM_COLOR, description = L.DRUIDMANABAR_FORM_COLOR_DESC },
{ key = "text", name = L.DRUIDMANABAR_TEXT, description = L.DRUIDMANABAR_TEXT_DESC },
}
local function mana()
return UnitPower("player", Enum.PowerType.Mana), UnitPowerMax("player", Enum.PowerType.Mana)
end
function module:IsAvailable()
return select(2, UnitClass("player")) == "DRUID" and Enum and Enum.PowerType
and Enum.PowerType.Mana ~= nil or false
end
local FRAME_ART = { "ui-hud-unitframe-player-portraiton-classresource-c60",
"UI-HUD-UnitFrame-Player-PortraitOn-ClassResource" }
local FILL = { "ui-hud-unitframe-player-portraiton-bar-mana-c60", "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana" }
local MASK = "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana-Mask"
local TINTED = { "ui-hud-unitframe-player-portraiton-bar-mana-status-c60",
"UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana-Status" }
local LIGHT_BLUE = { 0.3, 0.65, 1 }
local fillAtlas, tintedAtlas
local bar, art
local hovered = false
local function playerFrame()
local frame = PlayerFrame
local container = frame and frame.PlayerFrameContainer
local content = frame and frame.PlayerFrameContent
local main = content and content.PlayerFrameContentMain
if container and container.FrameTexture and main then
return frame, container, main
end
end
local function wanted()
local frame = playerFrame()
if not (module.enabled and frame) or UNIT_FRAME_SHOW_HEALTH_ONLY then
return false
end
if frame.activeAlternatePowerBar or (frame.state ~= nil and frame.state ~= "player") then
return false
end
local max = UnitPowerMax("player", Enum.PowerType.Mana)
if not (ns.IsNumber(max) and max > 0) then
return false
end
local power = UnitPowerType("player")
return module.db.everyForm or (ns.IsNumber(power) and power ~= Enum.PowerType.Mana)
end
-- Named, not a closure: this runs on every mana tick while the numbers are secret.
local function setShort(text, format, short, value, max)
if max then
text:SetFormattedText(format, short(value), short(max))
else
text:SetFormattedText(format, short(value))
end
end
local function setNumber(text, format, value, max)
local short = AbbreviateLargeNumbers
if not (short and pcall(setShort, text, format, short, value, max)) then
if max then
text:SetFormattedText(format, value, max)
else
text:SetFormattedText(format, value)
end
end
end
local function secretPercent()
local scale = CurveConstants and CurveConstants.ScaleTo100
if not (UnitPowerPercent and scale) then
return false
end
return pcall(UnitPowerPercent, "player", Enum.PowerType.Mana, false, scale)
end
local function secretText(value, max, mode)
local hasPercent, percent = false, nil
if mode == "BOTH" or mode == "PERCENT" then
hasPercent, percent = secretPercent()
end
if mode == "BOTH" then
if hasPercent then
bar.LeftText:SetFormattedText("%.0f%%", percent)
end
setNumber(bar.RightText, "%s", value)
elseif mode == "PERCENT" and hasPercent then
bar.Text:SetFormattedText("%.0f%%", percent)
else
setNumber(bar.Text, "%s / %s", value, max)
end
end
local function updateText()
if not (bar and bar:IsShown()) then
return
end
local value, max = mana()
bar.Text:SetText("")
bar.LeftText:SetText("")
bar.RightText:SetText("")
if not (module.db.text and (hovered or C_CVar.GetCVar("statusText") == "1") and ns.IsNumber(max)
and max > 0) then
return
end
local mode = C_CVar.GetCVar("statusTextDisplay")
if ns.IsNumber(value) then
local middle, left, right = ns.Text.StatusText(value, max, mode)
bar.Text:SetText(middle)
bar.LeftText:SetText(left)
bar.RightText:SetText(right)
else
secretText(value, max, mode)
end
end
local function updatePower()
if bar and bar:IsShown() then
local value, max = mana()
bar:SetMinMaxValues(0, max)
bar:SetValue(value)
updateText()
end
end
local function updateAlive()
local dead = UnitIsDeadOrGhost("player")
dead = ns.IsTrue(dead)
local fill = bar:GetStatusBarTexture()
fill:SetDesaturated(dead)
fill:SetAlpha(dead and 0.5 or 1)
end
local function updateFill()
local fill = bar:GetStatusBarTexture()
if module.db.formColor and tintedAtlas then
fill:SetAtlas(tintedAtlas)
bar:SetStatusBarColor(LIGHT_BLUE[1], LIGHT_BLUE[2], LIGHT_BLUE[3])
else
fill:SetAtlas(fillAtlas)
bar:SetStatusBarColor(1, 1, 1)
end
end
local function update()
local _, container = playerFrame()
if not bar then
return
end
local show = wanted()
bar:SetShown(show)
art:SetShown(show)
container.FrameTexture:SetAlpha(show and 0 or 1)
if show then
updateFill()
updateAlive()
updatePower()
end
end
local updateSoon, cancelUpdate = ns.Frames.Coalesce(update, nil, module)
local function onEnter()
hovered = true
updateText()
end
local function onLeave()
hovered = false
updateText()
end
local function newText(point, x)
local text = bar:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
text:SetDrawLayer("OVERLAY", 2)
text:SetPoint(point, bar, point, x, 0)
return text
end
local function build()
local _, container, main = playerFrame()
local frameArt, fillArt = ns.Frames.FirstAtlas(FRAME_ART[1], FRAME_ART[2]), ns.Frames.FirstAtlas(FILL[1], FILL[2])
if bar or not (main and frameArt and fillArt) then
return
end
art = container:CreateTexture(nil, "BACKGROUND", nil, 2)
art:SetAtlas(frameArt, true)
art:SetPoint("CENTER", container, "CENTER", 0, -1.5)
art:SetTexelSnappingBias(0)
art:SetSnapToPixelGrid(false)
art:Hide()
bar = CreateFrame("StatusBar", nil, main)
bar:SetSize(124, 9)
bar:SetPoint("TOPLEFT", main, "TOPLEFT", 87, -73)
fillAtlas, tintedAtlas = fillArt, ns.Frames.FirstAtlas(TINTED[1], TINTED[2])
bar:SetStatusBarTexture(fillArt)
local fill = bar:GetStatusBarTexture()
fill:SetTexelSnappingBias(0)
fill:SetSnapToPixelGrid(false)
if ns.Frames.HasAtlas(MASK) then
local mask = bar:CreateMaskTexture()
mask:SetAtlas(MASK, true)
mask:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 3)
fill:AddMaskTexture(mask)
end
bar.Text, bar.LeftText, bar.RightText = newText("CENTER", 0), newText("LEFT", 2), newText("RIGHT", -2)
bar:SetMouseMotionEnabled(true)
bar:SetMouseClickEnabled(false)
bar:SetScript("OnEnter", onEnter)
bar:SetScript("OnLeave", onLeave)
bar:Hide()
end
local function onCVar(_, name)
if name == "statusText" or name == "statusTextDisplay" then
updateText()
end
end
function module:OnEnable()
build()
self:OnUnit("UNIT_DISPLAYPOWER", { "player" }, updateSoon)
self:OnUnit("UNIT_MAXPOWER", { "player" }, updateSoon)
-- Every tick of regen (no polling the bar on each frame).
self:OnUnit("UNIT_POWER_FREQUENT", { "player" }, updatePower)
self:On("UPDATE_SHAPESHIFT_FORM", updateSoon)
self:On("PLAYER_ENTERING_WORLD", updateSoon)
self:On("PLAYER_DEAD", updateSoon)
self:On("PLAYER_ALIVE", updateSoon)
self:On("PLAYER_UNGHOST", updateSoon)
self:On("CVAR_UPDATE", onCVar)
self:Hook("PlayerFrame_UpdateArt", updateSoon)
self:HookScript(PlayerFrame, "OnEnter", onEnter)
self:HookScript(PlayerFrame, "OnLeave", onLeave)
update()
end
function module:OnOptionChanged()
update()
end
function module:OnDisable()
cancelUpdate()
hovered = false
update()
end
