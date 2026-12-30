-- Checks of Profession Leveling: skill-up chances, craft costs, and that the plan takes the cheapest
-- recipe per skill point, swapping to one that sells well when selling makes it cheaper.
-- Usage: luajit test_proflevel.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_ProfessionLeveling"), "ProfessionLeveling loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.ProfessionLeveling
local I = M.internal
local F = I.F
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)

-- The data: every crafting profession, recipes with reagents.
for _, line in ipairs(I.LINES) do
  check(I.recipes[line] and #I.recipes[line] > 20, "recipes for line " .. line)
end
local function find(line, spell)
  for _, r in ipairs(I.recipes[line]) do if r[F.SPELL] == spell then return r end end
end
local linen = find(197, 2963)
check(linen and linen[F.ITEM] == 2996 and linen[F.SOURCE] == 0 and linen[F.REAGENTS] == 2589, "Bolt of Linen Cloth: 2 Linen Cloth, with the profession")
local pack = find(197, 3813)
-- Learn level comes from ForeverDB (125 since its 2026.12.27 data, 150 before): only its shape is pinned.
check(pack and pack[F.SOURCE] == 1 and pack[F.LEARN] >= 100 and pack[F.LEARN] <= 150, "Small Silk Pack: trainer, around 125-150")

-- Chances: orange certain, gray none, halfway between yellow and gray half.
check(I.Chance(linen, 10) == 1 and I.Chance(linen, 50) == 0 and math.abs(I.Chance(linen, 37.5) - 0.5) < 1e-9, "skill-up chances")

-- Prices: a fixed auction house; vendor prices from the data.
local auction = {}
ns.Prices.Auction = function(id) return auction[id] end
ns.Prices.Vendor = function() return nil end
auction[2589] = 10 -- Linen Cloth, 10c
local mats, sells, net = I.CraftCost(linen, true)
check(mats == 20 and sells == 0 and net == 20, "a bolt costs 2 Linen Cloth")
auction[2996] = 100
mats, sells, net = I.CraftCost(linen, true)
check(sells == 95 and net == -75, "a bolt that sells: 100c less the 5% cut")
check(select(3, I.CraftCost(linen, false)) == 20, "not selling back: materials only")
auction[2996] = nil

-- The plan from 1: bolts while they're orange, a step for each recipe, crafts counted up.
local plan = I.Plan(197, 1, 25, {}, true, false)
check(#plan.steps >= 1 and plan.steps[1].r[F.SPELL] == 2963 and plan.steps[1].from == 1, "1-25: Bolt of Linen Cloth")
check(plan.reached == 25 and plan.steps[1].crafts >= 24, "one craft per orange skill-up")

-- Swapping to what sells: at 150, Small Silk Pack against the other silk recipes.
for _, r in ipairs(I.recipes[197]) do
  for i = F.REAGENTS, #r, 2 do auction[r[i]] = auction[r[i]] or 50 end
end
local function stepAt(p, skill)
  for _, s in ipairs(p.steps) do if s.from <= skill and skill < s.to then return s end end
end
local noSell = I.Plan(197, 150, 160, {}, false, false)
auction[4245] = 1000000 -- the pack sells for 100g
local sell = I.Plan(197, 150, 160, {}, true, false)
check(stepAt(sell, 150).r[F.SPELL] == 3813, "a pack that sells well is the skill-up at 150")
check(sell.mats + sell.learn - sell.sells < noSell.mats + noSell.learn, "selling makes the route cheaper")

-- Recipes you know count; a pattern only from auction needs that option and a price.
local dropOnly
for _, r in ipairs(I.recipes[197]) do if r[F.SOURCE] == 3 then dropOnly = r break end end
check(dropOnly and I.LearnCost(dropOnly, nil, false) == nil, "an auction pattern is off without the option")
check(I.LearnCost(dropOnly, { [dropOnly[F.SPELL]] = true }, false) == 0, "a recipe you know costs nothing to learn")

-- Speed: a full 1-300 plan asks for each price once, not at every skill point.
local asked, realAuction = 0, ns.Prices.Auction
ns.Prices.Auction = function(id) asked = asked + 1 return realAuction(id) end
M.db.line, M.db.fromOne, M.db.sellBack = 197, true, true
I.Stale()
I.currentPlan(197)
local first = asked
check(first > 0 and first <= 801, "1-300 with selling back: each of the 801 items priced once (" .. first .. ")")
I.currentPlan(197)
check(asked == first, "drawing again without changes reuses the plan")
I.Stale()
I.currentPlan(197)
check(asked == 2 * first, "after a change it plans again")
ns.Prices.Auction = realAuction

-- Known recipes: read on open, and again only when the number of recipes changes (one learned).
local infoCalls, ids = 0, { 2963, 2964 }
C_TradeSkillUI = {
  GetAllRecipeIDs = function() return ids end,
  GetRecipeInfo = function(id) infoCalls = infoCalls + 1 return { learned = id ~= 2964 } end,
}
M.db.known = {}
check(I.LearnKnown("open") == true and M.db.known[197] and M.db.known[197][2963], "on open: a known tailoring recipe is noted")
check(not M.db.known[197][2964], "an unlearned one isn't")
local before = infoCalls
check(I.LearnKnown(false) == false and infoCalls == before, "a craft (same recipe count): nothing read")
ids = { 2963, 2964, 3914 }
I.LearnKnown(false)
check(infoCalls == before + 2, "one more recipe: only those not yet known are read (" .. (infoCalls - before) .. ")")

print(checks .. " checks, " .. fails .. " failing")
os.exit(fails == 0 and 0 or 1)
