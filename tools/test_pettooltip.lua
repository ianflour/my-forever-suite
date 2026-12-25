-- Checks of Hunter Pet Tooltip: the npc id from a GUID, reading a beast, the tooltip lines, and the
-- tooltip hook (hunters only unless turned on for every class, never on players or pets).
-- Usage: luajit test_pettooltip.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
-- The tooltip hook, caught so the checks can call it.
local postCall
Enum = Enum or {}
Enum.TooltipDataType = { Unit = 2 }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) if kind == 2 then postCall = fn end end }
local T = { class = "HUNTER", level = 20, mobLevel = 25, guid = "Creature-0-1-2-3-2850-0000ABCDEF", player = false, controlled = false }
UnitClass = function() return "Hunter", T.class end
UnitLevel = function(u) return u == "player" and T.level or T.mobLevel end
UnitGUID = function() return T.guid end
UnitExists = function() return true end
UnitIsPlayer = function() return T.player end
UnitPlayerControlled = function() return T.controlled end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_PetTooltip"), "PetTooltip loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.PetTooltip
local I = M.internal
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)

-- The data: every beast reads, with a family that has bonuses.
local n, bad = 0, 0
for id in pairs(I.D.Beasts) do
  n = n + 1
  local b = I.Beast(id)
  if not (b and b.name ~= "" and b.family ~= "" and b.min and (b.min > 0 or b.boss)) then bad = bad + 1 end
end
check(n > 500 and bad == 0, ("%d beasts read, %d broken"):format(n, bad))

-- The npc id.
check(I.NpcID("Creature-0-1-2-3-2850-0000ABCDEF") == 2850, "npc id from a creature GUID")
check(I.NpcID("Player-1-0ABC") == nil and I.NpcID(nil) == nil, "no npc id for players or nothing")

-- The lines, for a made-up beast.
I.D.Beasts[999999] = "Testy\tSpider\t18\t19\t1.5\tR\tDuskwood\tWeb 1, Bite 3\tRed Tarantula\tOnly at night"
local lines = table.concat(I.Lines(I.Beast(999999), 19, 15, true), "\n")
check(lines:find("Tameable Spider", 1, true) and lines:find("attacks every 1.5", 1, true) and lines:find("rare", 1, true),
  "head line: family, speed, rare")
check(lines:find("Teaches: Web 1, Bite 3", 1, true), "what it teaches")
check(lines:find("Look: Red Tarantula", 1, true) and lines:find("Only at night", 1, true), "look and note")
check(lines:find("Web", 1, true) and lines:find("+7% damage", 1, true), "family ability and bonus")
check(lines:find("you need level 19", 1, true), "too high to tame")
check(not table.concat(I.Lines(I.Beast(999999), 15, 15, false), "\n"):find("damage", 1, true), "family bonuses can be off")

-- The hook.
M:OnEnable()
check(postCall ~= nil, "hooks unit tooltips")
local added = {}
local tip = { GetUnit = function() return "Testy", "mouseover" end, AddLine = function(_, l) added[#added + 1] = l end }
GameTooltip = tip
T.guid = "Creature-0-1-2-3-999999-0000ABCDEF"
postCall(tip)
check(#added >= 3, "adds lines on a hunter")
added = {}
T.class = "MAGE"
postCall(tip)
check(#added == 0, "nothing for other classes")
db.allClasses = true
postCall(tip)
check(#added > 0, "every class when turned on")
added, T.player = {}, true
postCall(tip)
check(#added == 0, "nothing on players")
added, T.player, T.controlled = {}, false, true
postCall(tip)
check(#added == 0, "nothing on pets")
added, T.controlled, T.guid = {}, false, "Creature-0-1-2-3-1-0000ABCDEF"
postCall(tip)
check(#added == 0, "nothing on a creature that isn't tameable")

print(checks .. " checks, " .. fails .. " failing")
os.exit(fails == 0 and 0 or 1)
