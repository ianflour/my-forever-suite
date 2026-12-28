local _, ns = ...
local pairs, ipairs, setmetatable, hooksecurefunc, type = pairs, ipairs, setmetatable, hooksecurefunc, type
local getmetatable, next, wipe = getmetatable, next, wipe
local CreateFrame, C_Timer = CreateFrame, C_Timer
local UnitIsPlayer, UnitIsFriend, UnitIsUnit = UnitIsPlayer, UnitIsFriend, UnitIsUnit
local UnitAffectingCombat, UnitHealthPercent = UnitAffectingCombat, UnitHealthPercent
local UnitHealth, UnitHealthMax, pcall, max, floor = UnitHealth, UnitHealthMax, pcall, math.max, math.floor
local readable = ns.IsReadable
local Nameplates, PlateLabel = ns.Nameplates, ns.PlateLabel
local FriendlyPlates = {}
ns.FriendlyPlates = FriendlyPlates
local Plates = {}
local active = {}
Plates.__index = Plates
local weak = { __mode = "k" }
local mirrored = setmetatable({}, weak)
local hookedNames = setmetatable({}, weak)
local curve
local inverse
local EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_FLAGS", "UNIT_NAME_UPDATE", "UNIT_LEVEL" }
local SOCIAL_EVENTS = { "GROUP_ROSTER_UPDATE", "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED",
"BN_FRIEND_LIST_SIZE_CHANGED", "PLAYER_GUILD_UPDATE" }
local hasEvent = ns.HasEvent
local function onNameSet(fontString)
local entry = mirrored[fontString]
if entry then
entry[1]:Layout(entry[2])
end
end
local function onNameColored(fontString)
if mirrored[fontString] then
fontString:SetAlpha(0)
end
end
local sharedHooked
local function hookShared(name)
if sharedHooked or not _G.TRP3_BlizzardNamePlates then
return
end
local meta = getmetatable(name)
local methods = meta and meta.__index
if type(methods) == "table" and methods.SetVertexColor and methods.SetText then
sharedHooked = true
hooksecurefunc(methods, "SetVertexColor", onNameColored)
hooksecurefunc(methods, "SetText", onNameSet)
end
end
local roleplay = {}
local roleplayUsers = {}
local listening = false
local listener = {}
local function roleplayCore()
local core = _G.TRP3_NamePlates
return type(core) == "table" and core.RegisterCallback and core.UnregisterCallback and core or nil
end
function listener:OnNamePlateDataUpdated(_, _, unit, info)
if type(unit) ~= "string" then
return
end
roleplay[unit] = type(info) == "table" and info or nil
for plates in pairs(active) do
if plates.records[unit] then
plates:Layout(unit)
end
end
end
local function syncRoleplay()
local want = next(roleplayUsers) ~= nil
local core = roleplayCore()
if want == listening or not core then
return
end
if pcall(want and core.RegisterCallback or core.UnregisterCallback, listener, "OnNamePlateDataUpdated") then
listening = want
end
if not listening then
wipe(roleplay)
for plates in pairs(active) do
plates:Refresh()
end
end
end
local function useRoleplay(plates, on)
roleplayUsers[plates] = on and true or nil
C_Timer.After(0, syncRoleplay)
end
function FriendlyPlates.HasRoleplay()
return roleplayCore() ~= nil
end
function FriendlyPlates.RoleplayName(unit)
local info = roleplay[unit]
local name = info and info.name
if not ns.IsText(name, true) then
return nil
end
local util = _G.TRP3_NamePlatesUtil
if info.roleplayStatus and type(util) == "table" and util.PrependRoleplayStatusToText then
local ok, marked = pcall(util.PrependRoleplayStatusToText, name, info.roleplayStatus)
if ok and ns.IsText(marked, true) then
name = marked
end
end
return name
end
function FriendlyPlates.RoleplayColor(unit)
local info = roleplay[unit]
local color = info and info.shouldColorName and info.color
if type(color) == "table" and color.GetRGB then
return color:GetRGB()
end
end
function FriendlyPlates.RoleplayIcon(unit, texture)
local info = roleplay[unit]
local icon = info and info.icon
local util = _G.TRP3_IconUtil
if not (icon and type(util) == "table" and util.SetTextureToIcon) then
return false
end
return pcall(util.SetTextureToIcon, texture, icon) and true or false
end
local function fadeRoleplayIcon(record, alpha)
local theirs = record.frame and record.frame.TRP3_Icon
if type(theirs) == "table" and theirs.SetAlpha then
theirs:SetAlpha(alpha)
end
end
local function hookName(name)
if not hookedNames[name] then
hookedNames[name] = true
hooksecurefunc(name, "SetText", onNameSet)
end
hookShared(name)
end
local anchoredFrames = setmetatable({}, weak)
local hookedFrames = setmetatable({}, weak)
local function onAnchors(frame)
local entry = anchoredFrames[frame]
local record = entry and entry[1].records[entry[2]]
if not record then
return
end
record.raidWhere, record.buffsWhere = nil, "stale"
entry[1]:PlaceBuffs(entry[2], record.buffsInCombat)
end
local function hookAnchors(frame)
if not hookedFrames[frame] and frame.UpdateAnchors then
hookedFrames[frame] = true
hooksecurefunc(frame, "UpdateAnchors", onAnchors)
end
end
local function fadeLevel(record, alpha)
if record.levelFrame then
record.levelFrame:SetAlpha(alpha)
end
if record.levelDiffFrame then
record.levelDiffFrame:SetAlpha(alpha)
end
end
local BUFF_ABOVE_GAP = 6
local BUFF_SIDE_GAP = 4
local BUFF_BAR_GAP = 8
local aboveCurves = {}
local function nameRise(label)
local ok, rowHeight = pcall(label.row.GetHeight, label.row)
if not ok then
return 0
end
local barHeight, nameHeight = label.barName:GetStringHeight(), label.name:GetStringHeight()
if not (readable(rowHeight) and readable(barHeight) and readable(nameHeight)) then
return 0
end
local barTop = rowHeight / 2 + 2 + barHeight
local nameTop = label.subtitle:IsShown() and 1 + nameHeight or nameHeight / 2
return max(barTop - nameTop, 0)
end
local function setBuffAnchor(record, label, where, x, y, secretY)
local buffs = record.buffs
buffs:ClearAllPoints()
if where == "above" then
local target = label.barName
if not (secretY and pcall(buffs.SetPoint, buffs, "BOTTOM", target, "TOP", x, y)) then
buffs:SetPoint("BOTTOM", target, "TOP", x, secretY and BUFF_ABOVE_GAP or y)
end
elseif where == "before" then
buffs:SetPoint("RIGHT", label.name, "LEFT", x, 0)
elseif where == "after" then
buffs:SetPoint("LEFT", label.name, "RIGHT", x, 0)
elseif where == "bar" then
buffs:SetPoint("RIGHT", record.container, "LEFT", -BUFF_BAR_GAP, 0)
else
buffs:SetPoint("RIGHT", record.classification, "LEFT", -5, 0)
end
end
local function anchorBuffs(record, where, unit, state)
local buffs, label = record.buffs, record.label
if not (buffs and record.classification and label) then
return
end
local x, y
local shift = label.nameShift or 0
if where == "above" then
x = -(label.barNameShift or 0)
local rise = label.rise or nameRise(label)
if state == "bar" then
y = BUFF_ABOVE_GAP
elseif state == "unsure" and unit and curve then
local above = aboveCurves[rise]
if not above then
above = ns.HealthStepCurve(BUFF_ABOVE_GAP, BUFF_ABOVE_GAP - rise)
aboveCurves[rise] = above
end
y = UnitHealthPercent(unit, true, above)
else
y = BUFF_ABOVE_GAP - rise
end
elseif where == "before" or where == "after" then
local before = where == "before"
local reach = (before and label.leftWidth or label.rightWidth) or 0
if label.subtitle:IsShown() then
local nameWidth, subWidth = label.name:GetStringWidth(), label.subtitle:GetStringWidth()
if readable(nameWidth) and readable(subWidth) then
local overhang = (subWidth - nameWidth) / 2 + (before and shift or -shift)
reach = max(reach, overhang)
end
end
x = (before and -1 or 1) * (reach + BUFF_SIDE_GAP)
end
local secretY = not readable(y)
if not secretY and (record.buffsWhere or "blizzard") == where and record.buffsX == x
and record.buffsY == y then
return
end
record.buffsWhere, record.buffsX, record.buffsY = where, x, (not secretY) and y or nil
pcall(setBuffAnchor, record, label, where, x, y, secretY)
end
local function raidReach(label)
return (label.leftWidth or 0) + (label.gap or 3) * 2 + 2
end
local function setRaidAnchor(record, where, y)
local icon, label = record.raidTarget, record.label
icon:ClearAllPoints()
if where == "name" then
icon:SetPoint("RIGHT", label.name, "LEFT", -raidReach(label), 0)
elseif where == "unsure" then
local spot = label.raidSpot
if not spot then
spot = CreateFrame("Frame", nil, label)
spot:SetSize(1, 1)
label.raidSpot = spot
end
spot:ClearAllPoints()
spot:SetPoint("RIGHT", label.name, "LEFT", -raidReach(label), 0)
icon:SetPoint("RIGHT", spot, "RIGHT", 0, y)
else
icon:SetPoint("RIGHT", record.container, "LEFT", 0, 0)
end
end
local raidCurves = {}
local ROW_HEIGHT = 12
local function raidRise(label)
local ok, rowHeight = pcall(label.row.GetHeight, label.row)
if not (ok and readable(rowHeight) and rowHeight) then
rowHeight = ROW_HEIGHT
end
local size = label.nameSize or 12
local barHeight, nameHeight = label.barName:GetStringHeight(), label.name:GetStringHeight()
if not readable(barHeight) then
barHeight = size
end
if not readable(nameHeight) then
nameHeight = size
end
local barMiddle = rowHeight / 2 + 2 + barHeight / 2
local nameMiddle = label.subtitle:IsShown() and 1 + nameHeight / 2 or 0
return max(barMiddle - nameMiddle, 0)
end
local function anchorRaidTarget(record, where, unit)
if not (record.raidTarget and record.label) then
return
end
if where == "unsure" then
local rise = floor(raidRise(record.label) + 0.5)
if unit and curve and rise > 0 then
local stepped = raidCurves[rise]
if not stepped then
stepped = ns.HealthStepCurve(rise, 0)
raidCurves[rise] = stepped
end
record.raidWhere, record.raidX = "unsure", nil
if stepped and pcall(setRaidAnchor, record, "unsure", UnitHealthPercent(unit, true, stepped)) then
return
end
end
where = "blizzard"
end
local x = where == "name" and record.label.leftWidth or nil
if record.raidWhere == where and record.raidX == x then
return
end
record.raidWhere, record.raidX = where, x
pcall(setRaidAnchor, record, where)
end
function FriendlyPlates.New(module, spec)
local self = setmetatable({ module = module, spec = spec, style = spec.style, records = {} }, Plates)
ns.CVars.Track(module)
self.onAdded = function(unit, frame) self:Add(unit, frame) end
self.onRemoved = function(unit) self:Remove(unit) end
self.onUnitEvent = function(event, unit)
if event == "UNIT_FLAGS" and spec.Skip then
self.onFaction(event, unit)
end
if self.records[unit] then
-- Health matters only when the bar shows while hurt: in the other modes a health tick
-- (constant in groups and cities) changes nothing.
if (event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH") and module.db.healthBar ~= "hurt" then
return
end
if event == "UNIT_NAME_UPDATE" or event == "UNIT_LEVEL" then
self:Layout(unit)
end
self:Fade(unit)
end
end
self.onPlayerCombat = function()
for unit in pairs(self.records) do
self:Fade(unit)
end
end
self.onFaction = function(event, unit)
local frame = Nameplates.FrameFor(unit)
local ours = frame and self:IsOurs(unit)
if ours == nil then
return
end
if ours and not self.records[unit] then
self:Add(unit, frame)
elseif not ours and self.records[unit] then
self:Remove(unit)
elseif ours and event == "UNIT_FACTION" then
self:Layout(unit)
end
end
self.onSocialChange = function()
for unit in pairs(self.records) do
self:Layout(unit)
end
end
function module.OnEnable(mod)
self:Enable()
if spec.OnEnable then
spec.OnEnable(mod)
end
end
module.OnDisable = module.OnDisable or function(mod)
self:Disable()
if spec.OnDisable then
spec.OnDisable(mod)
end
end
module.OnOptionChanged = module.OnOptionChanged or function(mod, key)
if mod.enabled then
self:SyncRoleplay()
self:ApplyCVars(true)
self:Recheck()
self:Refresh()
if spec.OnOptionChanged then
spec.OnOptionChanged(mod, key)
end
end
end
return self
end
function FriendlyPlates.Defaults(extra)
extra.enabled = true
extra.healthBar = "hurt"
extra.nameSize = 80
extra.level = "before"
extra.levelFrame = "none"
extra.levelSize = 100
extra.buffs = "above"
extra.centerLine = false
extra.saved = {}
return extra
end
function FriendlyPlates.MigrateHealthBar(saved)
if saved and saved.barWhenHurt ~= nil and saved.healthBar == nil then
saved.healthBar = saved.barWhenHurt and "hurt" or "combat"
end
end
function FriendlyPlates.HasNameView(db)
return db.healthBar ~= "always"
end
function FriendlyPlates.Options(barDescription, options)
local L = ns.L
table.insert(options, 1, {
key = "healthBar", name = L.PLATES_HEALTH_BAR, description = barDescription,
choices = {
{ "always", L.PLATES_HEALTH_BAR_ALWAYS },
{ "hurt", L.PLATES_HEALTH_BAR_HURT },
{ "combat", L.PLATES_HEALTH_BAR_COMBAT },
{ "never", L.PLATES_HEALTH_BAR_NEVER },
},
section = L.PLATES_SECTION_GENERAL, changed = "1.6.0",
})
table.insert(options, 2, {
key = "level", name = L.PLATES_LEVEL, description = L.PLATES_LEVEL_DESC,
choices = PlateLabel.LEVEL_CHOICES, section = L.PLATES_SECTION_GENERAL,
shown = FriendlyPlates.HasNameView,
})
table.insert(options, 3, {
key = "levelFrame", name = L.PLATES_LEVEL_FRAME, description = L.PLATES_LEVEL_FRAME_DESC,
choices = PlateLabel.LEVEL_FRAME_CHOICES, requires = "level", section = L.PLATES_SECTION_GENERAL,
added = "1.1.0", shown = FriendlyPlates.HasNameView,
})
table.insert(options, 4, {
key = "levelSize", name = L.PLATES_LEVEL_SIZE, description = L.PLATES_LEVEL_SIZE_DESC,
min = 50, max = 200, step = 10, format = "%d%%", requires = "level",
section = L.PLATES_SECTION_GENERAL, added = "1.1.0", shown = FriendlyPlates.HasNameView,
})
table.insert(options, 5, {
key = "buffs", name = L.PLATES_BUFFS, description = L.PLATES_BUFFS_DESC,
choices = PlateLabel.BUFF_CHOICES, section = L.PLATES_SECTION_GENERAL,
})
return options
end
FriendlyPlates.SUBTITLE_COLORS = {
gray = ns.Colors.GRAY,
green = ns.Colors.GUILD_GREEN,
}
function Plates:IsOurs(unit)
local isPlayer, isFriend, isSelf = UnitIsPlayer(unit), UnitIsFriend("player", unit),
UnitIsUnit(unit, "player")
if not (readable(isPlayer) and readable(isFriend) and readable(isSelf)) then
return nil
end
if not (isFriend and not isSelf and (isPlayer and true or false) == self.spec.players) then
return false
end
return not (self.spec.Skip and self.spec.Skip(unit))
end
function Plates:Recheck()
if self.spec.Skip then
Nameplates.ForEach(function(unit) self.onFaction(nil, unit) end)
end
end
function Plates:Layout(unit)
local record = self.records[unit]
if record and record.label then
local style = self.style
fadeRoleplayIcon(record, style.OwnsRoleplayIcon and style.OwnsRoleplayIcon() and 0 or 1)
PlateLabel.Layout(record.label, record, unit, style)
record.label.rise = nameRise(record.label)
if record.raidWhere == "name" or record.raidWhere == "unsure" then
anchorRaidTarget(record, record.raidWhere, unit)
end
if record.buffsWhere and record.buffsWhere ~= "blizzard" then
self:PlaceBuffs(unit, record.buffsInCombat)
end
end
end
function Plates:Fade(unit)
local record = self.records[unit]
if not record then
return
end
local inCombat = UnitAffectingCombat(unit)
if not readable(inCombat) then
inCombat = UnitAffectingCombat("player")
end
local mode = self.module.db.healthBar
local shown, hidden
if mode == "never" then
shown, hidden = 0, 1
elseif inCombat or mode == "always" then
shown, hidden = 1, 0
elseif mode ~= "hurt" then
shown, hidden = 0, 1
elseif not curve then
shown, hidden = 1, 0
else
shown, hidden = UnitHealthPercent(unit, true, curve), UnitHealthPercent(unit, true, inverse)
end
record.container:SetAlpha(shown)
local label = record.label
if label then
fadeLevel(record, shown)
record.name:SetAlpha(0)
label.barFrame:SetAlpha(shown)
label:SetAlpha(hidden)
end
self:PlaceBuffs(unit, inCombat)
end
function Plates:PlaceBuffs(unit, inCombat)
local record = self.records[unit]
if not record then
return
end
local db = self.module.db
local mode = db.healthBar
local state
if mode == "never" then
state = "name"
elseif inCombat or mode == "always" or not curve and mode == "hurt" then
state = "bar"
elseif mode ~= "hurt" then
state = "name"
else
local health, maxHealth = UnitHealth(unit), UnitHealthMax(unit)
if readable(health) and readable(maxHealth) then
state = health < maxHealth and "bar" or "name"
else
state = "unsure"
end
end
record.buffsInCombat = inCombat
anchorRaidTarget(record, state == "bar" and "blizzard" or state, unit)
local where = db.buffs
if where ~= "above" and where ~= "blizzard" and state == "bar" then
where = "bar"
end
anchorBuffs(record, where, unit, state)
end
function Plates:Add(unit, frame)
local parts = Nameplates.Parts(frame)
if not (parts.container and self:IsOurs(unit)) then
return
end
local record = { container = parts.container }
local name = parts.name
if name and name.SetText then
record.name = name
record.levelFrame = parts.level
record.levelDiffFrame = parts.levelDiff
record.castBar = parts.castBar
record.buffs = parts.buffs
record.classification = parts.classification
record.raidTarget = parts.raidTarget
record.label = PlateLabel.Show(frame)
hookName(name)
mirrored[name] = { self, unit }
record.frame = frame
anchoredFrames[frame] = { self, unit }
hookAnchors(frame)
end
self.records[unit] = record
self:Layout(unit)
self:Fade(unit)
end
function Plates:Remove(unit)
local record = self.records[unit]
if not record then
return
end
self.records[unit] = nil
roleplay[unit] = nil
anchorBuffs(record, "blizzard")
record.container:SetAlpha(1)
fadeLevel(record, 1)
if record.name then
record.name:SetAlpha(1)
mirrored[record.name] = nil
end
anchorRaidTarget(record, "blizzard")
fadeRoleplayIcon(record, 1)
if record.frame then
anchoredFrames[record.frame] = nil
end
if record.label then
PlateLabel.Hide(record.label)
end
end
function Plates:Refresh()
for unit in pairs(self.records) do
self:Layout(unit)
self:Fade(unit)
end
end
function Plates:ApplyCVars(changing)
local db = self.module.db
for _, entry in ipairs(self.spec.cvars) do
local value = entry.value
if type(value) == "function" then
ns.CVars.Set(db.saved, entry.names, value(db))
elseif not changing then
ns.CVars.Set(db.saved, entry.names, value)
end
end
end
function Plates:SyncRoleplay()
local wants = self.spec.Roleplay
useRoleplay(self, wants and wants(self.module.db) or false)
end
function Plates:Enable()
active[self] = true
local module = self.module
if not curve then
curve, inverse = ns.HealthStepCurve(1, 0), ns.HealthStepCurve(0, 1)
end
self.style.db = module.db
self:SyncRoleplay()
self:ApplyCVars()
for _, event in ipairs(EVENTS) do
module:On(event, self.onUnitEvent)
end
if self.style.icons then
for _, event in ipairs(SOCIAL_EVENTS) do
if hasEvent(event) then
module:On(event, self.onSocialChange)
end
end
end
module:On("UNIT_FACTION", self.onFaction)
module:On("PLAYER_REGEN_DISABLED", self.onPlayerCombat)
module:On("PLAYER_REGEN_ENABLED", self.onPlayerCombat)
Nameplates.Register(self, {
OnAdded = self.onAdded,
OnRemoved = self.onRemoved,
OnCastBar = function(unit) self:Layout(unit) end,
})
end
function Plates:Disable()
active[self] = nil
useRoleplay(self, false)
Nameplates.Unregister(self)
ns.CVars.RestoreAll(self.module.db.saved)
end
function FriendlyPlates.DrawsPlayers()
for plates in pairs(active) do
if plates.spec.players then
return true
end
end
return false
end
