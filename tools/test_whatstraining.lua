-- Checks of What's Training: spells sorted into train now / coming up / needs a talent / known,
-- with ranks trained together, ranks replaced by later ones, race and faction, and costs.
-- Usage: luajit test_whatstraining.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local W = { class = "MAGE", race = 1, faction = "Alliance", level = 12, known = {} }
UnitClass = function() return "Mage", W.class end
UnitRace = function() return "Human", "Human", W.race end
UnitFactionGroup = function() return W.faction end
UnitLevel = function() return W.level end
IsPlayerSpell = function(id) return W.known[id] == true end
IsSpellKnown = function(id) return W.known[id] == true end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
-- TrainerData.lua builds only the player's class: load it as mage first and check, then with no class
-- (every class) for the checks that switch classes.
assert(loadfile(addons .. "/MyForeverSuite_WhatsTraining/TrainerData.lua"))(nil, ns)
local onlyMage = ns.TrainerData.MAGE and not ns.TrainerData.PRIEST
UnitClass = function() end
assert(H.loadAddon(addons, "MyForeverSuite_WhatsTraining"))
UnitClass = function() return "Mage", W.class end
ns.Spellbook.IsKnown = function() return false end
local m = ns.modules.WhatsTraining
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(m, "db", db)
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local function has(list, id)
  for _, e in ipairs(list) do if e.id == id then return e end end
