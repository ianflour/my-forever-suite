-- Checks of Rotation: spec from talents (and the leveling guess), only known spells listed, the
-- highest rank used, conditions (buff, debuff, execute, rage, combo points, druid forms), the step
-- to press, and spells still to come.
-- Usage: luajit test_rotation.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
-- Stands in for a number the game hides from addons in combat: comparing it raises an error, as in game.
SECRET = setmetatable({}, { __lt = function() error("compared a secret value") end, __le = function() error("compared a secret value") end })
issecretvalue = function(value) return value == SECRET end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local now = 100
GetTime = function() return now end
local class = "WARRIOR"
UnitClass = function() return "x", class end
local level = 30
UnitLevel = function() return level end
local inCombat = false
UnitAffectingCombat = function() return inCombat end
local target = { exists = true, hp = 100 }
UnitExists = function(u) if u == "target" then return target.exists end return u == "player" end
UnitCanAttack = function() return true end
UnitIsDeadOrGhost = function() return false end
UnitHealth = function(u) return u == "target" and target.hp or 100 end
UnitHealthMax = function() return 100 end
local power = 0
UnitPower = function(_, kind) if kind == 0 then return 100 end return power end
UnitPowerMax = function() return 100 end
UnitPowerType = function() return 1, "RAGE" end
RAGE = "Rage"
local combo = 0
GetComboPoints = function() return combo end
local formID = nil
GetShapeshiftFormID = function() return formID end
IsStealthed = function() return false end
CheckInteractDistance = function() return true end
GetUnitSpeed = function() return 0 end
UnitCreatureType = function() return "Beast" end
local NAMES = {
  [100] = "Charge", [6673] = "Battle Shout", [5308] = "Execute", [12294] = "Mortal Strike", [7384] = "Overpower",
  [772] = "Rend", [1680] = "Whirlwind", [78] = "Heroic Strike", [23881] = "Bloodthirst", [6572] = "Revenge",
  [23922] = "Shield Slam", [7386] = "Sunder Armor", [1160] = "Demoralizing Shout", [6343] = "Thunder Clap", [2565] = "Shield Block",
  [1126] = "Mark of the Wild", [467] = "Thorns", [8921] = "Moonfire", [5176] = "Wrath", [5217] = "Tiger's Fury",
  [16857] = "Faerie Fire (Feral)", [22568] = "Ferocious Bite", [1822] = "Rake", [1082] = "Claw", [99] = "Demoralizing Roar",
  [6807] = "Maul",
}
local LEARN = { [12294] = 0, [5308] = 24, [1680] = 36, [7384] = 12 }
local auras = { player = {}, target = {} }
local usable = {}
C_Spell = {
  GetSpellName = function(id) return NAMES[id] or (id > 90000 and "Rank Spell") end,
  GetSpellTexture = function() return 1 end,
  IsSpellUsable = function(id) return usable[id] ~= false, false end,
  GetSpellCooldown = function() return { startTime = 0, duration = 0 } end,
  IsSpellInRange = function() return true end,
  GetSpellLevelLearned = function(id) return LEARN[id] end,
}
C_UnitAuras = { GetAuraDataBySpellName = function(unit, name) return auras[unit] and auras[unit][name] end }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local tabs = { { index = 1, name = "Arms", spent = 21 }, { index = 2, name = "Fury", spent = 5 }, { index = 3, name = "Protection", spent = 0 } }
ns.Talents.Tabs = function() return tabs end
-- Known spells: name -> ranks (Rend has two ranks: the higher one, 6547, is used).
local book = {}
local function learn(...) for _, n in ipairs({ ... }) do book[n] = { { id = 1, rank = 1 } } end end
ns.Spellbook.Available = function() return true end
ns.Spellbook.Ranks = function()
  local out = {}
  for name, list in pairs(book) do
    local ids = {}
    for id, n in pairs(NAMES) do if n == name then ids[1] = { id = id, rank = 1 } end end
    out[name] = ids
  end
  if out.Rend then out.Rend[2] = { id = 6547, rank = 2 } end
  return out, true
