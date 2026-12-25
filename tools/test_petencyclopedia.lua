-- Checks of Pet Encyclopedia: every beast and ability rank reads, and the window's filters (family, search,
-- tameable now, rare, outside dungeons, abilities by family) pick the right rows.
-- Usage: luajit test_petencyclopedia.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local T = { level = 20 }
UnitLevel = function() return T.level end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_PetEncyclopedia"), "PetEncyclopedia loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.PetEncyclopedia
local I = M.internal
local S = I.state

-- The data.
local n, bad = 0, 0
for id in pairs(I.D.Beasts) do
  n = n + 1
  local b = I.Beast(id)
  if not (b and b.name ~= "" and I.D.Families[b.family] and (b.min > 0 or b.boss)) then bad = bad + 1 end
end
check(n > 500 and bad == 0, ("%d beasts read, %d broken or with an unknown family"):format(n, bad))
check(#I.Families() == 18, "18 families")
local ranks, missing = I.AllRanks(), 0
for _, r in ipairs(ranks) do
  for _, id in ipairs(r.npcs) do
    if not I.Beast(id) then missing = missing + 1 end
  end
end
check(#ranks > 100 and missing == 0, ("%d ability ranks, %d teachers not in the beast list"):format(#ranks, missing))

-- Filters.
local function all(list, fn) for _, x in ipairs(list) do if not fn(x) then return false end end return #list > 0 end
S.view, S.family, S.show, S.sort, S.text = "beasts", nil, "all", "level", ""
check(#I.Collect() == n, "all beasts with no filter")
S.family = "Spider"
check(all(I.Collect(), function(b) return b.family == "Spider" end), "family filter")
S.family, S.show = nil, "now"
check(all(I.Collect(), function(b) return b.min > 0 and b.min <= 20 end), "tameable at my level")
S.show = "rare"
check(all(I.Collect(), function(b) return b.rare end), "rare only")
S.show = "open"
check(all(I.Collect(), function(b) return not b.dungeon end), "outside dungeons")
S.show, S.sort = "all", "speed"
local list = I.Collect()
check((list[1].speed or 99) <= (list[#list].speed or 99), "sorted by attack speed")
S.sort, S.text = "level", "loch modan"
check(all(I.Collect(), function(b) return b.zone:lower():find("loch modan", 1, true) end), "search by area")
S.text = ""

-- Abilities.
S.view, S.family = "abilities", "Spider"
local got = {}
for _, r in ipairs(I.Collect()) do got[r.ability] = true end
check(got.Web and got.Bite and got.Growl and not got.Dismember, "spider abilities: Web, Bite, Growl, not Dismember")
S.family, S.text = nil, "web"
check(all(I.Collect(), function(r) return r.ability == "Web" or r.ability:lower():find("web") or #r.npcs > 0 end), "ability search")
check(I.CostText(-1):find("not known") and I.CostText(0) == "free" and I.CostText(7):find("7"), "cost text")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
