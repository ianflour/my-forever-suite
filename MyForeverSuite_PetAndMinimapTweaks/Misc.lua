local _, ns = ... local ADDON = "MyForeverSuite"
local ESF = ns.ESF
local mod
local NUM_PET_SLOTS = NUM_PET_ACTION_SLOTS or 10
local SELECTED = "miscPetToggleAbilities"
local SEEN = "miscPetSeenAbilities"
local function CharList(key)
if not MyForeverSuiteESCharDB then return {} end
MyForeverSuiteESCharDB[key] = MyForeverSuiteESCharDB[key] or {}
return MyForeverSuiteESCharDB[key]
end
local function RecordPetAbilities()
if not MyForeverSuiteESCharDB then return end
local seen = CharList(SEEN)
for i = 1, NUM_PET_SLOTS do
local name, texture, isToken, _, autoCastAllowed = GetPetActionInfo(i)
if name and not isToken and autoCastAllowed then seen[name] = texture or true end
end
end
local petOwner = CreateFrame("Frame")
local petButtons = {}
local function PetButton(i)
local b = petButtons[i]
if not b then
b = CreateFrame("Button", "MyForeverSuite_ES_PetAutocastButton" .. i, UIParent, "SecureActionButtonTemplate")
b:RegisterForClicks("AnyUp", "AnyDown")
b:SetAttribute("type", "macro")
petButtons[i] = b
end
return b
end
local function SpellWithRank(name, spellID)
local rank = spellID and C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(spellID)
if rank and rank ~= "" then return name .. "(" .. rank .. ")" end
return name
end
local petApplied = ""
local petPending = false
local function UpdatePetBindings()
if InCombatLockdown() then
petPending = true
return
end
petPending = false
local wanted, parts = {}, {}
if MyForeverSuiteESDB and mod and mod:IsOn() then
local selected = CharList(SELECTED)
for i = 1, NUM_PET_SLOTS do
local name, _, isToken, _, autoCastAllowed, _, spellID = GetPetActionInfo(i)
if name and not isToken and autoCastAllowed and selected[name] then
local spell = SpellWithRank(name, spellID)
for _, key in ipairs({ GetBindingKey("BONUSACTIONBUTTON" .. i) }) do
table.insert(wanted, { slot = i, key = key, spell = spell })
table.insert(parts, key .. "=" .. spell)
end
end
end
end
local sig = table.concat(parts, ";")
if sig == petApplied then return end
petApplied = sig
ClearOverrideBindings(petOwner)
for _, w in ipairs(wanted) do
local b = PetButton(w.slot)
b:SetAttribute("macrotext", "/petautocasttoggle " .. w.spell)
SetOverrideBindingClick(petOwner, true, w.key, b:GetName())
end
end
local PET_EVENTS = { "PET_BAR_UPDATE", "UPDATE_BINDINGS", "PLAYER_REGEN_ENABLED" }
petOwner:SetScript("OnEvent", function(_, event)
if event == "PLAYER_REGEN_ENABLED" then
if petPending then UpdatePetBindings() end
return
end
if event == "PET_BAR_UPDATE" or event == "UNIT_PET" then RecordPetAbilities() end
UpdatePetBindings()
end)
local function ListenPet(on)
for _, e in ipairs(PET_EVENTS) do
if on then petOwner:RegisterEvent(e) else petOwner:UnregisterEvent(e) end
end
if on then
petOwner:RegisterUnitEvent("UNIT_PET", "player")
RecordPetAbilities()
else
petOwner:UnregisterEvent("UNIT_PET")
end
UpdatePetBindings()
end
local AREA_DEFAULT_ALPHA = 128
local AREA_HIDDEN_ALPHA = 1
local areasOff = false
local areasHidden = false
local function ApplyAreas()
if not (areasOff or areasHidden) then return end
local a = areasOff and AREA_HIDDEN_ALPHA or AREA_DEFAULT_ALPHA
Minimap:SetQuestBlobInsideAlpha(a)
Minimap:SetQuestBlobOutsideAlpha(a)
Minimap:SetQuestBlobRingAlpha(a)
areasHidden = areasOff
end
local areaWatch = CreateFrame("Frame")
areaWatch:SetScript("OnEvent", ApplyAreas)
-- The game puts the blob alpha back on a new zone and when another quest is selected: apply again then.
local AREA_EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "SUPER_TRACKING_CHANGED" }
mod = ESF:Module({
id = "PetAndMinimapTweaks", category = "interface", name = "Pet and Minimap Tweaks", key = "misc",
desc = "Pet keybinds that toggle autocast (/mfses petautocast picks the abilities), and hiding quest areas on the minimap.",
onChange = function(on) ListenPet(on) end,
})
local function KnownAbilities()
local seen, selected, names = CharList(SEEN), CharList(SELECTED), {}
for name in pairs(seen) do table.insert(names, name) end
for name in pairs(selected) do
if not seen[name] then table.insert(names, name) end
end
table.sort(names)
return names
end
ESF.commands.petautocast = function()
if not mod:IsOn() then
print("|cff33d0ffPet and Minimap Tweaks|r is off: turn it on in /mfs first.")
return
end
MenuUtil.CreateContextMenu(UIParent, function(_, root)
root:CreateTitle("Pet Keybinds Toggle Autocast")
local names = KnownAbilities()
if #names == 0 then
root:CreateTitle("Summon a pet to fill this list")
return
end
local seen = CharList(SEEN)
for _, name in ipairs(names) do
local icon = seen[name]
local text = type(icon) ~= "boolean" and icon and ("|T" .. icon .. ":16:16|t " .. name) or name
root:CreateCheckbox(text,
function() return CharList(SELECTED)[name] == true end,
function()
local selected = CharList(SELECTED)
selected[name] = not selected[name] or nil
UpdatePetBindings()
end)
end
end)
end
ESF:Checkbox({
key = "miscHideQuestAreas", label = "Hide Unselected Quest Areas", default = false,
tooltip = "Hides the blue quest areas on the minimap. The selected quest's area always stays visible.",
onChange = function(on)
areasOff = on and mod:IsOn() or false
for _, e in ipairs(AREA_EVENTS) do
if areasOff then areaWatch:RegisterEvent(e) else areaWatch:UnregisterEvent(e) end
end
ApplyAreas()
end,
})
