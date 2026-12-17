local _, ns = ...
local _G, type = _G, type
local GetInventoryItemID, GetInventorySlotInfo, pcall = GetInventoryItemID, GetInventorySlotInfo, pcall
local module = ns.modules.CharacterWindow
local internal = module.internal
local WEAPON = 2
local SKILL_LINES = {
[0] = 44,
[1] = 172,
[2] = 45,
[3] = 46,
[4] = 54,
[5] = 160,
[6] = 229,
[7] = 43,
[8] = 55,
[10] = 136,
[13] = 162,
[15] = 173,
[16] = 176,
[18] = 226,
[19] = 228,
}
local SLOTS = { "MainHandSlot", "SecondaryHandSlot", "RangedSlot" }
local started
local slots
local equipped = {}
local function on()
return module.enabled and module.db.weaponSkills
end
local function readEquipped()
equipped = {}
for i = 1, #slots do
local item = GetInventoryItemID("player", slots[i])
if item then
local _, _, _, _, _, class, subclass = _G.C_Item.GetItemInfoInstant(item)
local line = class == WEAPON and SKILL_LINES[subclass]
if line then
equipped[line] = true
end
end
end
end
local function paintBar(bar, info)
if not (bar and bar.SetFillTextureByColorType and info and info.skillID) then
return
end
local rank, maximum = info.rank, info.maxRank
if type(rank) ~= "number" or type(maximum) ~= "number" then
return
end
local types = _G.ColoredProgressBarMixin.ColorType
bar:SetFillTextureByColorType(on() and equipped[info.skillID] and types.Green or types.Blue)
bar:UpdateBarValues(0, maximum, rank)
end
local function paintEntry(_, entry, info)
if module.enabled and info and not info.isHeader and entry.Content then
paintBar(entry.Content.SkillsBar, info)
end
end
local function paintDetail(detail, info)
paintBar(detail.RankBar, info)
end
local function repaint()
if not (started and _G.SkillsFrame:IsShown()) then
return
end
local frame = _G.SkillsFrame
frame.ScrollBox:ForEachFrame(function(entry, info)
if info and not info.isHeader and entry.Content then
paintBar(entry.Content.SkillsBar, info)
end
end)
local detail = frame.SkillDetailFrame
if detail and detail.GetSelectedSkillInfo then
local info = detail:GetSelectedSkillInfo()
if info then
paintDetail(detail, info)
end
end
end
local function start()
local frame = _G.SkillsFrame
if started or not (frame and frame.ScrollBox and _G.ScrollBoxListMixin
and _G.ColoredProgressBarMixin and _G.C_Item and _G.C_Item.GetItemInfoInstant) then
return
end
started = true
slots = {}
for i = 1, #SLOTS do
local ok, slot = pcall(GetInventorySlotInfo, SLOTS[i])
if ok and slot then
slots[#slots + 1] = slot
end
end
frame.ScrollBox:RegisterCallback(_G.ScrollBoxListMixin.Event.OnInitializedFrame, paintEntry, module)
module:Hook(frame.SkillDetailFrame, "RefreshRankBar", paintDetail)
module:HookScript(frame, "OnShow", function()
if on() then
readEquipped()
repaint()
end
end)
end
local function onEquipment()
if started then
readEquipped()
repaint()
end
end
function internal.updateWeaponSkills()
if on() then
start()
end
if started then
readEquipped()
repaint()
end
end
function internal.enableWeaponSkills()
module:On("PLAYER_EQUIPMENT_CHANGED", onEquipment)
end
