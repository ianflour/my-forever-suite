local _, ns = ...
local ipairs, pairs, format, huge = ipairs, pairs, string.format, math.huge
local sort, concat, unpack = table.sort, table.concat, unpack
local tonumber, tostring, min, max = tonumber, tostring, math.min, math.max
local UnitClass, UnitLevel, UnitExists, UnitCanAssist = UnitClass, UnitLevel, UnitExists, UnitCanAssist
local UnitIsDeadOrGhost, UnitIsUnit, InCombatLockdown = UnitIsDeadOrGhost, UnitIsUnit, InCombatLockdown
local UnitName, CreateFrame, UnitIsPlayer = UnitName, CreateFrame, UnitIsPlayer
local GetTime, C_Spell = GetTime, C_Spell
local GetBindingKey, GetBindingText = GetBindingKey, GetBindingText
local UnitPowerType, Enum = UnitPowerType, Enum
local IsInGroup, IsInRaid, GetNumGroupMembers = IsInGroup, IsInRaid, GetNumGroupMembers
local UnitIsConnected, UnitIsVisible = UnitIsConnected, UnitIsVisible
local RegisterStateDriver, UIParent, GameTooltip = RegisterStateDriver, UIParent, GameTooltip
local UnitGroupRolesAssigned, GetPartyAssignment = UnitGroupRolesAssigned, GetPartyAssignment
local GREEN_FONT_COLOR = GREEN_FONT_COLOR
local L = ns.L
local Frames, Spellbook, Talents = ns.Frames, ns.Spellbook, ns.Talents
local readable, isTrue = ns.IsReadable, ns.IsTrue
local macros = ns.modules.Macros
local internal = macros.internal
local module = macros:NewPart({
key = "smartBuff", name = L.MACROS_SMARTBUFF, description = L.MACROS_SMARTBUFF_DESC,
section = L.MACROS_SMARTBUFF,
}, {
smartBuff = true,
smartBuffRecast = 50,
smartBuffNPCs = false,
smartBuffTanks = "tanksOrYou",
smartBuffGroup = false,
smartBuffWide = true,
smartBuffWideMin = 3,
smartBuffReminder = false,
smartBuffBackground = true,
smartBuffBorder = true,
smartBuffOpacity = 80,
smartBuffKey = true,
smartBuffDismiss = 5,
smartBuffX = 0,
smartBuffY = -180,
smartBuffScale = 100,
})
local function playersText(value)
return format(ns.Text.Plural(L.MACROS_SMARTBUFF_WIDE_MIN_FORMAT, value), value)
end
local function hasTankBuffs()
local _, class = UnitClass("player")
for _, entry in ipairs(readable(class) and ns.Data.smartBuffs[class] or {}) do
if entry.tanks then
return true
end
end
return false
end
module:AddOptions({
{
key = "smartBuffRecast", name = L.MACROS_SMARTBUFF_RECAST,
description = L.MACROS_SMARTBUFF_RECAST_DESC,
min = 0, max = 90, step = 5,
format = function(value) return L.MACROS_SMARTBUFF_RECAST_FORMAT:format(value) end,
},
{
key = "smartBuffNPCs", name = L.MACROS_SMARTBUFF_NPCS,
description = L.MACROS_SMARTBUFF_NPCS_DESC, added = "1.10.0",
},
{
key = "smartBuffTanks", name = L.MACROS_SMARTBUFF_TANKS,
description = L.MACROS_SMARTBUFF_TANKS_DESC, shown = hasTankBuffs, added = "1.10.0",
choices = {
{ "tanksOrYou", L.MACROS_SMARTBUFF_TANKS_OR_YOU },
{ "tanksAndYou", L.MACROS_SMARTBUFF_TANKS_AND_YOU },
{ "you", L.MACROS_SMARTBUFF_TANKS_YOU },
{ "everyone", L.MACROS_SMARTBUFF_TANKS_EVERYONE },
},
},
{
key = "smartBuffGroup", name = L.MACROS_SMARTBUFF_GROUP,
description = L.MACROS_SMARTBUFF_GROUP_DESC, added = "1.10.0",
},
{
key = "smartBuffWide", name = L.MACROS_SMARTBUFF_WIDE,
description = L.MACROS_SMARTBUFF_WIDE_DESC, requires = "smartBuffGroup",
slider = "smartBuffWideMin", added = "1.10.0",
},
{
key = "smartBuffWideMin", name = L.MACROS_SMARTBUFF_WIDE_MIN,
description = L.MACROS_SMARTBUFF_WIDE_MIN_DESC, requires = "smartBuffWide",
min = 2, max = 10, step = 1, format = playersText, added = "1.10.0",
},
{
key = "smartBuffReminder", name = L.MACROS_SMARTBUFF_REMINDER,
description = L.MACROS_SMARTBUFF_REMINDER_DESC, added = "1.10.0",
},
{
key = "smartBuffBackground", name = L.MACROS_SMARTBUFF_BACKGROUND,
description = L.MACROS_SMARTBUFF_BACKGROUND_DESC, requires = "smartBuffReminder",
added = "1.10.0",
},
Frames.BorderOption("smartBuffBorder", nil,
{ requires = "smartBuffBackground", added = "1.10.0" }),
Frames.BackgroundOption("smartBuffOpacity", nil,
{ requires = "smartBuffBackground", added = "1.10.0" }),
{
key = "smartBuffKey", name = L.MACROS_SMARTBUFF_KEY,
description = L.MACROS_SMARTBUFF_KEY_DESC, requires = "smartBuffReminder",
added = "1.10.0",
},
{
key = "smartBuffDismiss", name = L.MACROS_SMARTBUFF_DISMISS,
description = L.MACROS_SMARTBUFF_DISMISS_DESC, requires = "smartBuffReminder",
min = 1, max = 30, step = 1, format = ns.Text.Minutes, added = "1.10.0",
},
})
local NAME = L.MACROS_SMARTBUFF_MACRO
local BUTTON_NAME = "MyForeverSuiteSmartBuffButton"
local DELAY = 0.1
local GROUP_DELAY = 0.5
local RANGE_RECHECK = 2
local ICON_SIZE = 28
local PAD = 7
local GAP = 8
local SAMPLE_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local BUFFS = ns.Data.smartBuffs
do
local spells = {}
for _, list in pairs(BUFFS) do
for _, entry in ipairs(list) do
spells[entry.id] = entry.name
end
end
for id, name in pairs(ns.Data.smartBuffStronger) do
spells[id] = name
end
ns.GameData.New("smartBuffSpells", spells, { kind = "spell", label = L.MACROS_SMARTBUFF })
end
local LEVELS = ns.GameData.New("smartBuffLevels", ns.Data.smartBuffLevels,
{ kind = "spell", label = L.MACROS_SMARTBUFF })
local PHYSICAL = { WARRIOR = true, ROGUE = true }
local OWN_TREES = {
PALADIN = { physical = { [2] = true, [3] = true }, untalented = "physical" },
DRUID = { physical = { [2] = true }, untalented = "mana" },
}
local playerClass
local ranks
local incomplete = false
local written
local lastBody
local checkTimer = Frames.Timer(module)
local rangeTimer = Frames.Timer(module)
local button
local shown
local function classOf(unit)
local _, class = UnitClass(unit)
return readable(class) and class or nil
end
local function isPlayer(unit)
local player = UnitIsPlayer(unit)
if not readable(player) then
return nil
end
return player and true or false
end
local function nameOf(id)
local name = C_Spell.GetSpellName(id)
return ns.IsText(name, true) and name or nil
end
local function spellName(entry)
return nameOf(entry.id)
end
local function givesOthers()
for _, entry in ipairs(BUFFS[playerClass] or {}) do
if entry.who ~= "self" then
return true
end
end
return false
end
local function usesMana(unit, isSelf)
local class = isSelf and playerClass or classOf(unit)
if class then
return not PHYSICAL[class]
end
local mana = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
local power = UnitPowerType(unit)
return readable(power) and power == mana or false
end
local function kindOf(unit, isSelf)
local trees = isSelf and OWN_TREES[playerClass]
if trees then
local tab, total = Talents.Dominant()
if not tab or total == 0 then
return trees.untalented
end
return trees.physical[tab.index] and "physical" or "mana"
end
return usesMana(unit, isSelf) and "mana" or "physical"
end
local function fits(entry, kind, isSelf)
if entry.who == "self" then
return isSelf
end
return entry.who == "any" or entry.who == kind
end
local function groupUnits()
local list = {}
if IsInRaid() then
local count = GetNumGroupMembers()
count = readable(count) and tonumber(count) or 0
for i = 1, count do
list[#list + 1] = "raid" .. i
end
elseif IsInGroup() then
for i = 1, 4 do
list[#list + 1] = "party" .. i
end
end
local units = {}
for _, unit in ipairs(list) do
if isTrue(UnitExists(unit)) and not ns.IsTrueOrSecret(UnitIsUnit(unit, "player"))
and isPlayer(unit) ~= false then
units[#units + 1] = unit
end
end
return units
end
local function isTank(unit)
local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
if readable(role) and role == "TANK" then
return true
end
return GetPartyAssignment and IsInRaid() and isTrue(GetPartyAssignment("MAINTANK", unit)) or false
end
local tankStamp, tankAny
local function anyTank()
local now = GetTime()
if tankStamp ~= now then
tankStamp, tankAny = now, false
if IsInGroup() then
tankAny = isTank("player")
if not tankAny then
for _, unit in ipairs(groupUnits()) do
if isTank(unit) then
tankAny = true
break
end
end
end
end
end
return tankAny
end
local function forUnit(entry, unit, isSelf)
if not entry.tanks or unit == "target" then
return true
end
return internal.TankBuffFor(module.db.smartBuffTanks, isSelf, isTank(isSelf and "player" or unit),
anyTank())
end
local function aurasOf(unit)
if not ns.AurasReadable() then
return nil
end
local found, now = {}, GetTime()
local listed = ns.EachAura(unit, "HELPFUL", function(aura)
local name, expires, source = aura.name, aura.expirationTime, aura.sourceUnit
if ns.IsText(name, true) then
local left = readable(expires) and tonumber(expires) or 0
local length = readable(aura.duration) and tonumber(aura.duration) or 0
local id = aura.spellId
found[name] = {
rank = readable(id) and id and Spellbook.Rank(id) or nil,
mine = ns.IsText(source, true) and isTrue(UnitIsUnit(source, "player")),
left = left > 0 and left - now or huge,
length = length,
}
end
end)
return listed and found or nil
end
local function spellLevel(id)
local learned = Spellbook.LevelLearned(id)
if learned and learned > 0 then
return learned
end
return LEVELS:Get(id)
end
local function bestRank(name, unit)
local list = ranks and ranks[name]
if not (list and #list > 0) then
return nil
end
local level = UnitLevel(unit)
level = readable(level) and tonumber(level) or 0
if level <= 0 then
return list[#list]
end
for i = #list, 1, -1 do
local learned = spellLevel(list[i].id)
if not learned or learned - 10 <= level then
return list[i]
end
end
return nil, "low"
end
local function castText(name, unit)
local best = bestRank(name, unit)
if not best then
return nil
end
if best.rank > 0 and best.subtext ~= "" then
return format("%s(%s)", name, best.subtext)
end
return name
end
local function pick(unit, isSelf, auras, trace, skip)
local list = BUFFS[playerClass]
if not list then
return nil
end
local kind = kindOf(unit, isSelf)
local percent = (module.db.smartBuffRecast or 0) / 100
local soonest = huge
local function live(aura)
local margin = aura and aura.length > 0 and aura.length * percent or 0
if aura and aura.left > margin then
soonest = min(soonest, aura.left - margin)
return aura
end
return nil
end
local function has(entry)
local name = spellName(entry)
if not (name and auras) then
return nil
end
local aura = auras[name]
if aura and not aura.mine and aura.rank then
local best = bestRank(name, unit)
if best and best.rank > aura.rank then
aura = nil
end
end
if live(aura) then
return aura, name
end
for _, id in ipairs(entry.stronger or {}) do
local stronger = nameOf(id)
if stronger and live(auras[stronger]) then
return auras[stronger], stronger
end
end
return nil
end
local full = {}
for _, entry in ipairs(list) do
if entry.group then
local aura, matched = has(entry)
if aura and aura.mine then
full[entry.group] = { name = matched, suits = fits(entry, kind, isSelf) }
end
end
end
local mana = usesMana(unit, isSelf)
local cast, blocked
local chosen
for pass = 1, 2 do
for _, entry in ipairs(list) do
local suits = fits(entry, kind, isSelf)
local wanted = (pass == 1 and suits or pass == 2 and not suits and entry.who ~= "self"
and (entry.who ~= "mana" or mana)) and forUnit(entry, unit, isSelf)
and not (skip and skip[entry.id])
local name = wanted and spellName(entry)
if name then
local _, matched = has(entry)
local held = entry.group and full[entry.group]
if held and (pass == 2 or held.suits) then
matched = matched or held.name
end
if not matched then
cast = castText(name, unit)
chosen = cast and entry
elseif pass == 1 then
blocked = blocked or matched
end
end
if cast then
break
end
end
if cast then
break
end
end
if trace then
trace.kind, trace.mana, trace.full, trace.cast = kind, mana, full, cast
for _, entry in ipairs(list) do
local name = spellName(entry)
local aura, matched = has(entry)
local best, low
if name then
best, low = bestRank(name, unit)
end
trace[#trace + 1] = { name = name or tostring(entry.id), rank = best and best.rank,
low = low, matched = matched, mine = aura and aura.mine, suits = fits(entry, kind, isSelf),
notFor = not forUnit(entry, unit, isSelf) }
end
end
return cast, soonest, blocked, chosen
end
local function wideName(entry)
local id = entry.reach and entry.stronger and entry.stronger[1]
return id and nameOf(id) or nil, id
end
local function canWide(entry)
local name = wideName(entry)
if not (name and ranks and ranks[name]) then
return false
end
if not C_Spell.IsSpellUsable then
return true
end
local usable, noMana = C_Spell.IsSpellUsable(name)
if readable(usable) and usable then
return true
end
return readable(noMana) and noMana == true
end
local function inRange(name, unit)
if not (name and C_Spell.IsSpellInRange) then
return true
end
local result = C_Spell.IsSpellInRange(name, unit)
return not (readable(result) and result == false)
end
local function buffsGroup()
return module.db.smartBuffGroup and IsInGroup() and givesOthers()
end
local function readGroup(ownCast, ownEntry, skip)
local members = {
{ unit = "player", cast = ownCast, entry = ownEntry, class = playerClass, ready = ownEntry ~= nil },
}
local soonest = huge
for _, unit in ipairs(groupUnits()) do
local member = { unit = unit, class = classOf(unit), ready = false }
if isTrue(UnitIsConnected(unit)) and not ns.IsTrueOrSecret(UnitIsDeadOrGhost(unit)) then
local auras = aurasOf(unit)
if auras then
local cast, soon, _, entry = pick(unit, false, auras, nil, skip)
soonest = min(soonest, soon or huge)
member.cast, member.entry = cast, entry
member.ready = entry ~= nil and isTrue(UnitIsVisible(unit))
and inRange(spellName(entry), unit)
end
end
members[#members + 1] = member
end
return members, soonest
end
local function wideCast(entry, unit)
local name, id = wideName(entry)
local cast = name and inRange(name, unit) and castText(name, unit)
return cast and { cast = cast, unit = unit, id = id, buff = entry.id } or nil
end
local function planGroup(ownCast, ownEntry, skip)
local members, soonest = readGroup(ownCast, ownEntry, skip)
local db = module.db
local minimum = db.smartBuffWide and db.smartBuffWideMin or nil
local index, wide, wideFor = internal.PlanGroup(members, minimum, canWide)
local member = index and members[index]
if not member then
return nil, soonest, members, wideFor
end
local choice = wide and wideCast(member.entry, member.unit)
return choice or { cast = member.cast, unit = member.unit, id = member.entry.id,
buff = member.entry.id }, soonest,
members, wideFor
end
local function wideForTarget(entry, members, wideFor)
for index, member in ipairs(members) do
if wideFor[index] and member.entry == entry and member.unit ~= "player"
and isTrue(UnitIsUnit("target", member.unit)) then
return wideCast(entry, "target")
end
end
return nil
end
local function assistTarget()
return UnitExists("target") and not ns.IsTrueOrSecret(UnitIsUnit("target", "player"))
and isTrue(UnitCanAssist("player", "target")) and not isTrue(UnitIsDeadOrGhost("target"))
end
local function friendlyTarget()
return assistTarget() and internal.BuffsTarget(isPlayer("target"), module.db.smartBuffNPCs)
end
local function iconSpell()
for _, entry in ipairs(BUFFS[playerClass] or {}) do
local name = spellName(entry)
if name and ranks and ranks[name] then
return name
end
end
return nil
end
local function body(target, fallback)
local click = "\n/click " .. BUTTON_NAME
if target then
return format("#showtooltip%s\n/cast [@target,help,nodead] %s%s", click, target,
fallback and format("; [@%s] %s", fallback.unit, fallback.cast) or "")
end
if fallback then
return format("#showtooltip%s\n/cast [@%s] %s", click, fallback.unit, fallback.cast)
end
local icon = iconSpell()
return (icon and format("#showtooltip %s", icon) or "#showtooltip") .. click
end
local function explain()
if not module.enabled then
return
end
local own = written and written.self
local group = own and written.selfUnit ~= "player"
if givesOthers() and friendlyTarget() then
local auras = aurasOf("target")
local cast, _, blocked = pick("target", false, auras)
if cast then
return
end
local name = UnitName("target")
name = ns.IsText(name, true) and name or L.MACROS_SMARTBUFF_TARGET
if blocked then
local text = group and L.MACROS_SMARTBUFF_HAS_GROUP
or own and L.MACROS_SMARTBUFF_HAS_SELF or L.MACROS_SMARTBUFF_HAS
Frames.ErrorMessage(format(text, name, blocked))
return
end
local text
if pick("target", false, nil) then
text = group and L.MACROS_SMARTBUFF_HAS_ALL_GROUP
or own and L.MACROS_SMARTBUFF_HAS_ALL_SELF or L.MACROS_SMARTBUFF_HAS_ALL
else
text = group and L.MACROS_SMARTBUFF_CANT_GROUP
or own and L.MACROS_SMARTBUFF_CANT_SELF or L.MACROS_SMARTBUFF_CANT
end
Frames.ErrorMessage(format(text, name))
elseif not own then
Frames.ErrorMessage(buffsGroup() and L.MACROS_SMARTBUFF_NOTHING_GROUP
or L.MACROS_SMARTBUFF_NOTHING)
end
end
local holder
local reminder
local editing = false
local dismissed = {}
local dismissTimer = Frames.Timer(module)
local function reminderOn()
return module.enabled and module.db.smartBuffReminder
end
local function hiddenBuffs()
local now, set, soonest = GetTime(), nil, huge
for id, back in pairs(dismissed) do
if back <= now then
dismissed[id] = nil
else
set = set or {}
set[id] = true
soonest = min(soonest, back - now)
end
end
return set, soonest
end
local function unitText(unit)
if unit == "player" then
return L.MACROS_SMARTBUFF_YOU
end
local name = UnitName(unit)
if not ns.IsText(name, true) then
return L.MACROS_SMARTBUFF_TARGET
end
local color = ns.Colors.Class(unit)
return color and ns.Colors.Text(color, name) or name
end
local function keyText()
if not module.db.smartBuffKey then
return ""
end
local key = ns.ActionButtons.MacroKey(NAME) or GetBindingKey("CLICK " .. BUTTON_NAME .. ":LeftButton")
if not key then
return ""
end
local short = ns.Providers.Get("shortKeybinds") and ns.Keys.Short(key)
return short or GetBindingText(key, nil, true)
end
local function drawReminder()
local choice = shown
local face = reminder.face
local icon = choice and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(choice.id)
face.icon:SetTexture(readable(icon) and icon or SAMPLE_ICON)
face.who:SetText(choice and unitText(choice.unit) or L.MACROS_SMARTBUFF_YOU)
face.spell:SetText(choice and nameOf(choice.id) or L.MACROS_SMARTBUFF)
face.key:SetText(keyText())
reminder.box:SetShown(module.db.smartBuffBackground and true or false)
Frames.StyleBox(reminder.box, module.db.smartBuffBorder, module.db.smartBuffOpacity)
local width = max(face.who:GetStringWidth(), face.spell:GetStringWidth())
reminder:SetWidth(PAD + ICON_SIZE + GAP + width + PAD + 2)
end
local function placeReminder()
if not reminder or InCombatLockdown() then
return
end
reminder:SetScale(module.db.smartBuffScale / 100)
ns.EditMode.Place(reminder, module.db.smartBuffX, module.db.smartBuffY)
end
local function onReminderEnter(self)
self.face.highlight:Show()
if not shown then
return
end
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
GameTooltip:SetSpellByID(shown.id)
local minutes = module.db.smartBuffDismiss
GameTooltip:AddLine(format(ns.Text.Plural(L.MACROS_SMARTBUFF_DISMISS_HINT, minutes), minutes),
GREEN_FONT_COLOR:GetRGB())
GameTooltip:Show()
end
local function onReminderLeave(self)
self.face.highlight:Hide()
GameTooltip:Hide()
end
local onReminderClick
local function buildReminder()
holder = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
RegisterStateDriver(holder, "visibility", "[combat] hide; show")
reminder = CreateFrame("Button", nil, holder, "SecureActionButtonTemplate")
reminder:SetSize(160, ICON_SIZE + 2 * PAD)
reminder:SetFrameStrata("MEDIUM")
reminder:RegisterForClicks("AnyUp", "AnyDown")
reminder:SetAttribute("*type2", "")
reminder:SetScript("PostClick", function(self, button, down)
onReminderClick(self, button, down)
end)
local box = Frames.StyledBox(reminder)
box:SetAllPoints(reminder)
reminder.box = box
local face = CreateFrame("Frame", nil, reminder)
face:SetAllPoints(reminder)
face:SetFrameLevel(box:GetFrameLevel() + 1)
reminder.face = face
face.icon = face:CreateTexture(nil, "ARTWORK")
face.icon:SetSize(ICON_SIZE, ICON_SIZE)
face.icon:SetPoint("LEFT", PAD, 0)
face.highlight = face:CreateTexture(nil, "OVERLAY")
face.highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
face.highlight:SetBlendMode("ADD")
face.highlight:SetAllPoints(face.icon)
face.highlight:Hide()
face.key = face:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
face.key:SetPoint("TOPRIGHT", face.icon, "TOPRIGHT", -1, -2)
face.key:SetSize(ICON_SIZE - 2, 10)
face.key:SetJustifyH("RIGHT")
face.key:SetWordWrap(false)
face.who = face:CreateFontString(nil, "OVERLAY", "GameFontNormal")
face.who:SetPoint("TOPLEFT", face.icon, "TOPRIGHT", GAP, -1)
face.spell = face:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
face.spell:SetPoint("BOTTOMLEFT", face.icon, "BOTTOMRIGHT", GAP, 2)
face.spell:SetTextColor(unpack(ns.Colors.GRAY))
reminder:SetScript("OnEnter", onReminderEnter)
reminder:SetScript("OnLeave", onReminderLeave)
reminder:Hide()
end
local function syncReminder()
ns.AfterCombat(function()
if not reminder then
return
end
local choice = reminderOn() and shown or nil
local text = choice and format("/cast [@%s] %s", choice.unit, choice.cast) or nil
reminder:SetAttribute("type", text and "macro" or nil)
reminder:SetAttribute("macrotext", text)
drawReminder()
reminder:SetShown(reminderOn() and (choice ~= nil or editing))
end)
end
local function onEditMode(active)
editing = active and true or false
syncReminder()
end
local function wantReminder()
ns.AfterCombat(function()
if reminderOn() then
if not reminder then
buildReminder()
end
placeReminder()
ns.EditMode.Register(reminder, L.MACROS_SMARTBUFF_REMINDER, function(x, y)
module.db.smartBuffX, module.db.smartBuffY = x, y
end, {
onChange = onEditMode,
reset = function()
module.db.smartBuffX, module.db.smartBuffY = nil, nil
placeReminder()
end,
scale = {
min = 50, max = 200, step = 10, format = "%d%%",
get = function() return module.db.smartBuffScale end,
set = function(value)
module.db.smartBuffScale = value
placeReminder()
end,
},
})
elseif reminder then
ns.EditMode.Unregister(reminder)
editing = false
end
syncReminder()
end)
end
local refresh
local function lookAgain(seconds)
if seconds < huge then
checkTimer:Start(seconds + 0.5, function() refresh() end)
else
checkTimer:Cancel()
end
end
local function checkInCombat()
if not written then
return
end
local state
if givesOthers() and friendlyTarget() then
local should = pick("target", false, nil)
if should and should ~= (written.target or nil) then
state = "stale"
Frames.ErrorMessage(L.MACROS_SMARTBUFF_STALE)
end
elseif written.target and assistTarget() then
state = "stale"
Frames.ErrorMessage(L.MACROS_SMARTBUFF_STALE)
end
if not state and not written.target and not written.self then
state = "none"
end
internal.Mark(NAME, state)
end
local function choose(skip)
local target, soonTarget, targetEntry = nil, huge, nil
if givesOthers() and friendlyTarget() then
local _
target, soonTarget, _, targetEntry = pick("target", false, aurasOf("target"), nil, skip)
end
local own, soonOwn, _, ownEntry = pick("player", true, aurasOf("player"), nil, skip)
local fallback = own and { cast = own, unit = "player", id = ownEntry.id, buff = ownEntry.id }
or nil
local targetChoice = target
and { cast = target, unit = "target", id = targetEntry.id, buff = targetEntry.id } or nil
local soonGroup = huge
if buffsGroup() then
local members, wideFor
fallback, soonGroup, members, wideFor = planGroup(own, ownEntry, skip)
targetChoice = target and wideForTarget(targetEntry, members, wideFor) or targetChoice
end
return targetChoice, fallback, target, min(soonTarget or huge, soonOwn or huge, soonGroup)
end
function refresh(targetChanged)
if not module.enabled or not playerClass then
return
end
if InCombatLockdown() then
if targetChanged then
checkInCombat()
end
return
end
if not internal.Ready() then
return
end
if not ranks then
local complete
ranks, complete = Spellbook.Ranks()
incomplete = not complete
end
local targetChoice, fallback, target, soonest = choose(nil)
if buffsGroup() then
rangeTimer:Start(RANGE_RECHECK, function() refresh() end)
else
rangeTimer:Cancel()
end
local text = body(targetChoice and targetChoice.cast, fallback)
if internal.Write(NAME, text) then
lastBody = text
written = { target = target or false, self = fallback and fallback.cast or false,
selfUnit = fallback and fallback.unit }
internal.Mark(NAME, not (target or fallback) and "none" or nil)
end
shown = targetChoice or fallback
local hidden = reminder and shown and hiddenBuffs()
if hidden and hidden[shown.buff] then
local hiddenTarget, hiddenFallback, _, soonHidden = choose(hidden)
shown = hiddenTarget or hiddenFallback
soonest = min(soonest, soonHidden)
end
if reminder then
syncReminder()
end
lookAgain(soonest)
end
local function watchHidden()
local set, soonest = hiddenBuffs()
if set then
dismissTimer:Start(soonest + 0.1, function()
watchHidden()
refresh()
end)
else
dismissTimer:Cancel()
end
end
function onReminderClick(self, button, down)
if button ~= "RightButton" or down or not shown or not reminderOn() or InCombatLockdown() then
return
end
dismissed[shown.buff] = GetTime() + module.db.smartBuffDismiss * 60
watchHidden()
refresh()
if GameTooltip:IsOwned(self) then
if shown then
onReminderEnter(self)
else
GameTooltip:Hide()
end
end
end
local function forgetHidden()
dismissed = {}
dismissTimer:Cancel()
end
local queue = Frames.Coalesce(refresh, DELAY, module)
local keyChanged = Frames.Coalesce(function()
if reminder and module.db.smartBuffKey then
syncReminder()
end
end, 0.2, module)
local function onMacros()
if not (lastBody and internal.Holds(NAME, lastBody)) then
queue()
end
end
local function onTarget()
if InCombatLockdown() then
refresh(true)
else
queue()
end
end
local AURA_UNITS = { "player", "target" }
local function onAura()
queue()
end
local function onSpells()
ranks = nil
queue()
end
local function onLoaded()
if incomplete then
ranks = nil
queue()
end
end
local queueGroup = Frames.Coalesce(refresh, GROUP_DELAY, module)
local function onRoster()
queueGroup()
end
local function onGroupAura(_, unit)
if ns.IsText(unit, true) and (unit:sub(1, 5) == "party" or unit:sub(1, 4) == "raid") then
queueGroup()
end
end
module:OnWhile("smartBuffGroup", {
UNIT_AURA = onGroupAura,
UNIT_CONNECTION = queueGroup,
})
function module:OnReady()
queue()
end
function module:OnEnable()
if not (Spellbook.Available() and C_Spell.GetSpellName) then
return
end
internal.Want(NAME)
playerClass = classOf("player")
ranks, written, lastBody = nil, nil, nil
if not button then
button = CreateFrame("Button", BUTTON_NAME)
button:SetScript("OnClick", explain)
end
self:On("PLAYER_TARGET_CHANGED", onTarget)
self:OnUnit("UNIT_AURA", AURA_UNITS, onAura)
self:OnUnit("UNIT_LEVEL", AURA_UNITS, onAura)
self:On("SPELLS_CHANGED", onSpells)
self:On("LEARNED_SPELL_IN_SKILL_LINE", onSpells)
self:On("PLAYER_LEVEL_UP", onSpells)
self:On("SPELL_DATA_LOAD_RESULT", onLoaded)
self:On("PLAYER_REGEN_ENABLED", queue)
self:On("UPDATE_MACROS", onMacros)
self:On("UPDATE_BINDINGS", keyChanged)
self:On("ACTIONBAR_SLOT_CHANGED", keyChanged)
if ns.HasEvent("TRAIT_CONFIG_UPDATED") then
self:On("TRAIT_CONFIG_UPDATED", queue)
end
self:On("GROUP_ROSTER_UPDATE", onRoster)
if ns.HasEvent("PLAYER_ROLES_ASSIGNED") then
self:On("PLAYER_ROLES_ASSIGNED", onRoster)
end
wantReminder()
queue()
end
function module:OnDisable()
written, ranks, lastBody, shown = nil, nil, nil, nil
forgetHidden()
internal.Delete(NAME)
wantReminder()
end
function module:OnOptionChanged(key)
if key == "smartBuffReminder" then
forgetHidden()
wantReminder()
queue()
elseif key == "smartBuffBackground" or key == "smartBuffBorder" or key == "smartBuffOpacity"
or key == "smartBuffKey" then
if reminder then
syncReminder()
end
elseif key == "smartBuffRecast" or key == "smartBuffGroup" or key == "smartBuffWide"
or key == "smartBuffWideMin" or key == "smartBuffTanks" or key == "smartBuffNPCs" then
queue()
end
end
ns.AddCommand("buffs", "", L.MACROS_SMARTBUFF_COMMAND, function()
if not (module.enabled and playerClass) then
ns.Print(L.MACROS_SMARTBUFF_DIAG_OFF)
return
end
if not ranks then
ranks = Spellbook.Ranks()
end
local unit = givesOthers() and friendlyTarget() and "target" or "player"
local isSelf = unit == "player"
local auras = aurasOf(unit)
local trace = {}
pick(unit, isSelf, auras, trace)
local name = UnitName(unit)
name = ns.IsText(name, true) and name or unit
ns.Print(format(L.MACROS_SMARTBUFF_DIAG_UNIT, name, classOf(unit) or "?", trace.kind or "?",
trace.mana and L.MACROS_SMARTBUFF_DIAG_MANA or L.MACROS_SMARTBUFF_DIAG_NO_MANA))
for _, line in ipairs(trace) do
local state = line.matched
and format(line.mine and L.MACROS_SMARTBUFF_DIAG_HAS_MINE or L.MACROS_SMARTBUFF_DIAG_HAS,
line.matched)
or line.notFor and L.MACROS_SMARTBUFF_DIAG_NOT_FOR
or L.MACROS_SMARTBUFF_DIAG_MISSING
ns.Print(format(L.MACROS_SMARTBUFF_DIAG_BUFF, line.name,
line.low and L.MACROS_SMARTBUFF_DIAG_TOO_LOW
or line.rank == 0 and L.MACROS_SMARTBUFF_DIAG_NO_RANKS
or line.rank and format(L.MACROS_SMARTBUFF_DIAG_RANK, line.rank)
or L.MACROS_SMARTBUFF_DIAG_UNKNOWN,
line.suits and L.MACROS_SMARTBUFF_DIAG_SUITS or L.MACROS_SMARTBUFF_DIAG_FALLBACK, state))
end
for group, held in pairs(trace.full or {}) do
local text = held.suits and L.MACROS_SMARTBUFF_DIAG_FULL
or trace.cast and L.MACROS_SMARTBUFF_DIAG_REPLACE or L.MACROS_SMARTBUFF_DIAG_KEEP
ns.Print(format(text, group, held.name))
end
ns.Print(format(L.MACROS_SMARTBUFF_DIAG_CASTS, trace.cast or L.MACROS_SMARTBUFF_DIAG_NOTHING))
if not auras then
ns.Print(L.MACROS_SMARTBUFF_DIAG_NO_AURAS)
return
end
local names = {}
for aura in pairs(auras) do
names[#names + 1] = aura
end
sort(names)
ns.Print(format(L.MACROS_SMARTBUFF_DIAG_AURAS, #names > 0 and concat(names, ", ")
or L.MACROS_SMARTBUFF_DIAG_NOTHING))
end, "Macros")
macros.actions[#macros.actions + 1] = {
name = L.MACROS_SMARTBUFF_PICKUP, button = L.MACROS_PICKUP_BUTTON,
description = L.MACROS_SMARTBUFF_PICKUP_DESC,
fn = function()
internal.Pickup(NAME, function()
ranks = nil
refresh()
end)
end,
}
