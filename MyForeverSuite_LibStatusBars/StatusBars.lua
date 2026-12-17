local _, ns = ...
local ipairs, pairs, setmetatable, hooksecurefunc = ipairs, pairs, setmetatable, hooksecurefunc
local CreateFrame = CreateFrame
local L = ns.L
local StatusBars = {}
ns.StatusBars = StatusBars
local wanted = {}
local hiders = {}
local hooked = setmetatable({}, { __mode = "k" })
local hiddenBy = setmetatable({}, { __mode = "k" })
local over = setmetatable({}, { __mode = "k" })
local function shownBar(container)
local kinds = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
if not (kinds and container.bars) then
return nil
end
for kind, index in pairs(kinds) do
local bar = container.bars[index]
if bar and bar:IsShown() then
return kind, bar
end
end
end
local function wantHidden(container)
local kind = shownBar(container)
local module = kind and hiders[kind]
local mode = module and module.enabled and module.db.hide
if not mode or mode == "off" then
return false
end
if ns.EditMode and ns.EditMode.BlizzardActive and ns.EditMode.BlizzardActive() then
return false
end
return not (mode == "mouseover" and over[container])
end
local function setContainerAlpha(container, alpha)
for _, child in ipairs({ container:GetChildren() }) do
if child ~= container.Selection then
child:SetAlpha(alpha)
end
end
for _, region in ipairs({ container:GetRegions() }) do
region:SetAlpha(alpha)
end
end
local function applyHidden(container)
local hide = wantHidden(container)
if hide then
setContainerAlpha(container, 0)
hiddenBy[container] = true
elseif hiddenBy[container] then
setContainerAlpha(container, 1)
hiddenBy[container] = nil
end
end
local function solid(container)
local kinds = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
if not (kinds and container.bars) then
return false
end
for kind, module in pairs(wanted) do
local bar = kinds[kind] and container.bars[kinds[kind]]
if bar and bar:IsShown() and module.enabled and module.db.solid then
return true
end
end
return false
end
local apply
local nextFrame = ns.Frames.Coalesce(function() apply() end)
local settled = ns.Frames.Coalesce(function() apply() end, 1)
local function onChange()
apply()
nextFrame()
settled()
end
local listening
local function setOver(container, value)
over[container] = value
applyHidden(container)
end
function apply()
local manager = StatusTrackingBarManager
if not (manager and manager.barContainers) then
return
end
if not listening then
listening = true
ns.On("PLAYER_ENTERING_WORLD", onChange)
if EditModeManagerFrame then
EditModeManagerFrame:HookScript("OnShow", onChange)
EditModeManagerFrame:HookScript("OnHide", onChange)
end
end
for _, container in ipairs(manager.barContainers) do
if not hooked[container] then
hooked[container] = true
hooksecurefunc(container, "UpdateDividers", onChange)
for _, bar in pairs(container.bars or {}) do
bar:HookScript("OnShow", onChange)
bar:HookScript("OnHide", onChange)
bar:HookScript("OnEnter", function() setOver(container, true) end)
bar:HookScript("OnLeave", function() setOver(container, false) end)
end
end
applyHidden(container)
local pool = container["HorizontalDividersPool"]
if pool then
local alpha = solid(container) and 0 or 1
for divider in pool:EnumerateActive() do
divider:SetAlpha(alpha)
end
end
end
end
function StatusBars.Refresh()
onChange()
end
function StatusBars.Solid(module, kind)
wanted[kind] = module
end
local textsOf = {}
function StatusBars.Texts(kind, needs, made)
local manager = StatusTrackingBarManager
local index = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
and StatusTrackingBarInfo.BarsEnum[kind]
if not (manager and manager.barContainers and index) then
return nil, nil
end
local own = textsOf[kind]
if not own then
own = { bars = {}, texts = setmetatable({}, { __mode = "k" }) }
textsOf[kind] = own
end
local bars, texts = own.bars, own.texts
for _, container in ipairs(manager.barContainers) do
local bar = container.bars and container.bars[index]
if bar and bar.OverlayFrame and bar.OverlayFrame.Text and not texts[bar]
and (not needs or needs(bar)) then
local holder = CreateFrame("Frame", nil, bar)
holder:SetFrameStrata("MEDIUM")
holder:SetAllPoints(bar.OverlayFrame)
holder:SetFrameLevel(bar.OverlayFrame:GetFrameLevel() + 1)
local ours = holder:CreateFontString(nil, "ARTWORK", "TextStatusBarText")
ours:SetDrawLayer("ARTWORK", 5)
ours:SetPoint("CENTER", holder, "CENTER", 0, 0)
ours:Hide()
texts[bar] = ours
if made then
made(bar)
end
bars[#bars + 1] = bar
end
end
return bars, texts
end
-- Hide the bar of this kind (module.db.hide: "off", "hide" or "mouseover").
function StatusBars.Hider(module, kind)
hiders[kind] = module
end
local function withFields(option, fields)
for key, value in pairs(fields or {}) do
option[key] = value
end
return option
end
function StatusBars.HideOption(fields)
return withFields({
key = "hide", name = L.STATUSBARS_HIDE, description = L.STATUSBARS_HIDE_DESC,
choices = {
{ "off", L.STATUSBARS_HIDE_OFF },
{ "hide", L.STATUSBARS_HIDE_ALWAYS },
{ "mouseover", L.STATUSBARS_HIDE_MOUSEOVER },
},
}, fields)
end
function StatusBars.SizeOption(fields)
return withFields({
key = "textSize", name = L.STATUSBARS_TEXT_SIZE, description = L.STATUSBARS_TEXT_SIZE_DESC,
min = 70, max = 150, step = 10, format = "%d%%",
}, fields)
end
function StatusBars.ShortOption(fields)
return withFields({ key = "short", name = L.STATUSBARS_SHORT, description = L.STATUSBARS_SHORT_DESC }, fields)
end
-- A number for bar text: shortened (12.3K) when the module's "short" option is on.
function StatusBars.Number(db, n)
if db.short and _G.AbbreviateLargeNumbers then
return _G.AbbreviateLargeNumbers(n)
end
return ns.Text.Number(n)
end
local baseFonts = setmetatable({}, { __mode = "k" })
function StatusBars.Style(text, db)
local base = baseFonts[text]
if not base then
local font, size, flags = text:GetFont()
if not font then
return
end
base = { font, size, flags }
baseFonts[text] = base
end
local scale = (db.textSize or 100) / 100
if base.scale ~= scale then
base.scale = scale
text:SetFont(base[1], base[2] * scale, base[3])
end
end
function StatusBars.SolidOption(fields)
local option = { key = "solid", name = L.STATUSBARS_SOLID, description = L.STATUSBARS_SOLID_DESC }
for key, value in pairs(fields or {}) do
option[key] = value
end
return option
end
