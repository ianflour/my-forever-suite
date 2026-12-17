local _, ns = ...
local CreateFrame, UIParent, InCombatLockdown, GameTooltip = CreateFrame, UIParent, InCombatLockdown, GameTooltip
local L = ns.L
local module = ns.NewModule("DisenchantButton", L.DISENCHANTBUTTON_DESC, {
enabled = false,
})
module.title = L.DISENCHANTBUTTON_TITLE
module.category = "items"
ns.Spellbook.RequireSpell(module, 13262, L.DISENCHANT_NEEDS_ENCHANTING)
local DISENCHANT = 13262
local SIZE = 26
local button
local function spellName()
local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(DISENCHANT)
or GetSpellInfo and GetSpellInfo(DISENCHANT)
return ns.IsText(name, true) and name or nil
end
local function known()
return IsPlayerSpell and IsPlayerSpell(DISENCHANT) or false
end
local function onEnter(self)
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
if GameTooltip.SetSpellByID then
GameTooltip:SetSpellByID(DISENCHANT)
else
GameTooltip:SetText(spellName() or "", 1, 1, 1)
end
GameTooltip:Show()
end
local function newButton()
local b = CreateFrame("Button", "MyForeverSuiteDisenchantButton", UIParent, "SecureActionButtonTemplate")
b:SetSize(SIZE, SIZE)
b:SetFrameStrata("HIGH")
b:RegisterForClicks("AnyUp", "AnyDown")
b:SetAttribute("type", "spell")
local icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(DISENCHANT) or 136244
b:SetNormalTexture(icon)
b:SetPushedTexture(icon)
b:GetPushedTexture():SetVertexColor(0.7, 0.7, 0.7)
b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
local border = b:CreateTexture(nil, "OVERLAY")
border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
border:SetPoint("TOPLEFT", -11, 11)
border:SetPoint("BOTTOMRIGHT", 11, -11)
b:SetScript("OnEnter", onEnter)
b:SetScript("OnLeave", GameTooltip_Hide)
b:Hide()
return b
end
local function spot()
local sort = _G.BagItemAutoSortButton
if sort and sort:IsVisible() then
return "RIGHT", sort, "LEFT", -4, 0
end
local found
ns.BagAddons.EachWindow(function(frame, bank)
if not found and not bank and type(frame) == "table" and frame.IsVisible and frame:IsVisible() then
found = frame
end
end)
if found then
-- Above the window, not inside it: every bag addon keeps its own buttons in its header.
return "BOTTOMRIGHT", found, "TOPRIGHT", 0, 4
end
end
local function park()
if button and not InCombatLockdown() then
button:Hide()
button:ClearAllPoints()
button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", -100, -100)
end
end
local function update()
if not button or InCombatLockdown() then
return
end
local name = module.enabled and known() and spellName()
local point, relative, relativePoint, x, y
if name then
point, relative, relativePoint, x, y = spot()
end
if not point then
park()
return
end
button:SetAttribute("spell", name)
button:ClearAllPoints()
button:SetPoint(point, relative, relativePoint, x, y)
button:Show()
end
local updateSoon = ns.Frames.Coalesce(update, nil, module)
local function onCombat()
park()
end
local hooked = {}
local function hookBags()
for _, frame in ipairs(ns.ItemButtons.Frames()) do
if not hooked[frame] then
hooked[frame] = true
frame:HookScript("OnShow", updateSoon)
frame:HookScript("OnHide", updateSoon)
end
end
end
function module:IsAvailable()
return C_Spell ~= nil or GetSpellInfo ~= nil
end
function module:OnEnable()
button = button or newButton()
hookBags()
self:On("PLAYER_REGEN_DISABLED", onCombat)
self:On("PLAYER_REGEN_ENABLED", updateSoon)
self:On("SPELLS_CHANGED", updateSoon)
self:On("BAG_UPDATE_DELAYED", updateSoon)
ns.ItemButtons.HookAddonBags(self, updateSoon)
updateSoon()
end
function module:OnDisable()
ns.AfterCombat(park)
end