end
assert(H.loadAddon(addons, "MyForeverSuite_Rotation"), "load")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.Rotation
check(M ~= nil, "module registered")
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
local function names(b) local out = {} for _, it in ipairs(b.items) do out[#out + 1] = it.name end return table.concat(out, ",") end
local function nextName(b) return b.next and b.items[b.next].name or "none" end

learn("Charge", "Battle Shout", "Mortal Strike", "Rend", "Heroic Strike", "Overpower")
I.Invalidate()
local b = I.Evaluate(now)
check(b.name == "Arms" and not b.leveling, "spec: Arms from the talents")
check(names(b) == "Charge,Battle Shout,Mortal Strike,Overpower,Rend,Heroic Strike", "only known spells, in order: " .. names(b))
local rend
for _, it in ipairs(b.items) do if it.name == "Rend" then rend = it end end
check(rend and rend.id == 6547, "highest rank of Rend used")
check(nextName(b) == "Charge", "out of combat: Charge to open")
inCombat = true
b = I.Evaluate(now)
check(nextName(b) == "Battle Shout", "in combat, no shout: Battle Shout")
auras.player["Battle Shout"] = { expirationTime = now + 100 }
b = I.Evaluate(now)
check(nextName(b) == "Mortal Strike", "shout up: Mortal Strike")
auras.player["Battle Shout"] = { expirationTime = now + 1 }
b = I.Evaluate(now)
check(nextName(b) == "Battle Shout", "shout running out: Battle Shout again")
auras.player["Battle Shout"] = { expirationTime = now + 100 }
usable[12294] = false
usable[7384] = false
b = I.Evaluate(now)
check(nextName(b) == "Rend", "Mortal Strike not usable, Overpower not lit: Rend")
auras.target["Rend"] = { expirationTime = now + 10 }
b = I.Evaluate(now)
check(nextName(b) == "none", "Rend on, rage 0: nothing to press")
power = 60
b = I.Evaluate(now)
check(nextName(b) == "Heroic Strike", "60 rage: Heroic Strike")
-- Still to come: Execute (24, at the trainer), Whirlwind (36), the rest without a level.
check(b.later[1].name == "Execute" and b.later[1].hint == "at your trainer now", "Execute: at your trainer now")
check(b.later[2].name == "Whirlwind" and b.later[2].hint:find("36"), "Whirlwind: level 36")
-- Execute once learned: only under 20%.
learn("Execute")
I.Invalidate()
b = I.Evaluate(now)
check(nextName(b) == "Heroic Strike", "target at 100%: no Execute")
target.hp = 15
b = I.Evaluate(now)
check(nextName(b) == "Execute", "target at 15%: Execute")
-- No talents: the leveling spec.
tabs = { { index = 1, name = "Arms", spent = 0 }, { index = 2, name = "Fury", spent = 0 }, { index = 3, name = "Protection", spent = 0 } }
I.Invalidate()
b = I.Evaluate(now)
check(b.leveling and b.index == 1, "no talents: Arms, leveling")
-- Forced spec.
db.spec = "3"
I.Invalidate()
b = I.Evaluate(now)
check(b.index == 3 and b.name == "Protection", "chosen spec: Protection")
db.spec = "auto"
-- Fury (Method's WoW Forever order): Rend only while leveling, Heroic Strike above 60 Rage.
db.spec = "2"
auras.target["Rend"] = nil
target.hp = 100
power = 55
I.Invalidate()
b = I.Evaluate(now)
check(b.name == "Fury" and nextName(b) == "Rend", "Fury at level 30: Rend while leveling")
level = 40
b = I.Evaluate(now)
check(nextName(b) == "none", "Fury at level 40, 55 Rage: no Rend, no Heroic Strike yet")
power = 61
b = I.Evaluate(now)
check(nextName(b) == "Heroic Strike", "Fury above 60 Rage: Heroic Strike")
power = SECRET
local ok, err = pcall(I.Evaluate, now)
check(ok, "hidden Rage doesn't raise an error: " .. tostring(err))
check(ok and nextName(err) ~= "Heroic Strike", "hidden Rage: no Heroic Strike")
power = 61
level = 30
db.spec = "auto"
-- Druid: what shows depends on the form.
class = "DRUID"
tabs = { { index = 1, name = "Balance", spent = 0 }, { index = 2, name = "Feral Combat", spent = 11 }, { index = 3, name = "Restoration", spent = 0 } }
book = {}
learn("Mark of the Wild", "Moonfire", "Wrath", "Claw", "Rake", "Maul", "Demoralizing Roar", "Ferocious Bite")
target.hp = 100
power = 50
I.Invalidate()
b = I.Evaluate(now)
check(nextName(b) == "Mark of the Wild", "caster form: Mark of the Wild first")
auras.player["Mark of the Wild"] = { expirationTime = 0 }
b = I.Evaluate(now)
check(nextName(b) == "Moonfire", "caster form: Moonfire")
formID = 1
I.Invalidate()
b = I.Evaluate(now)
check(nextName(b) == "Rake", "cat form, 0 combo points: Rake")
auras.target["Rake"] = { expirationTime = now + 9 }
b = I.Evaluate(now)
check(nextName(b) == "Claw", "Rake on: Claw")
combo = 5
b = I.Evaluate(now)
check(nextName(b) == "Ferocious Bite", "5 combo points: Ferocious Bite")
combo = SECRET
local okCombo, bc = pcall(I.Evaluate, now)
check(okCombo and nextName(bc) ~= "Ferocious Bite", "hidden combo points: no error, no finisher")
combo = 5
formID = 5
I.Invalidate()
b = I.Evaluate(now)
check(names(b) == "Demoralizing Roar,Maul", "bear form: only bear steps: " .. names(b))
-- A class without data: not available.
class = "DEATHKNIGHT"
check(not M:IsAvailable(), "no rotation for other classes")
for _, e in ipairs(H.errors) do print("ERROR " .. e) end
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
