local _, suite = ...
local ns = suite.BetterStats
local format, floor, max, min = string.format, math.floor, math.max, math.min
local HIGHLIGHT_CODE = HIGHLIGHT_FONT_COLOR_CODE or "|cffffffff"
local CLOSE = FONT_COLOR_CODE_CLOSE or "|r"
local GREEN_CODE = "|cff20ff20"
local RED_CODE = "|cffff2020"
local GREY_CODE = "|cff808080"
local SKILL_PER_LEVEL = 5
local RAID_BOSS_LEVEL = 63
local SKULL = " / |TInterface\\TargetingFrame\\UI-TargetingFrame-Skull:0|t"
local HIT_CAP_BOSS = { melee = 8, dualWield = 27, ranged = 8, spell = 17 }
local function Text(globalName, fallback)
local text = _G[globalName]
return type(text) == "string" and text or fallback
end
local function Title(label, valueText)
return HIGHLIGHT_CODE .. label .. " " .. valueText .. CLOSE
end
local function Number(value)
if type(value) ~= "number" then return ns.NONE end
if BreakUpLargeNumbers then return BreakUpLargeNumbers(floor(value + 0.5)) end
return tostring(floor(value + 0.5))
end
local function PlayerLevel()
return ns.Call(UnitLevel, "player") or 1
end
local function ClampPercent(value)
return max(0, min(100, value))
end
local function SignedPercent(value)
if value == 0 then value = 0 end
return (value > 0 and "+" or "") .. format("%.2f%%", value)
end
local function Row(label, valueText, tipTitle, tipLines)
return { labelText = label, valueText = valueText, tipTitle = tipTitle, tipLines = tipLines or {} }
end
local function BlizzardRow(name)
if PAPERDOLL_STATINFO and PAPERDOLL_STATINFO[name] then
return { name = name, unit = "player" }
end
end
local function Add(rows, row)
if row then table.insert(rows, row) end
end
local function UsesMana()
local manaType = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
local maxMana = ns.Call(UnitPowerMax, "player", manaType)
return type(maxMana) == "number" and maxMana > 0
end
local function PlayerClass()
local _, class = ns.Call(UnitClass, "player")
return class
end
local UNARMED_SKILL = 162
local FERAL_SKILL = 3014
local WEAPON_SUBCLASS_TO_SKILL = {}
do
local W = Enum and Enum.ItemWeaponSubclass
if W then
local map = {
{ W.Sword1H, 43 }, { W.Axe1H, 44 }, { W.Bows, 45 }, { W.Guns, 46 }, { W.Mace1H, 54 },
{ W.Sword2H, 55 }, { W.Staff, 136 }, { W.Mace2H, 160 }, { W.Axe2H, 172 }, { W.Dagger, 173 },
{ W.Thrown, 176 }, { W.Crossbow, 226 }, { W.Wand, 228 }, { W.Polearm, 229 }, { W.Unarmed, 162 },
}
for _, pair in ipairs(map) do
if pair[1] then WEAPON_SUBCLASS_TO_SKILL[pair[1]] = pair[2] end
end
end
end
local SLOT_MAINHAND = tonumber(INVSLOT_MAINHAND) or 16
local SLOT_OFFHAND = tonumber(INVSLOT_OFFHAND) or 17
local SLOT_RANGED = tonumber(INVSLOT_RANGED) or 18
local function WeaponInSlot(slot)
local itemID = ns.Call(GetInventoryItemID, "player", slot)
if not itemID or not (C_Item and C_Item.GetItemInfoInstant) then return nil end
local _, _, _, _, _, classID, subclassID = ns.Call(C_Item.GetItemInfoInstant, itemID)
local weaponClass = Enum and Enum.ItemClass and Enum.ItemClass.Weapon or 2
if classID ~= weaponClass then return nil end
return subclassID
end
local function HasRangedWeapon()
return WeaponInSlot(SLOT_RANGED) ~= nil
end
local function WeaponSkillID(slot)
if slot == SLOT_MAINHAND and PlayerClass() == "DRUID" and (ns.Call(GetShapeshiftForm) or 0) ~= 0 then
return FERAL_SKILL
end
local itemID = ns.Call(GetInventoryItemID, "player", slot)
if not itemID then
return slot == SLOT_MAINHAND and UNARMED_SKILL or nil
end
local subclassID = WeaponInSlot(slot)
return subclassID and WEAPON_SUBCLASS_TO_SKILL[subclassID]
end
local function SkillInfo(skillID)
if not (skillID and C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID) then return nil end
local info = ns.Call(C_SkillInfo.GetSkillLineInfoByID, skillID)
if type(info) ~= "table" or type(info.rank) ~= "number" or type(info.maxRank) ~= "number" or info.maxRank <= 0 then
return nil
end
return info
end
local function SkillAdjustment(targetLevel, weaponSkill)
return (targetLevel * SKILL_PER_LEVEL - weaponSkill) * -0.04
end
local function GlancingAgainst(targetLevel, weaponSkill)
if not (GetGlancingBlowChance and GetGlancingBlowPenalty) then return nil end
local defense = targetLevel * SKILL_PER_LEVEL
local chance = ns.Call(GetGlancingBlowChance, weaponSkill, defense)
local penalty = ns.Call(GetGlancingBlowPenalty, weaponSkill, defense)
if type(chance) ~= "number" or type(penalty) ~= "number" then return nil end
return chance * 100, penalty * 100
end
local function WeaponSkillRow(slot, handLabel, isRanged)
local info = SkillInfo(WeaponSkillID(slot))
if not info then return nil end
local modifier = info.modifier or 0
local valueText = modifier == 0 and (info.rank .. "/" .. info.maxRank)
or (info.rank .. " (" .. modifier .. ")/" .. info.maxRank)
local weaponSkill = info.rank + modifier
local level = PlayerLevel()
local same = SkillAdjustment(level, weaponSkill)
local boss = SkillAdjustment(RAID_BOSS_LEVEL, weaponSkill)
local lines = {
handLabel,
" ",
Text("WEAPON_SKILL_DETAIL_SAME_LEVEL_HEADER", "Equal-Level Enemy"),
}
local sameFormat = isRanged and Text("WEAPON_SKILL_DETAIL_SAME_LEVEL_RANGED", "Hit: %s\nCrit: %s")
or Text("WEAPON_SKILL_DETAIL_SAME_LEVEL", "Hit, and not dodged or parried: %s\nCrit: %s")
table.insert(lines, format(sameFormat, SignedPercent(same), SignedPercent(same)))
table.insert(lines, " ")
table.insert(lines, Text("WEAPON_SKILL_DETAIL_BOSS_HEADER", "Against Raid Bosses"))
if isRanged then
table.insert(lines, format(Text("WEAPON_SKILL_DETAIL_BOSS_RANGED", "Hit: %s\nCrit: %s"),
SignedPercent(boss), SignedPercent(boss)))
else
local chance, penalty = GlancingAgainst(RAID_BOSS_LEVEL, weaponSkill)
local bossFormat = Text("WEAPON_SKILL_DETAIL_BOSS", nil)
if bossFormat and chance then
table.insert(lines, format(bossFormat, SignedPercent(boss), SignedPercent(boss),
format("%.0f%%", chance), format("%.0f%%", penalty)))
else
table.insert(lines, format("Hit and crit: %s", SignedPercent(boss)))
end
end
return Row(info.name or Text("SKILL", "Skill"), valueText, Title(info.name or "", valueText), lines)
end
local HIT_SOURCES = {
melee  = { rating = "CR_HIT_MELEE",  modifier = GetHitModifier,       label = "MELEE",  tip = "CR_HIT_MELEE_TOOLTIP" },
ranged = { rating = "CR_HIT_RANGED", modifier = GetRangedHitModifier, label = "RANGED", tip = "CR_HIT_RANGED_TOOLTIP" },
spell  = { rating = "CR_HIT_SPELL",  modifier = GetSpellHitModifier,  label = "STAT_CATEGORY_SPELL", tip = "CR_HIT_SPELL_TOOLTIP" },
}
local function CapLine(name, cap, hit)
local needed = cap - hit
if needed > 0.005 then
return RED_CODE .. format("%s: %.2f%% more hit to never miss", name, needed) .. CLOSE
end
return GREEN_CODE .. format("%s: hit capped", name) .. CLOSE
end
local function HitRow(kind)
local source = HIT_SOURCES[kind]
local ratingIndex = _G[source.rating]
local fromRating = ratingIndex and ns.Call(GetCombatRatingBonus, ratingIndex) or 0
local fromOther = ns.Call(source.modifier)
if type(fromOther) ~= "number" then
return Row(Text("STAT_HIT_CHANCE", "Hit Chance"), ns.NONE, nil)
end
fromRating = type(fromRating) == "number" and fromRating or 0
local hit = fromRating + fromOther
local name = Text(source.label, kind) .. " " .. Text("STAT_HIT_CHANCE", "Hit Chance")
local lines = {
format(Text(source.tip, "Hit chance: %.2f%%"), hit),
{ "From hit rating", format("%.2f%%", fromRating) },
{ "From talents, gear and buffs", format("%.2f%%", fromOther) },
}
local dualWield = kind == "melee" and ns.Call(IsDualWielding)
if dualWield then
local offhand = fromRating + (ns.Call(GetOffhandHitModifier) or fromOther)
table.insert(lines, format(Text("CR_HIT_OFFHAND_TOOLTIP", "Off hand hit chance: %.2f%%"), offhand))
end
table.insert(lines, " ")
local cap = HIT_CAP_BOSS[kind]
table.insert(lines, CapLine("Raid bosses", cap, hit))
if dualWield then
table.insert(lines, CapLine("Dual wield auto attacks vs. raid bosses", HIT_CAP_BOSS.dualWield, hit))
end
local class = PlayerClass()
local capNote = class and _G["CR_" .. class .. "_HIT_CAP_TOOLTIP"] or _G.CR_DEFAULT_HIT_CAP_TOOLTIP
if type(capNote) == "string" then
local ok, text = pcall(format, capNote, PlayerLevel())
if ok then table.insert(lines, text) end
end
local valueText = ns.Percent(hit)
if ns.db.capColor and cap and hit >= cap - 0.005 then
valueText = GREEN_CODE .. valueText .. CLOSE
end
return Row(Text("STAT_HIT_CHANCE", "Hit Chance"), valueText, Title(name, format("%.2f%%", hit)), lines)
end
local CRIT_SOURCES = {
melee  = { func = GetCritChance,       label = "MELEE",  tip = "STAT_CRIT_MELEE" },
ranged = { func = GetRangedCritChance, label = "RANGED", tip = "STAT_CRIT_RANGED" },
spell  = { func = GetSpellCritChance,  label = "STAT_CATEGORY_SPELL", tip = "STAT_CRIT_SPELL" },
}
local function CritRow(kind)
local source = CRIT_SOURCES[kind]
local crit = ns.Call(source.func)
local label = Text("CRIT_CHANCE", "Crit Chance")
if type(crit) ~= "number" then return Row(label, ns.NONE, nil) end
local lines = { format(Text(source.tip, "Critical strike chance: %.2f%%"), crit) }
if kind ~= "spell" then
table.insert(lines, " ")
table.insert(lines, GREY_CODE .. "Against higher-level enemies your weapon skill changes this. "
.. "See the weapon skill row." .. CLOSE)
end
local name = Text(source.label, kind) .. " " .. label
return Row(label, ns.Percent(crit), Title(name, format("%.2f%%", crit)), lines)
end
local function HasteRow(kind)
local haste, lines
if kind == "melee" then
haste = ns.Call(GetMeleeHaste)
lines = { type(haste) == "number" and format(Text("CR_HASTE_MELEE_TOOLTIP", "Attack speed +%.2f%%"), haste) }
elseif kind == "ranged" then
local base, quiver = ns.Call(GetRangedHaste)
if type(base) == "number" then
quiver = type(quiver) == "number" and quiver or 0
haste = base + quiver
lines = { format(Text("CR_HASTE_RANGED_TOOLTIP", "Ranged attack speed +%.2f%%"), haste) }
if quiver > 0 then
table.insert(lines, { "From your quiver or ammo pouch", format("%.2f%%", quiver) })
end
end
else
haste = ns.Call(UnitSpellHaste, "player")
lines = { type(haste) == "number" and format(Text("CR_HASTE_SPELL_TOOLTIP", "Casting speed +%.2f%%"), haste) }
end
if type(haste) ~= "number" or haste <= 0 then return nil end
local label = Text("STAT_HASTE", "Haste")
local name = Text(HIT_SOURCES[kind].label, kind) .. " " .. label
return Row(label, ns.Percent(haste), Title(name, format("%.2f%%", haste)), lines)
end
local function DpsRow(label, blizzardSetter)
if type(blizzardSetter) ~= "function" then return nil end
return {
labelText = label,
valueText = ns.NONE,
setup = function(frame)
blizzardSetter(frame, "player")
frame.Label:SetText(format(Text("STAT_FORMAT", "%s:"), label))
frame.Value:SetText(frame.dps or ns.NONE)
end,
}
end
local builders = {}
function builders.equipment()
local rows = {}
Add(rows, BlizzardRow("ITEMLEVEL"))
local current, maximum, lowest, broken = 0, 0, nil, false
local damaged = {}
local first = tonumber(INVSLOT_FIRST_EQUIPPED) or 1
local last = tonumber(INVSLOT_LAST_EQUIPPED) or 19
for slot = first, last do
local cur, most = ns.Call(GetInventoryItemDurability, slot)
if type(cur) == "number" and type(most) == "number" and most > 0 then
current, maximum = current + cur, maximum + most
local percent = cur / most * 100
lowest = lowest and min(lowest, percent) or percent
if cur == 0 then broken = true end
if cur < most then table.insert(damaged, { slot = slot, percent = percent }) end
end
end
if maximum > 0 then
local overall = current / maximum * 100
local valueText = format("%d%%", floor(overall + 0.5))
if broken then
valueText = RED_CODE .. valueText .. CLOSE
elseif lowest and lowest <= 25 then
valueText = "|cffffd100" .. valueText .. CLOSE
end
local lines = { "All your equipped items together. Low items turn this yellow, broken items red." }
if #damaged > 0 then
table.insert(lines, " ")
table.sort(damaged, function(a, b) return a.percent < b.percent end)
local repairCost = 0
for _, item in ipairs(damaged) do
local link = ns.Call(GetInventoryItemLink, "player", item.slot) or "?"
table.insert(lines, { link, format("%d%%", floor(item.percent + 0.5)) })
if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
local data = ns.Call(C_TooltipInfo.GetInventoryItem, "player", item.slot)
if type(data) == "table" and type(data.repairCost) == "number" then
repairCost = repairCost + data.repairCost
end
end
end
local coins = _G.C_CurrencyInfo and _G.C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
if repairCost > 0 and coins then
table.insert(lines, " ")
table.insert(lines, { Text("REPAIR_COST", "Repair cost:"), coins(repairCost) })
end
end
local label = Text("DURABILITY", "Durability")
Add(rows, Row(label, valueText, Title(label, format("%d%%", floor(overall + 0.5))), lines))
end
return rows
end
function builders.melee()
local rows = {}
Add(rows, DpsRow(Text("INVTYPE_WEAPONMAINHAND", "Main Hand") .. " " .. Text("STAT_DPS_SHORT", "DPS"),
PaperDollFrame_SetMainhandDamage))
local dualWield = ns.Call(IsDualWielding)
if dualWield then
Add(rows, DpsRow(Text("INVTYPE_WEAPONOFFHAND", "Off Hand") .. " " .. Text("STAT_DPS_SHORT", "DPS"),
PaperDollFrame_SetOffhandDamage))
end
Add(rows, BlizzardRow("ATTACK_ATTACKSPEED"))
Add(rows, HitRow("melee"))
Add(rows, CritRow("melee"))
Add(rows, HasteRow("melee"))
Add(rows, WeaponSkillRow(SLOT_MAINHAND, Text("INVTYPE_WEAPONMAINHAND", "Main Hand"), false))
if dualWield and WeaponSkillID(SLOT_OFFHAND) ~= WeaponSkillID(SLOT_MAINHAND) then
Add(rows, WeaponSkillRow(SLOT_OFFHAND, Text("INVTYPE_WEAPONOFFHAND", "Off Hand"), false))
end
local info = SkillInfo(WeaponSkillID(SLOT_MAINHAND))
if info then
local targetLevel = min(PlayerLevel() + 3, RAID_BOSS_LEVEL)
local chance, penalty = GlancingAgainst(targetLevel, info.rank + (info.modifier or 0))
if chance then
local label = "Glancing Blows"
Add(rows, Row(label, format("%.0f%%", chance), Title(label, format("%.0f%%", chance)), {
format("Against a level %d enemy%s, %.0f%% of your melee auto attacks are glancing blows "
.. "that deal %.0f%% less damage.", targetLevel,
targetLevel == RAID_BOSS_LEVEL and " (a raid boss)" or "", chance, penalty),
" ",
GREY_CODE .. "Your weapon skill changes the damage penalty." .. CLOSE,
}))
end
end
return rows
end
function builders.ranged()
local rows = {}
if not HasRangedWeapon() then return rows end
Add(rows, DpsRow(Text("INVTYPE_RANGED", "Ranged") .. " " .. Text("STAT_DPS_SHORT", "DPS"),
PaperDollFrame_SetRangedDamage))
Add(rows, HitRow("ranged"))
Add(rows, CritRow("ranged"))
Add(rows, HasteRow("ranged"))
Add(rows, WeaponSkillRow(SLOT_RANGED, Text("INVTYPE_RANGED", "Ranged"), true))
return rows
end
function builders.spell()
local rows = {}
if not UsesMana() then return rows end
Add(rows, HitRow("spell"))
Add(rows, CritRow("spell"))
Add(rows, HasteRow("spell"))
local values, lowest, highest = {}, nil, nil
for school = 2, 7 do
local value = ns.Call(GetSpellBonusDamage, school)
if type(value) ~= "number" then return rows end
values[school] = value
lowest = lowest and min(lowest, value) or value
highest = highest and max(highest, value) or value
end
if highest and highest > lowest then
for school = 2, 7 do
local name = Text("DAMAGE_SCHOOL" .. school, "School " .. school)
local row = Row(name, Number(values[school]), Title(name .. " " .. Text("STAT_SPELLDAMAGE", "Spell Damage"),
Number(values[school])), {
format("Increases the damage of your %s spells and effects by up to %s.", name, Number(values[school])),
})
row.texture = "Interface\\PaperDollInfoFrame\\SpellSchoolIcon" .. school
Add(rows, row)
end
end
return rows
end
function builders.regen()
local rows = {}
if UsesMana() then
local notCasting, casting = ns.Call(GetManaRegen)
if type(notCasting) == "number" and type(casting) == "number" then
local perFive = Text("ITEM_MOD_MANA_REGENERATION_SHORT", "Mana Regeneration per 5 sec")
local label = Text("MANA_REGEN", "Mana Regen")
Add(rows, Row(label, Number(floor(notCasting * 5)), Title(label, Number(floor(notCasting * 5))), {
"Mana you regain every 5 seconds while you are not casting.",
" ",
GREY_CODE .. "Five-second rule: after you spend mana, Spirit stops restoring mana for 5 seconds. "
.. "During those seconds you get the While Casting amount instead." .. CLOSE,
}))
Add(rows, Row("While Casting", Number(floor(casting * 5)), Title("While Casting", Number(floor(casting * 5))), {
"Mana you regain every 5 seconds in the 5 seconds after spending mana.",
" ",
GREY_CODE .. "Comes from \"" .. perFive .. "\" on gear and from effects that let regeneration "
.. "continue while casting." .. CLOSE,
}))
end
end
local health, healthInCombat = ns.Call(GetHealthRegen)
if type(health) == "number" then
local label = "Health Regen"
local lines = { "Health you regain every 5 seconds out of combat." }
if type(healthInCombat) == "number" then
table.insert(lines, { "In combat", Number(floor(healthInCombat * 5)) })
end
Add(rows, Row(label, Number(floor(health * 5)), Title(label, Number(floor(health * 5))), lines))
end
local _, powerToken = ns.Call(UnitPowerType, "player")
if powerToken == "ENERGY" then
local regen = ns.Call(GetPowerRegen)
if type(regen) == "number" then
local label = Text("STAT_ENERGY_REGEN", "Energy Regen")
local valueText = format("%.1f", regen)
Add(rows, Row(label, valueText, Title(label, valueText), {
Text("STAT_ENERGY_REGEN_TOOLTIP", "Energy regenerated per second."),
}))
end
end
return rows
end
local function DefenseTable(lines, title, chanceFunc)
local level = PlayerLevel()
table.insert(lines, " ")
table.insert(lines, { Text("STAT_ATTACKER_LEVEL", "Attacker Level"), title })
for offset = 0, 3 do
table.insert(lines, { "      " .. (level + offset) .. (offset == 3 and SKULL or ""),
format("%.1f%%", chanceFunc(offset)) })
end
end
function builders.mitigation()
local rows = {}
local level = PlayerLevel()
local _, armor = ns.Call(UnitArmor, "player")
local getEffectiveness = C_PaperDollInfo and C_PaperDollInfo.GetArmorEffectiveness
if type(armor) == "number" and getEffectiveness then
local function Reduction(offset)
local value = ns.Call(getEffectiveness, armor, level + offset)
return type(value) == "number" and value * 100 or 0
end
local reduction = Reduction(0)
local label = "Armor Reduction"
local lines = { format("Physical damage from a level %d attacker is reduced by %.2f%%.", level, reduction) }
DefenseTable(lines, "Reduction", Reduction)
local againstTarget = C_PaperDollInfo.GetArmorEffectivenessAgainstTarget
and ns.Call(C_PaperDollInfo.GetArmorEffectivenessAgainstTarget, armor)
if type(againstTarget) == "number" then
table.insert(lines, " ")
table.insert(lines, format(Text("STAT_ARMOR_TARGET_TOOLTIP", "%0.2f%% reduction against current target"),
againstTarget * 100))
end
Add(rows, Row(label, ns.Percent(reduction), Title(label, format("%.2f%%", reduction)), lines))
end
local hasShield = C_PaperDollInfo and C_PaperDollInfo.OffhandHasShield and ns.Call(C_PaperDollInfo.OffhandHasShield)
if hasShield then
local blockValue = ns.Call(GetShieldBlock)
if type(blockValue) == "number" then
local label = Text("ITEM_MOD_BLOCK_VALUE_SHORT", "Block Value")
local blockChance = ns.Call(GetBlockChance) or 0
local tip = Text("STAT_BLOCK_VALUE_FLAT_TOOLTIP", nil)
local ok, text = false, nil
if tip then ok, text = pcall(format, tip, blockChance, blockValue) end
Add(rows, Row(label, Number(blockValue), Title(label, Number(blockValue)), {
ok and text or format("A successful block stops %s damage.", Number(blockValue)),
}))
end
end
local baseDefense, defenseModifier = ns.Call(UnitDefenseSkill, "player")
if type(baseDefense) == "number" then
local defense = max(0, baseDefense + (type(defenseModifier) == "number" and defenseModifier or 0))
local function SkillDiff(offset, cappedDefense)
return (level + offset) * SKILL_PER_LEVEL - (cappedDefense or defense)
end
local function Missed(offset) return ClampPercent(5 - SkillDiff(offset) * 0.04) end
local function Critted(offset) return ClampPercent(5 + SkillDiff(offset) * 0.04) end
local function Crushed(offset)
local diff = SkillDiff(offset, min(defense, level * SKILL_PER_LEVEL))
if diff < 15 then return 0 end
return ClampPercent(diff * 2 - 15)
end
local label = "Chance to Be Missed"
local lines = { "How often melee attacks against you miss, before dodge, parry and block. "
.. "More Defense raises it." }
DefenseTable(lines, "Miss", Missed)
Add(rows, Row(label, ns.Percent(Missed(0)), Title(label, format("%.2f%%", Missed(0))), lines))
label = "Chance to Be Crit"
lines = { "How often melee attacks from an enemy 3 levels higher (a raid boss at 60) are critical hits. "
.. "More Defense lowers it.",
GREY_CODE .. "Talents that lower this aren't counted." .. CLOSE }
DefenseTable(lines, "Crit", Critted)
Add(rows, Row(label, ns.Percent(Critted(3)), Title(label, format("%.2f%%", Critted(3))), lines))
label = "Crushing Blows"
lines = { "Enemies 3 or more levels higher can land crushing blows (150% damage). This is the chance "
.. "against an enemy 3 levels higher. Defense above your level's maximum doesn't lower it." }
DefenseTable(lines, "Crush", Crushed)
Add(rows, Row(label, ns.Percent(Crushed(3)), Title(label, format("%.2f%%", Crushed(3))), lines))
end
return rows
end
function builders.bonus()
local rows = {}
local entries = { { "SPEED", GetSpeed }, { "LIFESTEAL", GetLifesteal }, { "AVOIDANCE", GetAvoidance } }
for _, entry in ipairs(entries) do
local value = ns.Call(entry[2])
if type(value) == "number" and value > 0 then Add(rows, BlizzardRow(entry[1])) end
end
return rows
end
function ns.BuildSection(key)
local builder = builders[key]
if not builder then return {} end
local ok, rows = pcall(builder)
return ok and rows or {}
end
