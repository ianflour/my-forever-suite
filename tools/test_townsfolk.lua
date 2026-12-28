-- Checks of Townsfolk's index: service NPCs and mailboxes from QuestieDB filed by map (three slots a spot),
-- class and profession trainers and vendors told apart by title, instance spawns and unknown maps skipped.
-- Usage: luajit test_townsfolk.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
debugprofilestop = function() return 0 end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
-- The index runs in timer steps: keep the step to call it by hand.
local pending
ns.Frames.Timer = function()
  return { Start = function(_, _, fn) pending = fn end, Cancel = function() pending = nil end }
end
assert(H.loadAddon(addons, "MyForeverSuite_Townsfolk"), "Townsfolk loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.Townsfolk
local I = M.internal

-- A small QuestieDB: flags 1 innkeeper, 2 trainer, 4 vendor, 8 repair.
local FLAGS = { INNKEEPER = 1, TRAINER = 2, VENDOR = 4, REPAIR = 8 }
local ELWYNN, GOLDSHIRE_AREA, STORMWIND_AREA, STORMWIND = 1429, 12, 1519, 1453
local npcs = {
  [1] = { name = "Innkeeper Farley", subName = "Innkeeper", flags = 1 + 4, friendly = "A",
    spawns = { [GOLDSHIRE_AREA] = { { 43.8, 65.8 } } } },
  [2] = { name = "Lyria Du Lac", subName = "Warrior Trainer", flags = 2, friendly = "A",
    spawns = { [GOLDSHIRE_AREA] = { { 41.1, 65.9 } }, [STORMWIND_AREA] = { { 78, 45 }, { 79, 46 } } } },
  [3] = { name = "Lee Brown", subName = "Fishing Trainer", flags = 2, friendly = "AH",
    spawns = { [GOLDSHIRE_AREA] = { { 47.6, 62.1 } } } },
  [4] = { name = "Andrew Krighton", subName = "Armor & Shield Merchant", flags = 4 + 8, friendly = "A",
    spawns = { [GOLDSHIRE_AREA] = { { 41.7, 65.5 } } } },
  [5] = { name = "Deep Dweller", subName = "Innkeeper", flags = 1, spawns = { [GOLDSHIRE_AREA] = { { -1, -1 } } } },
  [6] = { name = "Lost Banker", subName = "Innkeeper", flags = 1, spawns = { [999] = { { 50, 50 } } } },
  [7] = { name = "Wolf", subName = "", flags = 0, spawns = { [GOLDSHIRE_AREA] = { { 50, 50 } } } },
  [8] = { name = "Innkeeper Allison", subName = "Innkeeper", flags = 1, friendly = "A",
    spawns = { [STORMWIND_AREA] = { { 52.6, 65.7 } } } },
}
local objects = {
  [100] = { name = "Mailbox", spawns = { [GOLDSHIRE_AREA] = { { 42, 64 } } } },
  [101] = { name = "Barrel", spawns = { [GOLDSHIRE_AREA] = { { 42, 64 } } } },
}
local Q = ns.QuestieDB
local full = 0
Q.NpcFlag = function(name) return FLAGS[name] end
Q.NpcFlags = function(id) return npcs[id] and npcs[id].flags or 0 end
Q.HasFlag = function(mask, flag) return type(flag) == "number" and bit.band(mask, flag) ~= 0 end
Q.UiMapID = function(area) return (area == GOLDSHIRE_AREA and ELWYNN) or (area == STORMWIND_AREA and STORMWIND) or nil end
Q.Ids = function(kind)
  local list = {}
  for id in pairs(kind == "Npc" and npcs or objects) do list[#list + 1] = id end
  table.sort(list)
  return list
end
local FIELD = { name = "name", subName = "subName", friendlyToFaction = "friendly", spawns = "spawns" }
Q.Field = function(kind, id, field)
  local row = (kind == "Npc" and npcs or objects)[id]
  return row and row[FIELD[field]]
end
Q.English = Q.Field
Q.Npc = function() full = full + 1 end
Q.Object = Q.Npc
M.enabled = true
I.Changed = function() end

I.Build()
local steps = 0
while pending and steps < 100 do
  local fn = pending
  pending = nil
  fn()
  steps = steps + 1
end
check(I.ready, "the index finishes")
check(full == 0, "no whole NPCs or objects read")
local function at(map)
  local list, out = I.byMap[map] or {}, {}
  check(#list % 3 == 0, "three slots a spot on map " .. map)
  for i = 1, #list, 3 do
    out[#out + 1] = { entry = list[i], x = list[i + 1], y = list[i + 2] }
  end
  return out
end
local elwynn, stormwind = at(ELWYNN), at(STORMWIND)
local byName = {}
for _, spot in ipairs(elwynn) do byName[spot.entry[2]] = spot end
check(#elwynn == 5, "five spots in Elwynn (inn, trainer, fishing, merchant, mailbox): " .. #elwynn)
check(#stormwind == 3, "three in Stormwind (two trainer spawns, an inn): " .. #stormwind)
local inn = byName["Innkeeper Farley"]
check(inn and inn.entry[1].innkeeper and math.abs(inn.x - 0.438) < 1e-9 and math.abs(inn.y - 0.658) < 1e-9,
  "innkeeper at 0-1 coordinates")
check(inn and inn.entry[3] == "Innkeeper" and inn.entry[4] == "A", "title and side kept")
local trainer = byName["Lyria Du Lac"]
check(trainer and trainer.entry[1].class and trainer.entry[5] == "WARRIOR", "warrior trainer")
check(trainer and stormwind[1].entry == trainer.entry, "one entry shared by an NPC's spawns")
local fishing = byName["Lee Brown"]
check(fishing and fishing.entry[1].profession and fishing.entry[6] == 356, "fishing trainer by title")
local merchant = byName["Andrew Krighton"]
check(merchant and merchant.entry[1].repair and not merchant.entry[1].food, "repair vendor")
check(not byName["Deep Dweller"] and not byName["Lost Banker"] and not byName.Wolf,
  "instance spawns, unknown maps and plain mobs skipped")
local mail = byName.Mailbox
check(mail and mail.entry[7] and mail.entry[1].mailbox, "mailbox object")
local innSW
for _, spot in ipairs(stormwind) do if spot.entry[2] == "Innkeeper Allison" then innSW = spot end end
check(innSW and innSW.entry[1] == inn.entry[1], "NPCs with the same services share a kinds table")
I.Reset()
check(not I.ready and next(I.byMap) == nil, "reset empties the index")

print(("%d checks, %d failing"):format(checks, fails))
if fails > 0 then print("FAILURES") os.exit(1) end
print("ALL PASSED")
