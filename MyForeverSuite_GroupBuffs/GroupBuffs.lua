local _, ns = ...
-- Group Buffs: for priests (and mages and druids), a small list of who in your party or raid is
-- missing one of your group buffs, or has it running out. Click a name to buff them; right-click
-- for the group version (Prayer of Fortitude and the like) where you know it. Out of combat:
-- the list doesn't change in combat, it only dims.
local CreateFrame, UIParent, GameTooltip, InCombatLockdown = CreateFrame, UIParent, GameTooltip, InCombatLockdown
local format, ipairs, min = string.format, ipairs, math.min
local L = ns.L
local module = ns.NewModule("GroupBuffs", L.GROUPBUFFS_DESC, {
enabled = false,
solo = false,
refresh = 2,
rows = 10,
scale = 100,
})
module.title = L.GROUPBUFFS_TITLE
module.category = "character"
module.added = "1.12.0"
module.options = {
{ key = "solo", name = L.GROUPBUFFS_SOLO, description = L.GROUPBUFFS_SOLO_DESC },
{ key = "refresh", name = L.GROUPBUFFS_REFRESH, description = L.GROUPBUFFS_REFRESH_DESC,
min = 0, max = 10, step = 1, format = "%d min" },
{ key = "rows", name = L.GROUPBUFFS_ROWS, description = L.GROUPBUFFS_ROWS_DESC, min = 3, max = 25, step = 1, format = "%d" },
}
module.internal = {}
local internal = module.internal
-- Each buff: the first rank of the single-target spell and the group spell.
internal.BUFFS = {
PRIEST = {
{ single = 1243, group = 21562 }, -- Power Word: Fortitude / Prayer of Fortitude
{ single = 14752, group = 27681 }, -- Divine Spirit / Prayer of Spirit
{ single = 976, group = 27683 }, -- Shadow Protection / Prayer of Shadow Protection
},
MAGE = { { single = 1459, group = 23028 } }, -- Arcane Intellect / Arcane Brilliance
DRUID = { { single = 1126, group = 21849 } }, -- Mark of the Wild / Gift of the Wild
}
local function spellName(id)
local name = _G.C_Spell and _G.C_Spell.GetSpellName and _G.C_Spell.GetSpellName(id)
or _G.GetSpellInfo and _G.GetSpellInfo(id)
return ns.IsText(name, true) and name or nil
end
local function knows(id)
return id and _G.IsPlayerSpell and ns.IsTrue(_G.IsPlayerSpell(id)) or false
end
-- The buffs this character can cast: { name, groupName (or nil) }.
function internal.Mine()
local _, class = _G.UnitClass("player")
local out = {}
for _, buff in ipairs(internal.BUFFS[class] or {}) do
local name = knows(buff.single) and spellName(buff.single)
if name then
out[#out + 1] = { name = name, group = knows(buff.group) and spellName(buff.group) or nil,
groupAura = spellName(buff.group) }
end
end
return out
end
-- Seconds left of a buff on a unit (either version), 0 for no end, or nil when it's missing.
function internal.Left(unit, buff, now)
for _, name in ipairs({ buff.name, buff.groupAura }) do
local get = _G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataBySpellName
local ok, aura = false, nil
if name and get then
ok, aura = pcall(get, unit, name, "HELPFUL")
aura = ok and ns.IsTable(aura) and aura or nil
end
if not aura and name and not (_G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataBySpellName)
and _G.AuraUtil and _G.AuraUtil.FindAuraByName then
local found, _, _, _, _, expires = _G.AuraUtil.FindAuraByName(name, unit, "HELPFUL")
aura = found and { expirationTime = expires } or nil
end
if aura then
local ends = aura.expirationTime
return ns.IsNumber(ends) and ends > 0 and (ends - now) or 0
end
end
return nil
end
function internal.Units()
local out = {}
if _G.IsInRaid() then
for i = 1, (_G.GetNumGroupMembers() or 0) do
out[#out + 1] = "raid" .. i
end
else
out[1] = "player"
for i = 1, (_G.GetNumSubgroupMembers() or 0) do
out[#out + 1] = "party" .. i
end
end
return out
end
-- What's wanted: { unit, buff, left } for each missing or running-out buff.
function internal.Wanted(now)
local mine = internal.Mine()
if #mine == 0 or (not module.db.solo and not _G.IsInGroup()) then
return {}
end
-- Auras the game keeps secret (instances, restrictions): nothing can be told, list nobody.
if not ns.AurasReadable() then
return {}
end
local out, soon = {}, (module.db.refresh or 0) * 60
for _, unit in ipairs(internal.Units()) do
if _G.UnitExists(unit) and ns.IsTrue(_G.UnitIsConnected(unit)) and not ns.IsTrue(_G.UnitIsDeadOrGhost(unit)) then
for _, buff in ipairs(mine) do
local left = internal.Left(unit, buff, now)
if left == nil or (left > 0 and left < soon) then
out[#out + 1] = { unit = unit, buff = buff, left = left }
end
end
end
end
return out
end

local frame, rows = nil, {}
local editing = false
local ROW = 18
local function row(i)
if rows[i] then
return rows[i]
end
local r = CreateFrame("Button", nil, frame, "SecureActionButtonTemplate")
r:SetHeight(ROW)
r:SetPoint("TOPLEFT", 6, -20 - (i - 1) * ROW)
r:SetPoint("TOPRIGHT", -6, -20 - (i - 1) * ROW)
r:RegisterForClicks("AnyUp", "AnyDown")
r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.text:SetPoint("LEFT", 2, 0)
r.text:SetPoint("RIGHT", -2, 0)
r.text:SetJustifyH("LEFT")
r.text:SetWordWrap(false)
local hover = r:CreateTexture(nil, "HIGHLIGHT")
hover:SetAllPoints()
hover:SetColorTexture(1, 1, 1, 0.1)
r:SetScript("OnEnter", function(self)
if not self.want then
return
end
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(_G.UnitName(self.want.unit) or self.want.unit)
GameTooltip:AddLine(format(L.GROUPBUFFS_CLICK, self.want.buff.name), 0.25, 1, 0.25)
if self.want.buff.group then
GameTooltip:AddLine(format(L.GROUPBUFFS_RIGHT_CLICK, self.want.buff.group), 0.25, 1, 0.25)
end
GameTooltip:Show()
end)
r:SetScript("OnLeave", function() GameTooltip:Hide() end)
rows[i] = r
return r
end
local function nameOf(unit)
local name = _G.UnitName(unit) or unit
local _, class = _G.UnitClass(unit)
local color = class and _G.C_ClassColor and _G.C_ClassColor.GetClassColor(class)
return color and color:WrapTextInColorCode(name) or name
end
local function draw()
if not frame then
return
end
if InCombatLockdown() then
frame:SetAlpha(0.4)
return
end
frame:SetAlpha(1)
local now = _G.GetTime()
local wanted = module.enabled and internal.Wanted(now) or {}
local limit = module.db.rows or 10
local shown = min(#wanted, limit)
for i = 1, shown do
local w = wanted[i]
local r = row(i)
r.want = w
r:SetAttribute("type1", "spell")
r:SetAttribute("spell1", w.buff.name)
r:SetAttribute("type2", w.buff.group and "spell" or nil)
r:SetAttribute("spell2", w.buff.group)
r:SetAttribute("unit", w.unit)
local inRange = _G.C_Spell and _G.C_Spell.IsSpellInRange and _G.C_Spell.IsSpellInRange(w.buff.name, w.unit)
local far = ns.IsReadable(inRange) and inRange == false
r.text:SetText(format("%s  |cff%s%s%s|r", nameOf(w.unit), far and "808080" or "ffd200", w.buff.name,
w.left and w.left > 0 and format(" (%d:%02d)", math.floor(w.left / 60), math.floor(w.left % 60)) or ""))
r:Show()
end
for i = shown + 1, #rows do
rows[i].want = nil
rows[i]:SetAttribute("type1", nil)
rows[i]:SetAttribute("type2", nil)
rows[i]:Hide()
end
local more = #wanted - shown
frame.more:SetText(more > 0 and format(L.GROUPBUFFS_MORE, more) or "")
local height = 24 + shown * ROW + (more > 0 and 14 or 0)
frame:SetHeight(height)
frame:SetShown(shown > 0 or editing)
end
internal.Draw = draw
local function place()
if not frame or InCombatLockdown() then
return
end
frame:SetScale(module.db.scale / 100)
if module.db.x and module.db.y then
ns.EditMode.Place(frame, module.db.x, module.db.y)
else
frame:ClearAllPoints()
frame:SetPoint("LEFT", UIParent, "LEFT", 260, 120)
end
end
local function build()
frame = CreateFrame("Frame", "MyForeverSuiteGroupBuffs", UIParent)
frame:SetSize(210, 40)
frame:SetFrameStrata("MEDIUM")
local box = ns.Frames.TooltipBox(frame)
box:SetAllPoints()
box:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
frame.title:SetPoint("TOPLEFT", 8, -6)
frame.title:SetText(L.GROUPBUFFS_TITLE)
frame.more = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
frame.more:SetPoint("BOTTOMLEFT", 8, 5)
frame:Hide()
end
local queue = ns.Frames.Coalesce(draw, 0.5, module)
-- Only you, your party and your raid: not every nameplate and target around.
-- A lookup instead of two pattern matches: UNIT_AURA comes for every nameplate too, many times a second.
local GROUP_UNITS = { player = true }
for i = 1, 4 do
GROUP_UNITS["party" .. i] = true
end
for i = 1, 40 do
GROUP_UNITS["raid" .. i] = true
end
local function onAura(_, unit)
if ns.IsText(unit) and GROUP_UNITS[unit] then
queue()
end
end
internal.onAura = onAura
local ticker
function module:IsAvailable()
local _, class = _G.UnitClass("player")
return internal.BUFFS[class] ~= nil
end
function module:OnEnable()
self:On("GROUP_ROSTER_UPDATE", queue)
self:On("UNIT_AURA", onAura)
self:On("PLAYER_REGEN_ENABLED", draw)
self:On("PLAYER_REGEN_DISABLED", draw)
self:On("SPELLS_CHANGED", queue)
self:On("PLAYER_ENTERING_WORLD", queue)
ticker = ticker or _G.C_Timer.NewTicker(5, function()
if module.enabled then
queue()
end
end)
ns.AfterCombat(function()
if not module.enabled then
return
end
if not frame then
build()
end
place()
ns.EditMode.RegisterModule(module, frame, L.GROUPBUFFS_TITLE, place, function(active)
editing = active and true or false
draw()
end)
draw()
end)
end
function module:OnDisable()
if ticker then
ticker:Cancel()
ticker = nil
end
ns.AfterCombat(function()
if frame and not module.enabled then
ns.EditMode.Unregister(frame)
draw()
frame:Hide()
end
end)
end
function module:OnOptionChanged()
queue()
end
