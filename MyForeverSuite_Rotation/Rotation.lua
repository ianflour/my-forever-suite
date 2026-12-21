local _, ns = ...
-- Rotation: a panel with the spell rotation for your class, your active spec (the talent tree with
-- the most points; before you have talents, the usual leveling spec) and your level. Only spells you
-- know are in it, in priority order, and the one to press now is marked. Each step says when it's
-- used (keep it on the target, at 5 combo points, when it lights up, ...). Spells of the rotation you
-- don't have yet are listed greyed out with the level they come at. It only shows: you press the keys.
local CreateFrame, UIParent, GameTooltip = CreateFrame, UIParent, GameTooltip
local format, ipairs, type, tonumber, max, concat, sort = string.format, ipairs, type, tonumber, math.max, table.concat, table.sort
local L = ns.L
local module = ns.NewModule("Rotation", L.ROTATION_DESC, {
enabled = false,
show = "target",
spec = "auto",
compact = false,
upcoming = 3,
size = 22,
scale = 100,
})
module.title = L.ROTATION_TITLE
module.category = "character"
module.added = "1.12.0"
module.perCharacter = { spec = true }
module.options = {
{ key = "show", name = L.ROTATION_SHOW, description = L.ROTATION_SHOW_DESC, choices = {
{ "target", L.ROTATION_SHOW_TARGET },
{ "combat", L.ROTATION_SHOW_COMBAT },
{ "always", L.ROTATION_SHOW_ALWAYS },
} },
{ key = "spec", name = L.ROTATION_SPEC, description = L.ROTATION_SPEC_DESC, choices = {
{ "auto", L.ROTATION_SPEC_AUTO },
{ "1", format(L.ROTATION_SPEC_TREE, 1) },
{ "2", format(L.ROTATION_SPEC_TREE, 2) },
{ "3", format(L.ROTATION_SPEC_TREE, 3) },
} },
{ key = "compact", name = L.ROTATION_COMPACT, description = L.ROTATION_COMPACT_DESC },
{ key = "upcoming", name = L.ROTATION_UPCOMING, description = L.ROTATION_UPCOMING_DESC,
min = 0, max = 8, step = 1, format = "%d" },
{ key = "size", name = L.ROTATION_SIZE, description = L.ROTATION_SIZE_DESC, min = 14, max = 40, step = 1, format = "%d" },
}
module.internal = {}
local internal = module.internal

