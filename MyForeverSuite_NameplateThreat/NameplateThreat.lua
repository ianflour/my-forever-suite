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
show = "always",
minimum = 0,
outline = true,
offsetX = 0,
offsetY = 0,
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
{ key = "offsetX", name = L.NAMEPLATETHREAT_OFFSET_X, description = L.NAMEPLATETHREAT_OFFSET_DESC,
min = -40, max = 40, step = 1 },
{ key = "offsetY", name = L.NAMEPLATETHREAT_OFFSET_Y, description = L.NAMEPLATETHREAT_OFFSET_DESC,
min = -40, max = 40, step = 1 },
{ key = "outline", name = L.NAMEPLATETHREAT_OUTLINE, description = L.NAMEPLATETHREAT_OUTLINE_DESC },
{ key = "show", name = L.NAMEPLATETHREAT_SHOW, description = L.NAMEPLATETHREAT_SHOW_DESC, choices = {
{ "always", L.NAMEPLATETHREAT_SHOW_ALWAYS }, { "group", L.NAMEPLATETHREAT_SHOW_GROUP },
{ "instance", L.NAMEPLATETHREAT_SHOW_INSTANCE },
} },
{ key = "minimum", name = L.NAMEPLATETHREAT_MINIMUM, description = L.NAMEPLATETHREAT_MINIMUM_DESC,
min = 0, max = 100, step = 5, format = "%d%%" },
}
module.internal = {}
local internal = module.internal

-- The game's threat states: 0 lower than the tank, 1 about to pull, 2 tanking but losing it, 3 tanking.
local COLORS = {
[0] = { 0.9, 0.9, 0.9 },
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
local db = module.db or {}
local show = db.show
if show == "group" and not ns.IsTrue(_G.IsInGroup()) then
return nil
elseif show == "instance" and not ns.IsTrue((_G.IsInInstance())) then
return nil
end
local ok, _, status, percent = pcall(detailed, "player", unit)
if not ok or not ns.IsTrueOrSecret(status) or percent == nil then
return nil
end
local color = ns.IsNumber(status) and COLORS[status] or COLORS[0]
if ns.IsNumber(percent) then
percent = percent + 0.5 - (percent + 0.5) % 1
-- The game's scaled percent tops out at 100 (you pull it); below the chosen minimum, nothing.
if percent > 100 then
percent = 100
end
if percent < (db.minimum or 0) then
return nil
end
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
local placedAt, placedLook = {}, {}
local baseFont = {}
local function place(label, frame)
local anchor = anchorOf(frame)
local db = module.db
local x, y = db.offsetX or 0, db.offsetY or 0
local look = format("%s:%d:%d:%d:%s", db.side, db.size, x, y, tostring(db.outline))
if placedAt[label] == anchor and placedLook[label] == look then
return
end
placedAt[label], placedLook[label] = anchor, look
label:ClearAllPoints()
if db.side == "left" then
label:SetPoint("RIGHT", anchor, "LEFT", -3 + x, y)
elseif db.side == "top" then
label:SetPoint("BOTTOM", anchor, "TOP", x, 12 + y)
else
label:SetPoint("LEFT", anchor, "RIGHT", 3 + x, y)
end
label:SetScale(db.size / 100)
-- An outline keeps the number readable over the world and other nameplate text.
local font = baseFont[label]
if font and font[1] then
label:SetFont(font[1], font[2], db.outline and "OUTLINE" or font[3] or "")
end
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
if label.GetFont then
baseFont[label] = { label:GetFont() }
end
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
self:On("GROUP_ROSTER_UPDATE", refreshAll)
self:On("PLAYER_ENTERING_WORLD", refreshAll)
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