end
check(ns.TrainerData and ns.TrainerData.MAGE and #ns.TrainerData.MAGE.spells > 100, "mage data loaded")
local count = 0
for _ in pairs(ns.TrainerData) do count = count + 1 end
check(count == 9, "nine classes: " .. count)
check(onlyMage, "a mage gets only the mage's class data")

-- Level 12 mage knowing Fireball rank 1 (133) only.
W.known = { [133] = true }
local plan = m.Plan(12, 10)
check(has(plan.known, 133) == nil, "starting spells not in the data aren't listed as known")
check(has(plan.now, 143), "Fireball rank 2 (level 6, needs 133 known) trainable now")
check(has(plan.now, 145), "Fireball rank 3 (level 12, needs rank 2) trainable now with rank 2")
check(has(plan.now, 1459), "Arcane Intellect (level 1) trainable now")
local cost = 0
for _, e in ipairs(plan.now) do cost = cost + e.cost end
check(plan.nowCost == cost and cost > 0, "cost of everything trainable now")
local ahead = false
for _, e in ipairs(plan.later) do if e.level > 12 then ahead = true end end
check(ahead, "spells coming up in the levels ahead are listed")
for _, e in ipairs(plan.later) do
  if e.level > 22 then check(false, "nothing past the levels ahead: " .. e.level) end
end
-- Knowing a spell moves it out of "now".
W.known[143] = true
plan = m.Plan(12, 10)
check(not has(plan.now, 143) and has(plan.known, 143), "learned rank is known")
-- Talent spells: needs the talent until it's taken.
plan = m.Plan(60, 0)
local talentEntry = has(plan.talent, 13033)
check(talentEntry, "Ice Barrier rank needs its talent")
W.known[11426] = true
W.known[13032] = true
plan = m.Plan(60, 0)
check(has(plan.now, 13033), "with the talent and the rank before, it's trainable")
-- Race and faction.
W.class, W.race = "PRIEST", 5
m.Reload()
plan = m.Plan(60, 0)
local all = {}
for _, list in pairs({ plan.now, plan.later, plan.talent, plan.known }) do
  for _, e in ipairs(list) do all[e.id] = true end
end
check(all[19261] and not all[19236], "only your own race's priest spells")
-- Ranks that replace the old (druid groups): knowing a later rank counts for earlier.
W.class, W.race = "DRUID", 4
m.Reload()
W.known = { [6787] = true, [768] = true }
plan = m.Plan(60, 0)
check(has(plan.known, 6785) and not has(plan.now, 6785), "an earlier rank counts as known when a later one is")
-- Hunter pet skills: apart from the hunter's own spells, known once a pet trainer showed them.
W.class, W.race, W.known = "HUNTER", 2, {}
m.Reload()
plan = m.Plan(20, 0)
local mainHas4187 = has(plan.now, 4187) or has(plan.later, 4187) or has(plan.known, 4187)
check(not mainHas4187 and has(plan.pet, 4187), "Great Stamina is a pet skill, not a hunter spell")
check(plan.petCost > 0, "pet skills have their own cost")
db.petLearned[4187] = true
plan = m.Plan(20, 0)
check(not has(plan.pet, 4187), "a pet skill seen at the pet trainer is known")
m.onSystem(nil, "You have learned a new ability: |cff71d5ff|Hspell:24545|h[Great Stamina]|h|r.")
check(db.petLearned[24545] == true, "a learned pet skill from chat is noted")
-- Spells from quests: a level 20 tauren druid gets Bear Form's quest in Mulgore's line.
W.class, W.race, W.known = "DRUID", 6, {}
m.Reload()
plan = m.Plan(20, 0)
local q = has(plan.quests, 768)
check(q and q.level == 20 and q.area == 1638, "Cat Form's quest for a tauren: " .. tostring(q and q.area))
W.known = { [768] = true }
plan = m.Plan(20, 0)
check(not has(plan.quests, 768), "a known quest spell isn't listed")
-- Warlock grimoires: by level, known once the pet knows the spell.
W.class, W.race, W.known = "WARLOCK", 1, {}
m.Reload()
plan = m.Plan(14, 0)
local tome
for _, t in ipairs(plan.tomes) do if t.item == 16321 then tome = t end end
check(tome and tome.now and tome.cost == 100 and tome.family == "Imp", "level 4 Imp grimoire listed")
db.petLearned[tome.spell] = true
plan = m.Plan(14, 0)
local still = false
for _, t in ipairs(plan.tomes) do if t.item == 16321 then still = true end end
check(not still, "a grimoire the pet learned is gone")
-- Reputation discount: Honored with a city that trains your class takes 10%.
C_Reputation = { GetFactionDataByID = function(id) return { name = "F" .. id, reaction = id == 72 and 6 or 4 } end }
local pct, where = m.Discount("WARLOCK")
check(pct == 10 and where == "F72", "Honored with Stormwind: 10%")
check(m.Discounted(1000, 10) == 900 and m.Discounted(15, 10) == 14, "discount rounding")
C_Reputation = { GetFactionDataByID = function(id) return { name = "F" .. id, reaction = 5 } end }
check(m.Discount("WARLOCK") == 0, "Friendly: no discount")
-- Professions: trainer recipes by your skill.
ns.Professions.Rank = function(line) if line == 171 then return 20, "Alchemy" end end
local profs = m.RecipePlan()
check(#profs == 1 and profs[1].name == "Alchemy", "only your professions: " .. #profs .. " " .. tostring(profs[1] and profs[1].name) .. " " .. tostring(profs[2] and profs[2].line))
local nowIds = {}
for _, e in ipairs(profs[1].now) do nowIds[e.id] = true end
check(nowIds[2329] and profs[1].nowCost > 0, "Minor Healing Potion (skill 15) learnable at 20")
local laterIds = {}
for _, e in ipairs(profs[1].later) do laterIds[e.id] = true end
check(laterIds[2332] and not nowIds[2332], "skill 40 recipe comes later")
db.recipes[2329] = true
nowIds = {}
for _, e in ipairs(m.RecipePlan()[1].now) do nowIds[e.id] = true end
check(not nowIds[2329], "a known recipe isn't listed")
-- Profession specializations: Armorsmith recipes locked once you're a Weaponsmith; without either,
-- marked as needing the specialization.
ns.Professions.Rank = function(line) if line == 164 then return 230, "Blacksmithing" end end
local function find(prof, id)
  for _, key in ipairs({ "now", "later", "locked" }) do
    for _, e in ipairs(prof[key]) do if e.id == id then return key, e end end
  end
end
local where9954, e9954 = find(m.RecipePlan()[1], 9954)
check(where9954 == "later" and e9954.needsSpec == 9788, "Armorsmith recipe needs the specialization: " .. tostring(where9954))
W.known = { [9787] = true }
local bs = m.RecipePlan()[1]
check(find(bs, 9954) == "locked", "Armorsmith recipe locked for a Weaponsmith")
check(find(bs, 10003) == "now", "Weaponsmith recipe learnable for a Weaponsmith")
check(m.specState(17039) == "needs" and m.specState(9788) == "locked", "weapon masteries need Weaponsmith; rival locked")
W.known = {}
-- Weapon skills: a level 20 human warrior can learn Polearms (level 20, 10 silver) from Woo Ping.
W.class, W.race, W.faction, W.level = "WARRIOR", 1, "Alliance", 20
m.Reload()
plan = m.Plan(20, 0)
local pole = has(plan.weapons, 200)
check(pole and pole.cost == 10000 and pole.now and pole.masters[1] == 11867, "Polearms from Woo Ping")
check(has(plan.weapons, 196) and has(plan.weapons, 196).cost == 1000, "One-Handed Axes for 10 silver")
check(not has(m.Plan(10, 0).weapons, 200), "Polearms not before level 20")
W.known[201] = true
check(not has(m.Plan(20, 0).weapons, 201), "a known weapon skill isn't listed")
W.faction = "Horde"
plan = m.Plan(20, 0)
check(has(plan.weapons, 200).masters[1] == 11870, "Horde learns Polearms from Archibald")
local master = m.Master(11870)
check(master and master.map == 1458 and master.x == 57.3, "Archibald's place in Undercity")
local marked
ns.WorldMap.SetWaypoint = function(map, x, y, text) marked = { map, x, y, text } return true end
m.Print = function() end
check(m.MarkMaster(master) and marked[1] == 1458 and math.abs(marked[2] - 0.573) < 1e-6 and marked[4] == "Archibald",
  "map marker to the weapon master")
W.faction = "Alliance"
-- Prices: PvP rank 3+ adds 10% at your own side's cities; a picked faction; no discount.
C_Reputation = { GetFactionDataByID = function(id) return { name = "F" .. id, reaction = id == 72 and 6 or 4 } end }
check(m.factionPct(72) == 10 and m.factionPct(47) == 0, "Honored Stormwind 10%, Ironforge none")
UnitPVPRank = function() return 7 end
check(m.factionPct(72) == 20 and m.factionPct(47) == 10 and m.factionPct(21) == 0,
  "PvP rank: +10% at own-side cities, not at Booty Bay")
check(m.factionPct(76) == 0, "PvP rank: nothing at the other side's cities")
UnitPVPRank = function() return 0 end
db.priceFaction = 47
check(m.Discount("WARRIOR") == 0, "picked Ironforge: its (no) discount, not Stormwind's")
db.priceFaction = "none"
check(m.Discount("WARRIOR") == 0, "no discount chosen")
db.priceFaction = "auto"
check(m.Discount("WARRIOR") == 10, "best discount")
local choices = m.PriceChoices()
check(choices[1] == "auto" and choices[2] == "none" and #choices == 6, "price choices for a warrior: " .. #choices)
m.NextPrice(1)
check(db.priceFaction == "none", "next price choice")
m.NextPrice(-1)
m.NextPrice(-1)
check(db.priceFaction == choices[#choices], "back wraps around")
db.priceFaction = "auto"
-- Rank comparison: Fireball rank 3 compares with the known rank 2.
W.class, W.race, W.known = "MAGE", 1, { [133] = true, [143] = true }
m.Reload()
C_Spell = { GetSpellName = function(id) return (id == 133 or id == 143 or id == 145) and "Fireball" or ("S" .. id) end }
check(m.knownRankOf({ id = 145 }) == 143, "Fireball rank 3 compares with rank 2: " .. tostring(m.knownRankOf({ id = 145 })))
check(m.knownRankOf({ id = 1459 }) == nil, "nothing to compare without a known rank")
-- Search: lines kept under their header.
local filtered = m.FilterLines({ { header = "A" }, { spell = { id = 145 } }, { spell = { id = 1459 } }, { header = "B" },
  { spell = { id = 1460 } } }, "fire")
check(#filtered == 2 and filtered[1].header == "A" and filtered[2].spell.id == 145, "search keeps matches and their header")
C_Spell = nil
-- Grouped by zone, with weapons, the lines still build.
W.class, W.race, W.known = "WARRIOR", 1, {}
m.Reload()
db.byZone = true
local okZone, zoneLines = pcall(m.classLines, 20)
local cityHeader = false
for _, line in ipairs(okZone and zoneLines or {}) do
  if line.header and line.header:find("Woo Ping", 1, true) then cityHeader = true end
end
check(okZone and cityHeader, "weapon skills grouped under Woo Ping: " .. tostring(zoneLines))
db.byZone = false
-- The window's lines build without errors.
local ok, lines, summary = pcall(m.classLines, 14)
check(ok and type(lines) == "table" and type(summary) == "string", "class lines: " .. tostring(lines))
ok, lines, summary = pcall(m.professionLines)
check(ok and type(lines) == "table" and #lines > 0, "profession lines: " .. tostring(lines))
-- The text says what it costs.
check(#H.errors == 0, table.concat(H.errors, " | "))
print(("%d checks, %d failed"):format(checks, fails))
print(fails == 0 and "ALL PASSED" or "FAILURES")

os.exit(fails == 0 and 0 or 1)