-- The rotations. Each class: its three talent trees in the game's order, and the tree to use while
-- you have no talents yet. Each step: the spell's first rank (the highest rank you know is used),
-- then when it's used:
-- buff: keep it on yourself (true: this spell; a list: any of these counts)
-- debuff: keep it on the target (yours; any = true: anyone's), stacks: up to that many
-- exec: target under that % health; combo: combo points; power: at least that much rage/energy
-- lit: only when the game lights it up (after a dodge, block, parry); cd: a cooldown to use when ready
-- ooc: to open a fight; combat: only in combat; stealth: from stealth; self: no target needed
-- pet: pet under that % health; mana: under that % mana, with minHealth % health or more
-- seal: while a paladin seal is up; targetHas: while that spell of yours is on the target
-- totem: that totem slot is empty; imbue: the main hand has no imbue; creature: Undead and Demons only
-- close: the enemy is next to you; moving: while you move; form: "cat", "bear" or "none" (druids)
-- maxPower: at most that much rage/energy; notExec: target at that % health or more; refresh: a buff
-- with that many seconds or less left counts as missing; procAura: while that aura is on you;
-- has: while that spell's buff is on you; talent: only with that talent; inStance: while in that
-- stance; stance: cast from that stance (shown as stance, then spell); gate: only while Bloodthirst
-- and Whirlwind are a global cooldown or more away; offgcd: off the global cooldown, it glows
-- by itself next to the step to press; execPower: under 20% only with that much rage/energy and
-- while Bloodthirst and Whirlwind wait
local SEALS = { 20375, 21084, 21082 } -- Seal of Command, Seal of Righteousness, Seal of the Crusader
local MAGE_ARMOR = { 6117, 7302, 168 } -- Mage Armor, Ice Armor, Frost Armor
local LOCK_ARMOR = { 706, 687 } -- Demon Armor, Demon Skin
internal.DATA = {
WARRIOR = {
default = 1,
{ -- Arms
{ 100, ooc = true }, -- Charge
{ 6673, buff = true }, -- Battle Shout
{ 5308, exec = 20 }, -- Execute
{ 12294 }, -- Mortal Strike
{ 7384, lit = true }, -- Overpower
{ 772, debuff = true }, -- Rend
{ 1680 }, -- Whirlwind
{ 78, power = 50 }, -- Heroic Strike
},
{ -- Fury: WoWSims Forever's Fury preset (fury.apl.json, 18 Dec 2026)
{ 100, ooc = true }, -- Charge
{ 6673, buff = true, ooc = true }, -- Battle Shout before the pull
{ 7386, debuff = true, any = true, stacks = 5 }, -- Sunder Armor up to 5
{ 12328, cd = true, exec = 20 }, -- Death Wish when the execute phase starts, then Recklessness (Marrow's compendium)
{ 1719, cd = true, exec = 20 }, -- Recklessness in the execute phase
{ 7384, procAura = 1282733, maxPower = 40, stance = 2457 }, -- Overpower when it procs, 40 rage or less
{ 1310222, stance = 2457, notExec = 20, gate = true }, -- Spearing Strike
{ 1680 }, -- Whirlwind (before Execute since 18 Dec)
{ 5308, exec = 20 }, -- Execute
{ 23881, notExec = 20 }, -- Bloodthirst
{ 772, debuff = true, power = 10, maxPower = 40, notExec = 20, stance = 2457, gate = true }, -- Rend (while leveling too: the gate passes without Bloodthirst)
{ 2458, inStance = 2457, combat = true }, -- back to Berserker Stance
{ 1715, has = 8512, notExec = 20, gate = true }, -- Hamstring with Windfury Totem
{ 1329555 }, -- Reckless Swings
{ 18499, talent = 20500, gate = true, combat = true }, -- Berserker Rage with Improved Berserker Rage
{ 6673, buff = true, refresh = 10, gate = true, combat = true }, -- Battle Shout, 10 s or less left
{ 78, power = 40, execPower = 60, offgcd = true }, -- Heroic Strike: 40+ rage; in execute 60+ while BT and WW wait
{ 2687, maxPower = 89, combat = true, offgcd = true }, -- Bloodrage under 90 rage
{ 20572, cd = true, combat = true, offgcd = true }, -- Blood Fury
{ 20554, cd = true, combat = true, offgcd = true }, -- Berserking
},
{ -- Protection
{ 100, ooc = true }, -- Charge
{ 6673, buff = true }, -- Battle Shout
{ 2565, buff = true, combat = true }, -- Shield Block
{ 6572, lit = true }, -- Revenge
{ 23922 }, -- Shield Slam
{ 7386, debuff = true, any = true, stacks = 5 }, -- Sunder Armor
{ 1160, debuff = true, any = true }, -- Demoralizing Shout
{ 6343, debuff = true, any = true }, -- Thunder Clap
{ 78, power = 40 }, -- Heroic Strike
},
},
PALADIN = {
default = 3,
{ -- Holy (soloing)
{ 19740, buff = true }, -- Blessing of Might
{ 21084, buff = SEALS }, -- Seal of Righteousness
{ 20271, seal = true }, -- Judgement
{ 24275, exec = 20 }, -- Hammer of Wrath
{ 879, creature = true }, -- Exorcism
{ 20473 }, -- Holy Shock
},
{ -- Protection
{ 25780, buff = true }, -- Righteous Fury
{ 19740, buff = true }, -- Blessing of Might
{ 20925, buff = true, combat = true }, -- Holy Shield
{ 21084, buff = SEALS }, -- Seal of Righteousness
{ 20271, seal = true }, -- Judgement
{ 26573, combat = true, self = true }, -- Consecration
{ 24275, exec = 20 }, -- Hammer of Wrath
},
{ -- Retribution
{ 19740, buff = true }, -- Blessing of Might
{ 20375, buff = SEALS }, -- Seal of Command
{ 21084, buff = SEALS }, -- Seal of Righteousness
{ 20271, seal = true }, -- Judgement
{ 24275, exec = 20 }, -- Hammer of Wrath
{ 879, creature = true }, -- Exorcism
{ 26573, combat = true, self = true }, -- Consecration
},
},
HUNTER = {
default = 1,
{ -- Beast Mastery
{ 136, pet = 50 }, -- Mend Pet
{ 13165, buff = true }, -- Aspect of the Hawk
{ 1130, debuff = true, any = true }, -- Hunter's Mark
{ 19574, cd = true, self = true, combat = true }, -- Bestial Wrath
{ 3045, cd = true, self = true, combat = true }, -- Rapid Fire
{ 1978, debuff = true }, -- Serpent Sting
{ 2643 }, -- Multi-Shot
{ 3044 }, -- Arcane Shot
{ 1495, lit = true }, -- Mongoose Bite
{ 2973 }, -- Raptor Strike
},
{ -- Marksmanship
{ 136, pet = 50 }, -- Mend Pet
{ 13165, buff = true }, -- Aspect of the Hawk
{ 1130, debuff = true, any = true }, -- Hunter's Mark
{ 3045, cd = true, self = true, combat = true }, -- Rapid Fire
{ 19434 }, -- Aimed Shot
{ 1978, debuff = true }, -- Serpent Sting
{ 2643 }, -- Multi-Shot
{ 3044 }, -- Arcane Shot
{ 1495, lit = true }, -- Mongoose Bite
{ 2973 }, -- Raptor Strike
},
{ -- Survival
{ 136, pet = 50 }, -- Mend Pet
{ 13165, buff = true }, -- Aspect of the Hawk
{ 1130, debuff = true, any = true }, -- Hunter's Mark
{ 1978, debuff = true }, -- Serpent Sting
{ 2643 }, -- Multi-Shot
{ 3044 }, -- Arcane Shot
{ 1495, lit = true }, -- Mongoose Bite
{ 2973 }, -- Raptor Strike
},
},
ROGUE = {
default = 2,
{ -- Assassination
{ 1833, stealth = true }, -- Cheap Shot
{ 5171, buff = true, combo = 2 }, -- Slice and Dice
{ 14177, cd = true, self = true, combo = 5 }, -- Cold Blood
{ 2098, combo = 5 }, -- Eviscerate
{ 1752 }, -- Sinister Strike
},
{ -- Combat
{ 1833, stealth = true }, -- Cheap Shot
{ 5171, buff = true, combo = 2 }, -- Slice and Dice
{ 13750, cd = true, self = true, combat = true }, -- Adrenaline Rush
{ 13877, cd = true, self = true, combat = true }, -- Blade Flurry
{ 14251, lit = true }, -- Riposte
{ 2098, combo = 5 }, -- Eviscerate
{ 1752 }, -- Sinister Strike
},
{ -- Subtlety
{ 8676, stealth = true }, -- Ambush
{ 1833, stealth = true }, -- Cheap Shot
{ 5171, buff = true, combo = 2 }, -- Slice and Dice
{ 2098, combo = 5 }, -- Eviscerate
{ 14278 }, -- Ghostly Strike
{ 16511 }, -- Hemorrhage
{ 1752 }, -- Sinister Strike
},
},
PRIEST = {
default = 3,
{ -- Discipline (soloing)
{ 588, buff = true }, -- Inner Fire
{ 17, buff = true, weakened = true }, -- Power Word: Shield
{ 589, debuff = true }, -- Shadow Word: Pain
{ 8092 }, -- Mind Blast
{ 585 }, -- Smite
},
{ -- Holy (soloing)
{ 588, buff = true }, -- Inner Fire
{ 17, buff = true, weakened = true }, -- Power Word: Shield
{ 589, debuff = true }, -- Shadow Word: Pain
{ 14914 }, -- Holy Fire
{ 8092 }, -- Mind Blast
{ 585 }, -- Smite
},
{ -- Shadow
{ 15473, buff = true }, -- Shadowform
{ 588, buff = true }, -- Inner Fire
{ 17, buff = true, weakened = true }, -- Power Word: Shield
{ 15286, debuff = true }, -- Vampiric Embrace
{ 589, debuff = true }, -- Shadow Word: Pain
{ 8092 }, -- Mind Blast
{ 15407 }, -- Mind Flay
{ 585 }, -- Smite
},
},
SHAMAN = {
default = 2,
{ -- Elemental
{ 324, buff = true }, -- Lightning Shield
{ 16166, cd = true, self = true, combat = true }, -- Elemental Mastery
{ 8050, debuff = true }, -- Flame Shock
{ 8042 }, -- Earth Shock
{ 403 }, -- Lightning Bolt
},
{ -- Enhancement
{ 8232, imbue = true }, -- Windfury Weapon
{ 8017, imbue = true }, -- Rockbiter Weapon
{ 324, buff = true }, -- Lightning Shield
{ 8075, totem = 2, combat = true }, -- Strength of Earth Totem
{ 3599, totem = 1, combat = true }, -- Searing Totem
{ 17364 }, -- Stormstrike
{ 8050, debuff = true }, -- Flame Shock
{ 8042 }, -- Earth Shock
},
{ -- Restoration (soloing)
{ 324, buff = true }, -- Lightning Shield
{ 8050, debuff = true }, -- Flame Shock
{ 8042 }, -- Earth Shock
{ 403 }, -- Lightning Bolt
},
},
MAGE = {
default = 3,
{ -- Arcane
{ 6117, buff = MAGE_ARMOR }, -- Mage Armor
{ 7302, buff = MAGE_ARMOR }, -- Ice Armor
{ 168, buff = MAGE_ARMOR }, -- Frost Armor
{ 1459, buff = true }, -- Arcane Intellect
{ 12042, cd = true, self = true, combat = true }, -- Arcane Power
{ 12043, cd = true, self = true, combat = true }, -- Presence of Mind
{ 122, close = true, self = true }, -- Frost Nova
{ 5143 }, -- Arcane Missiles
{ 116 }, -- Frostbolt
},
{ -- Fire
{ 6117, buff = MAGE_ARMOR }, -- Mage Armor
{ 7302, buff = MAGE_ARMOR }, -- Ice Armor
{ 168, buff = MAGE_ARMOR }, -- Frost Armor
{ 1459, buff = true }, -- Arcane Intellect
{ 11366, ooc = true }, -- Pyroblast
{ 11129, cd = true, self = true, combat = true }, -- Combustion
{ 122, close = true, self = true }, -- Frost Nova
{ 2136 }, -- Fire Blast
{ 133 }, -- Fireball
},
{ -- Frost
{ 7302, buff = MAGE_ARMOR }, -- Ice Armor
{ 168, buff = MAGE_ARMOR }, -- Frost Armor
{ 6117, buff = MAGE_ARMOR }, -- Mage Armor
{ 1459, buff = true }, -- Arcane Intellect
{ 11426, buff = true }, -- Ice Barrier
{ 122, close = true, self = true }, -- Frost Nova
{ 2136, moving = true }, -- Fire Blast
{ 116 }, -- Frostbolt
},
},
WARLOCK = {
default = 1,
{ -- Affliction
{ 706, buff = LOCK_ARMOR }, -- Demon Armor
{ 687, buff = LOCK_ARMOR }, -- Demon Skin
{ 1454, mana = 35, minHealth = 60, self = true }, -- Life Tap
{ 980, debuff = true }, -- Curse of Agony
{ 172, debuff = true }, -- Corruption
{ 18265, debuff = true }, -- Siphon Life
{ 348, debuff = true }, -- Immolate
{ 686 }, -- Shadow Bolt
},
{ -- Demonology
{ 706, buff = LOCK_ARMOR }, -- Demon Armor
{ 687, buff = LOCK_ARMOR }, -- Demon Skin
{ 1454, mana = 35, minHealth = 60, self = true }, -- Life Tap
{ 172, debuff = true }, -- Corruption
{ 980, debuff = true }, -- Curse of Agony
{ 348, debuff = true }, -- Immolate
{ 686 }, -- Shadow Bolt
},
{ -- Destruction
{ 706, buff = LOCK_ARMOR }, -- Demon Armor
{ 687, buff = LOCK_ARMOR }, -- Demon Skin
{ 1454, mana = 35, minHealth = 60, self = true }, -- Life Tap
{ 348, debuff = true }, -- Immolate
{ 17962, targetHas = 348 }, -- Conflagrate
{ 17877, exec = 20 }, -- Shadowburn
{ 172, debuff = true }, -- Corruption
{ 686 }, -- Shadow Bolt
},
},
DRUID = {
default = 2,
{ -- Balance
{ 1126, buff = true }, -- Mark of the Wild
{ 467, buff = true }, -- Thorns
{ 24858, buff = true }, -- Moonkin Form
{ 770, debuff = true, any = true }, -- Faerie Fire
{ 5570, debuff = true }, -- Insect Swarm
{ 8921, debuff = true }, -- Moonfire
{ 2912 }, -- Starfire
{ 5176 }, -- Wrath
},
{ -- Feral Combat: what you do depends on the form you're in.
{ 1126, buff = true, form = "none" }, -- Mark of the Wild
{ 467, buff = true, form = "none" }, -- Thorns
{ 8921, debuff = true, form = "none" }, -- Moonfire
{ 5176, form = "none" }, -- Wrath
{ 5217, buff = true, form = "cat" }, -- Tiger's Fury
{ 16857, debuff = true, any = true, form = "cat" }, -- Faerie Fire (Feral)
{ 22568, combo = 5, form = "cat" }, -- Ferocious Bite
{ 1822, debuff = true, form = "cat" }, -- Rake
{ 1082, form = "cat" }, -- Claw
{ 99, debuff = true, any = true, form = "bear" }, -- Demoralizing Roar
{ 16857, debuff = true, any = true, form = "bear" }, -- Faerie Fire (Feral)
{ 6807, power = 15, form = "bear" }, -- Maul
},
{ -- Restoration (soloing)
{ 1126, buff = true }, -- Mark of the Wild
{ 467, buff = true }, -- Thorns
{ 8921, debuff = true }, -- Moonfire
{ 5176 }, -- Wrath
},
},
}
-- Tree names for when the game doesn't give them.
local TREES = {
WARRIOR = { "Arms", "Fury", "Protection" },
PALADIN = { "Holy", "Protection", "Retribution" },
HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
ROGUE = { "Assassination", "Combat", "Subtlety" },
PRIEST = { "Discipline", "Holy", "Shadow" },
SHAMAN = { "Elemental", "Enhancement", "Restoration" },
MAGE = { "Arcane", "Fire", "Frost" },
WARLOCK = { "Affliction", "Demonology", "Destruction" },
DRUID = { "Balance", "Feral Combat", "Restoration" },
}
local WEAKENED_SOUL = 6788

local function spellName(id)
local C = _G.C_Spell
local name = C and C.GetSpellName and C.GetSpellName(id) or (_G.GetSpellInfo and _G.GetSpellInfo(id))
return ns.IsText(name, true) and name or nil
end
local function spellIcon(id)
local C = _G.C_Spell
local icon = C and C.GetSpellTexture and C.GetSpellTexture(id) or (_G.GetSpellTexture and _G.GetSpellTexture(id))
return icon or 134400
end
local function percent(unit, powerType)
local now, top
if powerType then
now, top = _G.UnitPower(unit, powerType), _G.UnitPowerMax(unit, powerType)
else
now, top = _G.UnitHealth(unit), _G.UnitHealthMax(unit)
end
if not (ns.IsNumber(now) and ns.IsNumber(top)) or top <= 0 then
return 100
end
return now / top * 100
end

-- Spells you know: name -> the highest rank's spell ID. Built once and again when spells change.
local ranks, ranksStale
local function known(id)
local name = spellName(id)
if not name then
return nil, nil
end
local book = ns.Spellbook
if book and book.Available() then
if not ranks or ranksStale then
local complete
ranks, complete = book.Ranks()
ranksStale = not complete
end
local list = ranks[name]
if list and #list > 0 then
return list[#list].id, name
end
return nil, name
end
if _G.IsPlayerSpell and ns.IsTrue(_G.IsPlayerSpell(id)) then
return id, name
end
return nil, name
end

-- The spec: class, tree index, tree name, and whether it's the leveling guess (no talents yet).
local function classicTabs()
if not (_G.GetNumTalentTabs and _G.GetTalentTabInfo) then
return nil
end
local tabs = {}
for i = 1, (_G.GetNumTalentTabs() or 0) do
local ok, a, b, c, _, e = pcall(_G.GetTalentTabInfo, i)
if ok then
local name, spent
if type(a) == "string" then
name, spent = a, c
else
name, spent = b, e
end
tabs[#tabs + 1] = { index = i, name = name, spent = ns.IsNumber(spent) and spent or 0 }
end
end
return #tabs > 0 and tabs or nil
end
function internal.Spec()
local _, class = _G.UnitClass("player")
local data = class and internal.DATA[class]
if not data then
return nil
end
local tabs = ns.Talents and ns.Talents.Tabs and ns.Talents.Tabs() or classicTabs()
local index, leveling = tonumber(module.db.spec), false
if not index then
local best, total = nil, 0
for _, tab in ipairs(tabs or {}) do
total = total + (tab.spent or 0)
if not best or tab.spent > best.spent then
best = tab
end
end
if best and total > 0 then
index = best.index
else
index, leveling = data.default, true
end
end
index = data[index] and index or data.default
local tab = tabs and tabs[index]
local name = tab and ns.IsText(tab.name, true) and tab.name or TREES[class][index]
return class, index, name, leveling
end

local function form()
local id = _G.GetShapeshiftFormID and _G.GetShapeshiftFormID()
if id == 1 then
return "cat"
elseif id == 5 or id == 8 then
return "bear"
end
return "none"
end

-- The spell ID of the stance (or form) you're in, or nil.
local function activeStance()
if not (_G.GetNumShapeshiftForms and _G.GetShapeshiftFormInfo) then
return nil
end
local count = _G.GetNumShapeshiftForms()
for i = 1, ns.IsNumber(count) and count or 0 do
local _, active, _, id = _G.GetShapeshiftFormInfo(i)
if ns.IsTrue(active) then
return id
end
end
end
internal.activeStance = activeStance
local function aura(unit, name, filter)
local U = _G.C_UnitAuras
if U and U.GetAuraDataBySpellName then
local data = U.GetAuraDataBySpellName(unit, name, filter)
if data then
return true, data.expirationTime, data.applications
end
return false
end
if _G.AuraUtil and _G.AuraUtil.FindAuraByName then
local found, _, count, _, _, expires = _G.AuraUtil.FindAuraByName(name, unit, filter)
if found then
return true, expires, count
end
end
return false
end
-- None of these auras is on the unit, or the one that is runs out within a global cooldown.
local function missing(unit, ids, filter, now, within)
for _, id in ipairs(ids) do
local name = spellName(id)
if name then
local found, ends = aura(unit, name, filter)
if found and not (ns.IsNumber(ends) and ends > 0 and ends - now < (within or 1.5)) then
return false
end
end
end
return true
end
local function hostileTarget()
return _G.UnitExists("target") and ns.IsTrue(_G.UnitCanAttack("player", "target"))
and not ns.IsTrue(_G.UnitIsDeadOrGhost("target")) or false
end
internal.HostileTarget = hostileTarget
-- A number the game lets addons read, or nil: in combat it can hide power and combo points.
local function readable(value)
return ns.IsNumber(value) and value or nil
end
local function comboPoints()
if _G.GetComboPoints then
return readable(_G.GetComboPoints("player", "target") or 0)
end
return readable(_G.UnitPower("player", 14) or 0)
end
local function selfCast(e)
return e.self or e.buff or e.pet or e.imbue or e.totem or false
end

-- Bloodthirst and Whirlwind are both a global cooldown or more from ready (or not known), so a
-- filler never delays them.
local GATE = { 23881, 1680 }
function internal.Gated(now)
for _, id in ipairs(GATE) do
local castID = known(id)
if castID then
local C = _G.C_Spell
local start, duration
local cd = C and C.GetSpellCooldown and C.GetSpellCooldown(castID)
if type(cd) == "table" then
start, duration = cd.startTime, cd.duration
elseif _G.GetSpellCooldown then
start, duration = _G.GetSpellCooldown(castID)
end
if not (ns.IsNumber(start) and ns.IsNumber(duration)) then
return false
end
if start == 0 or duration <= 1.5 or start + duration - now < 1.5 then
return false
end
end
end
return true
end
-- Whether a step's condition holds now (not whether the spell is ready).
function internal.Met(e, now)
local id = e[1]
if e.below and (readable(_G.UnitLevel("player")) or 1) >= e.below then
return false
end
local inCombat = ns.IsTrue(_G.UnitAffectingCombat("player"))
if e.form and e.form ~= form() then
return false
end
if e.ooc and inCombat or e.combat and not inCombat then
return false
end
if e.stealth and not ns.IsTrue(_G.IsStealthed and _G.IsStealthed()) then
return false
end
if not selfCast(e) and not hostileTarget() then
return false
end
if e.buff and not missing("player", e.buff == true and { id } or e.buff, "HELPFUL", now, e.refresh) then
return false
end
if e.weakened and not missing("player", { WEAKENED_SOUL }, "HARMFUL", now) then
return false
end
if e.debuff then
local filter = e.any and "HARMFUL" or "HARMFUL|PLAYER"
if e.stacks then
local name = spellName(id)
local found, ends, count = aura("target", name or "", filter)
if found and (readable(count) or 0) >= e.stacks and not (ns.IsNumber(ends) and ends > 0 and ends - now < 3) then
return false
end
elseif not missing("target", e.debuff == true and { id } or e.debuff, filter, now) then
return false
end
end
if e.exec and percent("target") >= e.exec then
return false
end
-- A hidden number can't show the step is due, so the step waits.
if e.combo and (comboPoints() or 0) < e.combo then
return false
end
if e.power and (readable(_G.UnitPower("player")) or 0) < e.power then
return false
end
if e.maxPower then
local power = readable(_G.UnitPower("player"))
if not power or power > e.maxPower then
return false
end
end
if e.notExec and percent("target") < e.notExec then
return false
end
-- In the execute phase: at least execPower, and only while Bloodthirst and Whirlwind wait.
if e.execPower and percent("target") < 20 then
local power = readable(_G.UnitPower("player"))
if not power or power < e.execPower or not internal.Gated(now) then
return false
end
end
if e.procAura and not aura("player", spellName(e.procAura) or "", "HELPFUL") then
return false
end
if e.has and not aura("player", spellName(e.has) or "", "HELPFUL") then
return false
end
if e.talent and not ns.IsTrue(_G.IsPlayerSpell and _G.IsPlayerSpell(e.talent)) then
return false
end
if e.inStance and activeStance() ~= e.inStance then
return false
end
if e.gate and not internal.Gated(now) then
return false
end
if e.pet and not (_G.UnitExists("pet") and not ns.IsTrue(_G.UnitIsDeadOrGhost("pet")) and percent("pet") < e.pet) then
return false
end
if e.mana and (percent("player", 0) >= e.mana or percent("player") < (e.minHealth or 0)) then
return false
end
if e.seal and missing("player", SEALS, "HELPFUL", 0) then
return false
end
if e.targetHas then
local name = spellName(e.targetHas)
if not (name and aura("target", name, "HARMFUL|PLAYER")) then
return false
end
end
if e.totem and _G.GetTotemInfo and ns.IsTrue((_G.GetTotemInfo(e.totem))) then
return false
end
if e.imbue and _G.GetWeaponEnchantInfo and ns.IsTrue((_G.GetWeaponEnchantInfo())) then
return false
end
if e.creature then
local kind = _G.UnitCreatureType and _G.UnitCreatureType("target")
if kind ~= "Undead" and kind ~= "Demon" then
return false
end
end
if e.close and not (hostileTarget() and ns.IsTrue(_G.CheckInteractDistance and _G.CheckInteractDistance("target", 3))) then
return false
end
if e.moving and not ((readable(_G.GetUnitSpeed and _G.GetUnitSpeed("player")) or 0) > 0) then
return false
end
return true
end

-- Whether the spell can be cast now: usable, out of power, seconds of cooldown left, in range.
function internal.Ready(id, e, now)
local C = _G.C_Spell
local usable, noPower
if C and C.IsSpellUsable then
usable, noPower = C.IsSpellUsable(id)
elseif _G.IsUsableSpell then
usable, noPower = _G.IsUsableSpell(id)
end
local start, duration
local cd = C and C.GetSpellCooldown and C.GetSpellCooldown(id)
if type(cd) == "table" then
start, duration = cd.startTime, cd.duration
elseif _G.GetSpellCooldown then
start, duration = _G.GetSpellCooldown(id)
end
local left = 0
if ns.IsNumber(start) and ns.IsNumber(duration) and start > 0 and duration > 1.5 then
left = max(0, start + duration - now)
else
start, duration = 0, 0
end
local inRange = true
if not selfCast(e) and _G.UnitExists("target") then
local r = C and C.IsSpellInRange and C.IsSpellInRange(id, "target")
if r == nil and _G.IsSpellInRange then
local name = spellName(id)
r = name and _G.IsSpellInRange(name, "target")
end
inRange = not ns.IsReadable(r) or not (r == false or r == 0)
end
return ns.IsTrue(usable), ns.IsTrue(noPower), left, inRange, start, duration
end

-- Why and when a step is used, as one line.
function internal.Hint(e)
local h = {}
if e.form == "cat" or e.form == "bear" then
h[#h + 1] = format(L.ROTATION_IF_FORM, e.form == "cat" and L.ROTATION_FORM_CAT or L.ROTATION_FORM_BEAR)
elseif e.form == "none" then
h[#h + 1] = L.ROTATION_IF_CASTER
end
if e.stealth then h[#h + 1] = L.ROTATION_IF_STEALTH end
if e.ooc then h[#h + 1] = L.ROTATION_IF_OOC end
if e.buff then h[#h + 1] = L.ROTATION_IF_BUFF end
if e.debuff then
h[#h + 1] = e.stacks and format(L.ROTATION_IF_STACKS, e.stacks) or L.ROTATION_IF_DEBUFF
end
if e.exec then h[#h + 1] = format(L.ROTATION_IF_EXEC, e.exec) end
if e.combo then h[#h + 1] = format(L.ROTATION_IF_COMBO, e.combo) end
if e.power then
local _, token = _G.UnitPowerType("player")
local word = token and _G[token]
h[#h + 1] = format(L.ROTATION_IF_POWER, e.power, ns.IsText(word, true) and word:lower() or "")
end
if e.lit then h[#h + 1] = L.ROTATION_IF_LIT end
if e.cd then h[#h + 1] = L.ROTATION_IF_COOLDOWN end
if e.pet then h[#h + 1] = format(L.ROTATION_IF_PET, e.pet) end
if e.mana then h[#h + 1] = format(L.ROTATION_IF_MANA, e.mana) end
if e.seal then h[#h + 1] = L.ROTATION_IF_SEAL end
if e.targetHas then h[#h + 1] = format(L.ROTATION_IF_TARGET_HAS, spellName(e.targetHas) or "?") end
if e.totem then h[#h + 1] = L.ROTATION_IF_TOTEM end
if e.imbue then h[#h + 1] = L.ROTATION_IF_IMBUE end
if e.creature then h[#h + 1] = L.ROTATION_IF_CREATURE end
if e.close then h[#h + 1] = L.ROTATION_IF_CLOSE end
if e.moving then h[#h + 1] = L.ROTATION_IF_MOVING end
if e.maxPower then h[#h + 1] = format(L.ROTATION_IF_MAX_POWER, e.maxPower) end
if e.notExec then h[#h + 1] = format(L.ROTATION_IF_NOT_EXEC, e.notExec) end
if e.execPower then h[#h + 1] = format(L.ROTATION_IF_EXEC_POWER, e.execPower) end
if e.procAura then h[#h + 1] = L.ROTATION_IF_PROC end
if e.has then h[#h + 1] = format(L.ROTATION_IF_HAS, spellName(e.has) or "?") end
if e.refresh then h[#h + 1] = format(L.ROTATION_IF_REFRESH, e.refresh) end
if e.talent then h[#h + 1] = format(L.ROTATION_IF_TALENT, spellName(e.talent) or "?") end
if e.inStance then h[#h + 1] = format(L.ROTATION_IF_IN_STANCE, spellName(e.inStance) or "?") end
if e.stance then h[#h + 1] = format(L.ROTATION_IF_STANCE, spellName(e.stance) or "?") end
if e.gate then h[#h + 1] = L.ROTATION_IF_GATE end
if e.offgcd then h[#h + 1] = L.ROTATION_IF_OFFGCD end
return concat(h, ", ")
end

-- The rotation for now: { class, index, name, leveling, items = { {e, id, name, icon} },
-- later = { {e, id, name, icon, level} } }. Cached until spells, talents, level or form change.
local base
function internal.Invalidate()
base = nil
ranksStale = true
end
function internal.Base()
if base then
return base
end
local class, index, name, leveling = internal.Spec()
if not class then
return nil
end
local list = internal.DATA[class][index]
local items, later, seen = {}, {}, {}
local level = _G.UnitLevel("player") or 1
local current = form()
for _, e in ipairs(list) do
local castID, spell
if not e.form or e.form == current then
castID, spell = known(e[1])
end
if castID then
items[#items + 1] = { e = e, id = castID, name = spell, icon = spellIcon(castID), hint = internal.Hint(e) }
seen[spell] = true
elseif spell and not seen[spell] then
seen[spell] = true
local learned = ns.Spellbook and ns.Spellbook.LevelLearned(e[1])
learned = learned and learned > 0 and learned or nil
later[#later + 1] = { e = e, id = e[1], name = spell, icon = spellIcon(e[1]), level = learned,
hint = not learned and L.ROTATION_TALENT or learned <= level and L.ROTATION_TRAINER
or format(L.ROTATION_AT_LEVEL, learned) }
end
end
-- Coming later: what you can learn now first, then by level, talents last.
sort(later, function(a, b)
return (a.level or 999) < (b.level or 999)
end)
base = { class = class, index = index, name = name, leveling = leveling, items = items, later = later }
return base
end

-- Checks every step now; returns the base with each item's state and the step to press.
function internal.Evaluate(now)
local b = internal.Base()
if not b then
return nil
end
b.next = nil
for i, item in ipairs(b.items) do
item.met = internal.Met(item.e, now)
item.usable, item.noPower, item.left, item.inRange, item.start, item.duration = internal.Ready(item.id, item.e, now)
-- A step cast from another stance: the game calls it unusable until you're in that stance, so
-- it's ready once the stance can be taken (and you have the rage); the row says stance first.
item.swap = nil
local stance = item.e.stance
if stance and activeStance() ~= stance and known(stance) then
local _, _, stanceLeft = internal.Ready(stance, { self = true }, now)
item.swap = stance
item.usable = not item.noPower and stanceLeft <= 0
end
item.ready = item.met and item.usable and item.left <= 0 and item.inRange
if item.e.offgcd then
item.offReady = item.ready
elseif item.ready and not b.next then
b.next = i
end
end
return b
end

local function title(b)
local name = b.leveling and format(L.ROTATION_LEVELING, b.name) or b.name
return format(L.ROTATION_HEADER, name, _G.UnitLevel("player") or 1)
end

-- The panel.
local frame, rows = nil, {}
local editing = false
local function row(i)
if rows[i] then
return rows[i]
end
local r = CreateFrame("Frame", nil, frame)
r.icon = r:CreateTexture(nil, "ARTWORK")
r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
r.cd = CreateFrame("Cooldown", nil, r, "CooldownFrameTemplate")
r.cd:SetAllPoints(r.icon)
if r.cd.SetHideCountdownNumbers then
r.cd:SetHideCountdownNumbers(true)
end
r.glow = r:CreateTexture(nil, "OVERLAY")
r.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
r.glow:SetBlendMode("ADD")
r.glow:SetVertexColor(1, 0.85, 0.1)
r.glow:SetPoint("CENTER", r.icon)
r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.name:SetJustifyH("LEFT")
r.name:SetWordWrap(false)
r.hint = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
r.hint:SetJustifyH("LEFT")
r.hint:SetWordWrap(false)
r.time = r:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
r:EnableMouse(true)
r:SetScript("OnEnter", function(self)
if not self.item then
return
end
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
if GameTooltip.SetSpellByID then
GameTooltip:SetSpellByID(self.item.id)
else
GameTooltip:SetText(self.item.name)
end
if self.item.hint ~= "" then
GameTooltip:AddLine(self.item.hint, 0.25, 1, 0.25, true)
end
GameTooltip:Show()
end)
r:SetScript("OnLeave", function() GameTooltip:Hide() end)
rows[i] = r
return r
end
local function layout(r, i, size, compact, width)
r:ClearAllPoints()
r.icon:ClearAllPoints()
r.name:ClearAllPoints()
r.hint:ClearAllPoints()
r.time:ClearAllPoints()
r.icon:SetSize(size, size)
r.glow:SetSize(size * 1.85, size * 1.85)
if compact then
r:SetSize(size, size)
r:SetPoint("TOPLEFT", frame, "TOPLEFT", 8 + (i - 1) * (size + 4), -20)
r.icon:SetPoint("TOPLEFT")
r.time:SetPoint("CENTER", r.icon)
r.name:Hide()
r.hint:Hide()
else
r:SetSize(width - 16, size)
r:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -20 - (i - 1) * (size + 4))
r.icon:SetPoint("LEFT")
r.time:SetPoint("CENTER", r.icon)
r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 6, -1)
r.name:SetPoint("RIGHT", r, "RIGHT", 0, 0)
r.hint:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 6, 1)
r.hint:SetPoint("RIGHT", r, "RIGHT", 0, 0)
r.name:Show()
r.hint:Show()
end
end
local function paint(r, item, isNext, isLater)
r.item = item
r.icon:SetTexture(item.swap and spellIcon(item.swap) or item.icon)
r.name:SetText(item.swap and format(L.ROTATION_STANCE_THEN, spellName(item.swap) or "?", item.name) or item.name)
local offReady = not isLater and item.offReady
r.glow:SetShown(isNext or offReady or false)
if offReady and not isNext then
r.glow:SetVertexColor(0.3, 0.7, 1)
else
r.glow:SetVertexColor(1, 0.85, 0.1)
end
if isLater then
r.icon:SetDesaturated(true)
r.icon:SetVertexColor(1, 1, 1)
r:SetAlpha(0.45)
r.name:SetTextColor(0.6, 0.6, 0.6)
r.hint:SetText(item.hint)
r.time:SetText("")
r.cd:Clear()
return
end
r.icon:SetDesaturated(not item.met)
if not item.inRange then
r.icon:SetVertexColor(0.9, 0.3, 0.3)
elseif item.noPower then
r.icon:SetVertexColor(0.4, 0.5, 1)
else
r.icon:SetVertexColor(1, 1, 1)
end
r:SetAlpha((isNext or item.offReady) and 1 or item.met and 0.85 or 0.4)
if isNext then
r.name:SetTextColor(1, 0.82, 0)
else
r.name:SetTextColor(0.9, 0.9, 0.9)
end
local hint = item.hint
if item.met and not item.inRange then
hint = L.ROTATION_OUT_OF_RANGE
elseif item.met and not item.usable and item.left <= 0 then
hint = hint ~= "" and (hint .. " (" .. L.ROTATION_NOT_READY .. ")") or L.ROTATION_NOT_READY
end
r.hint:SetText(hint)
if item.left > 0 then
r.time:SetText(item.left < 10 and format(L.ROTATION_READY_IN, item.left) or format("%d", item.left))
if r.cdStart ~= item.start then
r.cdStart = item.start
r.cd:SetCooldown(item.start, item.duration)
end
else
r.time:SetText("")
if r.cdStart then
r.cdStart = nil
r.cd:Clear()
end
end
end

local function wanted()
if editing then
return true
end
if not module.enabled then
return false
end
local show = module.db.show
if show == "always" then
return true
end
local inCombat = ns.IsTrue(_G.UnitAffectingCombat("player"))
if show == "combat" then
return inCombat
end
return inCombat or hostileTarget()
end

local function draw()
if not frame then
return
end
if not wanted() then
frame:Hide()
return
end
local b = internal.Evaluate(_G.GetTime())
if not b then
frame:Hide()
return
end
local db = module.db
local size, compact = db.size or 22, db.compact
local width = compact and 0 or 240
frame.title:SetText(title(b))
local n = 0
for i, item in ipairs(b.items) do
n = n + 1
local r = row(n)
layout(r, n, size, compact, width)
paint(r, item, b.next == i, false)
r:Show()
end
for i = 1, math.min(#b.later, db.upcoming or 0) do
n = n + 1
local r = row(n)
layout(r, n, size, compact, width)
paint(r, b.later[i], false, true)
r:Show()
end
for i = n + 1, #rows do
rows[i].item = nil
rows[i]:Hide()
end
frame.empty:SetShown(#b.items == 0)
if compact then
frame:SetSize(max(150, 16 + n * (size + 4)), 28 + size + (#b.items == 0 and 14 or 0))
else
frame:SetSize(width, 26 + max(n, 1) * (size + 4) + (#b.items == 0 and 6 or 0))
end
frame:Show()
end
internal.Draw = draw

local function place()
if not frame then
return
end
frame:SetScale((module.db.scale or 100) / 100)
if module.db.x and module.db.y then
ns.EditMode.Place(frame, module.db.x, module.db.y)
else
frame:ClearAllPoints()
frame:SetPoint("CENTER", UIParent, "CENTER", 260, -120)
end
end
local function build()
frame = CreateFrame("Frame", "MyForeverSuiteRotation", UIParent)
frame:SetSize(240, 60)
frame:SetFrameStrata("MEDIUM")
local box = ns.Frames.TooltipBox(frame)
box:SetAllPoints()
box:SetFrameLevel(max(0, frame:GetFrameLevel() - 1))
frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
frame.title:SetPoint("TOPLEFT", 8, -6)
frame.title:SetPoint("TOPRIGHT", -8, -6)
frame.title:SetJustifyH("LEFT")
frame.title:SetWordWrap(false)
frame.empty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
frame.empty:SetPoint("TOPLEFT", 8, -22)
frame.empty:SetText(L.ROTATION_NOTHING)
local elapsed = 0
frame:SetScript("OnUpdate", function(_, delta)
elapsed = elapsed + delta
if elapsed >= 0.1 then
elapsed = 0
draw()
end
end)
frame:Hide()
end

-- /rotation: the rotation in chat.
local function slash()
local b = internal.Evaluate(_G.GetTime())
if not b then
return
end
ns.Print(format(L.ROTATION_CHAT_HEAD, b.leveling and format(L.ROTATION_LEVELING, b.name) or b.name,
_G.UnitLevel("player") or 1))
for i, item in ipairs(b.items) do
ns.Print(format("%d. %s%s", i, item.name, item.hint ~= "" and ("  |cff808080" .. item.hint .. "|r") or ""))
end
for _, item in ipairs(b.later) do
ns.Print(format("|cff808080- %s (%s)|r", item.name, item.hint))
end
if #b.items == 0 then
ns.Print(L.ROTATION_NOTHING)
end
end

local function changed()
internal.Invalidate()
draw()
end
local queue = ns.Frames.Coalesce(changed, 0.3, module)

function module:IsAvailable()
local _, class = _G.UnitClass("player")
return internal.DATA[class] ~= nil
end
function module:OnEnable()
self:On("PLAYER_TARGET_CHANGED", draw)
self:On("PLAYER_REGEN_DISABLED", draw)
self:On("PLAYER_REGEN_ENABLED", draw)
self:On("SPELLS_CHANGED", queue)
self:On("LEARNED_SPELL_IN_SKILL_LINE", queue)
self:On("PLAYER_LEVEL_UP", queue)
self:On("CHARACTER_POINTS_CHANGED", queue)
self:On("PLAYER_TALENT_UPDATE", queue)
self:On("TRAIT_CONFIG_UPDATED", queue)
self:On("UPDATE_SHAPESHIFT_FORM", queue)
self:On("PLAYER_ENTERING_WORLD", queue)
if not frame then
build()
end
place()
ns.EditMode.RegisterModule(module, frame, L.ROTATION_TITLE, place, function(active)
editing = active and true or false
draw()
end)
ns.Slash.Add("MFSROTATION", "/rotation", slash, L.ROTATION_SLASH_HELP)
changed()
end
function module:OnDisable()
ns.Slash.Remove("MFSROTATION", "/rotation")
if frame then
ns.EditMode.Unregister(frame)
frame:Hide()
end
end
function module:OnOptionChanged()
changed()
end
