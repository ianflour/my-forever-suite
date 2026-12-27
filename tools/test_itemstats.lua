-- Checks of LibItemStats: Normalize (game keys to ours, ratings to percent, secret values skipped), Score,
-- Compare, and the Pawn weight string both ways (WeightString -> ParseWeightString round trip).
-- Usage: luajit test_itemstats.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
local secret = {}
issecretvalue = function(v) return v == secret end
securecallfunction = function(fn, ...) return fn(...) end
UnitLevel = function() return 60 end
-- No client rating functions: the seed rates are used (1% per 10 hit rating, 14 crit rating).
GetCombatRatingBonusForCombatRatingValue, GetCombatRating, GetCombatRatingBonus = false, false, false
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_LibItemStats"), "LibItemStats loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end
local S = ns.ItemStats
check(S ~= nil, "ns.ItemStats exists")

-- Normalize
local stats = S.Normalize({
  ITEM_MOD_STRENGTH_SHORT = 10,
  ITEM_MOD_STAMINA_SHORT = 7,
  ITEM_MOD_SPELL_POWER_SHORT = 12,
  ITEM_MOD_HIT_RATING_SHORT = 20,
  ITEM_MOD_AGILITY_SHORT = secret,
  ITEM_MOD_MADE_UP_SHORT = 3,
})
check(stats.STR == 10 and stats.STA == 7, "plain stats copied")
check(stats.SP == 12 and stats.HEAL == 12, "spell power counts as damage and healing")
check(stats.AGI == nil, "secret value skipped")
check(stats.MADE_UP == nil, "unknown key left out")
local unknownListed = false
for _, key in ipairs(S.Unknown()) do if key == "ITEM_MOD_MADE_UP_SHORT" then unknownListed = true end end
check(unknownListed, "unknown key remembered")
if stats.HIT then
  local rates = S.RatingRates()
  check(near(stats.HIT, 20 * rates.HIT), "hit rating turned into percent: " .. tostring(stats.HIT))
end
check(next(S.Normalize(nil)) == nil and next(S.Normalize("x")) == nil, "non-table gives no stats")

-- Score and Compare
local weights = { STR = 2, STA = 1, SP = 0.5, HEAL = 0 }
check(near(S.Score({ STR = 10, STA = 7, SP = 12, HEAL = 12 }, weights), 10 * 2 + 7 + 6), "score sums weighted stats")
check(S.Score({ AGI = 50 }, weights) == 0, "unweighted stats count nothing")
local better, percent = S.Compare(110, 100, 5)
check(better and near(percent, 10), "10% better beats a 5% threshold")
better, percent = S.Compare(103, 100, 5)
check(not better and near(percent, 3), "3% better doesn't")
better, percent = S.Compare(90, 100)
check(not better and near(percent, -10), "worse is negative")
better, percent = S.Compare(5, 0)
check(better and percent == nil, "anything beats an empty slot")
check(not (S.Compare(0, 0)), "nothing doesn't beat nothing")

-- Weight strings
local text = S.WeightString('My "Tank" Set', "WARRIOR", "Protection", { STA = 1.5, DEF = 2, ARMOR = 0.05, HIT = 0 })
check(text:find('^%( Pawn: v1: "My Tank Set": Class=Warrior, Spec=Protection, ') ~= nil, "header: " .. text)
check(not text:find("HitRating", 1, true), "zero weights left out")
local parsed, name, unknown = S.ParseWeightString(text)
check(parsed and name == "My Tank Set", "parses its own string")
check(parsed and near(parsed.STA, 1.5) and near(parsed.DEF, 2) and near(parsed.ARMOR, 0.05), "round trip keeps the weights")
check(parsed and parsed.HIT == nil and #unknown == 0, "nothing extra, nothing unknown")
local full = {}
for i, key in ipairs(S.ORDER) do full[key] = i / 4 end
local back = S.ParseWeightString(S.WeightString("All", "MAGE", "", full))
local same = back ~= nil
for key, value in pairs(full) do if not (back and near(back[key], value)) then same = false end end
check(same, "every stat survives the round trip")
local w2, n2, u2 = S.ParseWeightString('( Pawn: v1: "Other": Class=Mage, SpellDamage=1.2, MadeUp=3, Hit=0.5 )')
check(w2 and n2 == "Other" and near(w2.SP, 1.2) and near(w2.HIT, 0.5), "Pawn aliases read")
check(u2 and u2[1] == "MadeUp", "unknown names listed")
local bad, why = S.ParseWeightString("not a pawn string")
check(bad == nil and why == "format", "garbage refused")
check(S.ParseWeightString(nil) == nil, "nil refused")
check(S.ParseWeightString('( Pawn: v1: "x": )') == nil, "empty body refused")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
