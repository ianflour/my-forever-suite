-- Checks of Range Text: the yards band from item checks and from DBM, melee / weapon range,
-- the texts and the /yards check.
-- Usage: luajit test_rangetext.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
combat = false
InCombatLockdown = function() return combat end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_RangeText"), "RangeText loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.RangeText
local I = M.internal
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
rawset(M, "Print", function() end)

-- A target at some distance; item checks answer like the game (18 yards: friendly only).
local distance, hostile = 20, true
local yardsOf = {}
for _, row in ipairs(M.ITEMS) do yardsOf[row[2]] = row[1] end
DBM = false
C_Item = {
  IsItemInRange = function(item, unit)
    local yards = yardsOf[item]
    if yards == 18 and hostile then return nil end
    return distance <= yards
  end,
  GetItemInfoInstant = function(id) return id, "Weapon", "", "INVTYPE_RANGED", 1, 2, 2 end,
}
local low, high = I.Band("target")
check(low == 13 and high == 23, "20 yards: 13-23 (no 18 check on enemies)")
distance = 5
low, high = I.Band("target")
check(low == 0 and high == 8, "5 yards: within 8")
distance = 500
low, high = I.Band("target")
check(low == 103 and high == nil, "far away: over 103")
C_Item.IsItemInRange = function() return nil end
check(I.Band("target") == nil, "nothing measured: no band")

-- DBM, when loaded, answers instead.
DBM = { GetUnitMinMaxRange = function(_, unit) return 28, 33 end }
low, high = I.Band("target")
check(low == 28 and high == 33, "DBM's band is used")
DBM = { GetUnitMinMaxRange = function() return 48, 48 end }
low, high = I.Band("target")
check(low == 48 and high == nil, "DBM with no upper bound: over 48")
DBM = false

-- Melee and weapon range.
local inMelee, inRanged = true, false
C_Spell = { IsSpellInRange = function(spell) if spell == 6603 then return inMelee end return inRanged end }
GetInventoryItemID = function(_, slot) return slot == 18 and 100 or nil end
UnitClass = function() return "Hunter", "HUNTER" end
check(I.RangedSpell() == 75, "a hunter with a bow shoots with Auto Shot")
UnitClass = function() return "Warrior", "WARRIOR" end
check(I.RangedSpell() == 2480, "a warrior with a bow shoots with Shoot Bow")
check(I.State("target", 0, 8) == "melee", "in melee")
inMelee, inRanged = false, true
check(I.State("target", 13, 23) == "ranged", "in weapon range")
inRanged = false
check(I.State("target", 0, 8) == "close", "too close to shoot")
check(I.State("target", 48, nil) == "out", "out of range")
C_Spell = { IsSpellInRange = function() return nil end }
GetInventoryItemID = function() return nil end
check(I.State("target", 0, 8) == "melee" and I.State("target", 13, 23) == "out", "no spell answer: melee from the yards")

-- Texts and the range check.
check(I.BandText(13, 23) == "13–23 yd" and I.BandText(0, 8) == "within 8 yd" and I.BandText(103, nil) == "over 103 yd", "band texts")
check(I.Inside(0, 8, 10) == true and I.Inside(13, 23, 10) == false and I.Inside(8, 13, 10) == nil, "inside the check, outside, or can't tell")
I.slash("10")
check(db.check == 13, "/yards 10 goes up to the 13-yard check, like DBM")
I.slash("")
check(db.check == 0, "/yards alone turns it off")

print(checks .. " checks, " .. fails .. " failing")
os.exit(fails == 0 and 0 or 1)
