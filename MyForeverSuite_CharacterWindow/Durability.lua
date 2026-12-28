local _, ns = ...
local _G, pairs, CreateFrame = _G, pairs, CreateFrame
local pcall, GetInventorySlotInfo = pcall, GetInventorySlotInfo
local module = ns.modules.CharacterWindow
local internal = module.internal
local SHOW_BELOW = { always = 2, worn = 1, half = 0.5, quarter = 0.25 }
local THICKNESS = 3
local GAP = 2
local INSET = 2
local container
local bars = {}
local function makeBar(button, side)
local bar = CreateFrame("StatusBar", nil, container)
bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
bar:SetMinMaxValues(0, 1)
local bg = bar:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0, 0, 0, 0.6)
if side == "BOTTOM" then
bar:SetHeight(THICKNESS)
bar:SetPoint("TOPLEFT", button, "BOTTOMLEFT", INSET, -GAP)
bar:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", -INSET, -GAP)
else
bar:SetOrientation("VERTICAL")
bar:SetWidth(THICKNESS)
local point, other, x = "TOPLEFT", "TOPRIGHT", GAP
if side == "LEFT" then
point, other, x = "TOPRIGHT", "TOPLEFT", -GAP
end
bar:SetPoint(point, button, other, x, -INSET)
bar:SetPoint("BOTTOM", button, "BOTTOM", 0, INSET)
end
bar:Hide()
return bar
end
local function update()
if not (container and container:IsVisible()) then
return
end
local below = SHOW_BELOW[module.db.durability] or SHOW_BELOW.always
for slot, bar in pairs(bars) do
local fraction = ns.Durability.Fraction(slot)
if fraction and fraction < below then
bar:SetValue(fraction)
if fraction > 0.5 then
bar:SetStatusBarColor((1 - fraction) * 2, 1, 0)
else
bar:SetStatusBarColor(1, fraction * 2, 0)
end
bar:Show()
else
bar:Hide()
end
end
end
local function build()
container = CreateFrame("Frame", nil, _G.PaperDollItemsFrame)
container:SetAllPoints()
container:SetScript("OnShow", update)
for side, names in pairs(internal.SIDES) do
for i = 1, #names do
local name = names[i] .. "Slot"
local button = _G["Character" .. name]
local ok, slot = pcall(GetInventorySlotInfo, name)
if button and ok and slot then
bars[slot] = makeBar(button, side)
end
end
end
end
function internal.updateDurability()
local on = module.enabled and module.db.durability ~= "off"
if on and not container and _G.PaperDollItemsFrame and internal.Opened() then
build()
end
if container then
container:SetShown(on and true or false)
update()
end
end
function internal.enableDurability()
module:On("UPDATE_INVENTORY_DURABILITY", update)
module:On("PLAYER_EQUIPMENT_CHANGED", update)
end
