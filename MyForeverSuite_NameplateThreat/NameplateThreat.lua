local _, ns = ...
-- Nameplate Threat: your threat on each enemy, as a percent beside its nameplate (100% = you pull it
-- or hold it), colored by the game's threat state. Shown only while you're on its threat list.
local ipairs, pcall, format = ipairs, pcall, string.format
local CreateFrame, UnitCanAttack = CreateFrame, UnitCanAttack
local L = ns.L
local module = ns.NewModule("NameplateThreat", L.NAMEPLATETHREAT_DESC, {
enabled = false,
side = "right",
size = 100,
})
module.title = L.NAMEPLATETHREAT_TITLE
module.category = "units"
module.added = "1.43.0"
module.options = {
{ key = "side", name = L.NAMEPLATETHREAT_SIDE, description = L.NAMEPLATETHREAT_SIDE_DESC, choices = {
{ "right", L.NAMEPLATETHREAT_SIDE_RIGHT }, { "left", L.NAMEPLATETHREAT_SIDE_LEFT },
{ "top", L.NAMEPLATETHREAT_SIDE_TOP },
} },
{ key = "size", name = L.NAMEPLATETHREAT_SIZE, description = L.NAMEPLATETHREAT_SIZE_DESC,
min = 60, max = 200, step = 10, format = "%d%%" },
}
module.internal = {}
local internal = module.internal

-- The game's threat states: 0 lower than the tank, 1 about to pull, 2 tanking but losing it, 3 tanking.
local COLORS = {
[0] = { 0.8, 0.8, 0.8 },
[1] = { 1, 0.85, 0.1 },
[2] = { 1, 0.5, 0.1 },
[3] = { 1, 0.15, 0.15 },
}
-- What to show for a unit: percent (number or a secret one), color; nil when you aren't on its list.
function internal.Threat(unit)
local detailed = _G.UnitDetailedThreatSituation
if not detailed or not ns.IsTrue(UnitCanAttack("player", unit)) then
return nil
end
local ok, _, status, percent = pcall(detailed, "player", unit)
if not ok or not ns.IsTrueOrSecret(status) or percent == nil then
return nil
end
local color = ns.IsNumber(status) and COLORS[status] or COLORS[0]
if ns.IsNumber(percent) then
percent = percent + 0.5 - (percent + 0.5) % 1
end
return percent, color
end

local labels = {}
local function anchorOf(frame)
local parts = ns.Nameplates.Parts(frame)
local bar = parts.container
local shown = bar and bar.IsVisible and bar:IsVisible()
if ns.IsReadable(shown) and shown then
return bar
end
return parts.name or frame
end
-- Where each label was last put: threat updates come many times a second per enemy, and the label
-- is re-anchored only when its anchor, side or size changed.
local placedAt, placedSide, placedSize = {}, {}, {}
local function place(label, frame)
local anchor = anchorOf(frame)
local side, size = module.db.side, module.db.size
if placedAt[label] == anchor and placedSide[label] == side and placedSize[label] == size then
return
end
placedAt[label], placedSide[label], placedSize[label] = anchor, side, size
label:ClearAllPoints()
if side == "left" then
label:SetPoint("RIGHT", anchor, "LEFT", -3, 0)
elseif side == "top" then
label:SetPoint("BOTTOM", anchor, "TOP", 0, 12)
else
label:SetPoint("LEFT", anchor, "RIGHT", 3, 0)
end
label:SetScale(size / 100)
end
local function show(unit, frame)
local label = labels[frame]
local percent, color = internal.Threat(unit)
if percent == nil then
if label then
label:Hide()
end
return
end
if not label then
label = frame:CreateFontString(nil, "OVERLAY", "SystemFont_Shadow_Small")
labels[frame] = label
end
-- A secret percent can't be compared or joined to text, but SetFormattedText can still show it.
if not pcall(label.SetFormattedText, label, "%d%%", percent) then
label:Hide()
return
end
label:SetTextColor(color[1], color[2], color[3])
place(label, frame)
label:Show()
end
local function hide(_, frame)
local label = labels[frame]
if label then
label:Hide()
end
end
internal.Show = show
local function onThreat(_, unit)
local frame = unit and ns.Nameplates.FrameFor(unit)
if frame then
show(unit, frame)
end
end
local function refreshAll()
ns.Nameplates.ForEach(show)
end
function module:OnEnable()
ns.Nameplates.Register(module, { OnAdded = show, OnRemoved = hide })
self:On("UNIT_THREAT_LIST_UPDATE", onThreat)
self:On("UNIT_THREAT_SITUATION_UPDATE", onThreat)
self:On("PLAYER_REGEN_ENABLED", refreshAll)
self:On("PLAYER_REGEN_DISABLED", refreshAll)
end
function module:OnDisable()
ns.Nameplates.Unregister(module)
for _, label in pairs(labels) do
label:Hide()
end
end
function module:OnOptionChanged()
if self.enabled then
refreshAll()
end
end
