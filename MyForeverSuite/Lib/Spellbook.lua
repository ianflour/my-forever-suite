local _, ns = ...
local pairs, tonumber, sort, strmatch = pairs, tonumber, table.sort, string.match
local C_Spell, C_SpellBook, Enum = C_Spell, C_SpellBook, Enum
local Spellbook = {}
ns.Spellbook = Spellbook
local readable = ns.IsReadable
function Spellbook.Available()
return C_Spell and C_Spell.GetSpellSubtext and C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
and true or false
end
function Spellbook.IsKnown(spellID)
if C_SpellBook and C_SpellBook.IsSpellKnown then
return C_SpellBook.IsSpellKnown(spellID)
end
return false
end
function Spellbook.Rank(spellID)
local text = C_Spell.GetSpellSubtext(spellID)
local rank = ns.IsText(text) and strmatch(text, "%d+")
return rank and tonumber(rank) or nil
end
local function nameAndSubtext(spellID)
local name = C_Spell.GetSpellName(spellID)
local subtext = C_Spell.GetSpellSubtext(spellID)
if not name or subtext == nil then
if C_Spell.RequestLoadSpellData then
C_Spell.RequestLoadSpellData(spellID)
end
return nil
end
return name, subtext
end
function Spellbook.Ranks()
local ranks, complete = {}, true
if not Spellbook.Available() then
return ranks, false
end
local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
if info and not (info.offSpecID and info.offSpecID ~= 0) then
for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
local id = item and readable(item.spellID) and item.spellID
if id and not item.isPassive then
local name, subtext = nameAndSubtext(id)
if not name then
complete = false
elseif readable(name) then
local list = ranks[name] or {}
ranks[name] = list
list[#list + 1] = { id = id, rank = Spellbook.Rank(id) or 0,
subtext = ns.IsText(subtext) and subtext or "" }
end
end
end
end
end
for _, list in pairs(ranks) do
sort(list, function(a, b)
return a.rank < b.rank
end)
end
return ranks, complete
end
function Spellbook.LevelLearned(spellID)
local get = C_Spell and C_Spell.GetSpellLevelLearned
local level = get and get(spellID)
return readable(level) and tonumber(level) or nil
end
-- Locks a module on a character that doesn't know a spell (Disenchant: no Enchanting). Its checkbox
-- shows a padlock and it stays off, but its saved on/off stays for characters that know the spell.
-- Checked after login (the spellbook isn't readable while modules load) and when spells change.
function Spellbook.RequireSpell(module, spellID, lockedText)
local function check()
local known = (IsPlayerSpell and IsPlayerSpell(spellID)) or Spellbook.IsKnown(spellID)
if known and module.locked then
module.locked = nil
module.lockedText = nil
ns.Suspend(module.name, false)
elseif not known and not module.locked then
ns.Suspend(module.name, true)
module.locked = true
module.lockedText = lockedText
else
return
end
if ns.RefreshSetting then
ns.RefreshSetting(module.name)
end
end
ns.On("PLAYER_LOGIN", check)
ns.On("SPELLS_CHANGED", check)
ns.On("SKILL_LINES_CHANGED", check)
end
