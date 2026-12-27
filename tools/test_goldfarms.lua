-- Checks of Gold Farms: every farm entry is complete (class, level, zone, kind, source), and the window's filters
-- (class, spec, level, type, search, sort) and tooltip lines pick and show the right things.
-- Usage: luajit test_goldfarms.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local T = { level = 30, class = "MAGE" }
UnitLevel = function() return T.level end
UnitClass = function() return "Mage", T.class end
LOCALIZED_CLASS_NAMES_MALE = false
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_GoldFarms"), "GoldFarms loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.GoldFarms
local I = M.internal
local S = I.state
local D = I.D

-- The data.
local kinds = {}
for _, k in ipairs(I.KINDS) do kinds[k] = true end
local ids, bad, perClass = {}, {}, {}
for _, c in ipairs(D.Classes) do perClass[c] = 0 end
for i, f in ipairs(D.Farms) do
  local why
  if type(f.id) ~= "string" or ids[f.id] then why = "id missing or repeated"
  elseif type(f.name) ~= "string" or f.name == "" then why = "no name"
  elseif not kinds[f.kind] then why = "unknown kind " .. tostring(f.kind)
  elseif type(f.min) ~= "number" or type(f.max) ~= "number" or f.min < 1 or f.max > 60 or f.min > f.max then why = "bad levels"
  elseif type(f.zone) ~= "string" or f.zone == "" then why = "no zone"
  elseif not (f.source and D.Sources[f.source]) then why = "unknown source " .. tostring(f.source)
  elseif f.gph ~= nil and (type(f.gph) ~= "number" or f.gph < 0) then why = "bad gph"
  end
  for _, c in ipairs(f.classes or {}) do
    if not D.Specs[c] then why = "unknown class " .. c end
  end
  for c, specs in pairs(f.specs or {}) do
    if not D.Specs[c] then why = "spec for unknown class " .. c end
    for _, s in ipairs(specs) do if not (D.Specs[c] and D.Specs[c][s]) then why = "bad spec " .. c .. " " .. tostring(s) end end
  end
  for c in pairs(f.notes or {}) do if not D.Specs[c] then why = "note for unknown class " .. c end end
  for _, id in ipairs(f.items or {}) do if not D.Items[id] then why = "item without a name " .. id end end
  if why then bad[#bad + 1] = (f.id or i) .. ": " .. why end
  ids[f.id or i] = true
  for _, c in ipairs(f.classes or D.Classes) do perClass[c] = perClass[c] + 1 end
end
check(#D.Farms >= 80, #D.Farms .. " farms")
check(#bad == 0, "broken entries: " .. table.concat(bad, "; "))
for c, n in pairs(perClass) do check(n >= 50, c .. " has " .. n .. " farms") end
local kindSeen = {}
for _, f in ipairs(D.Farms) do kindSeen[f.kind] = true end
for k in pairs(kinds) do check(kindSeen[k], "some farm of type " .. k) end
for c, specs in pairs(D.Specs) do check(#specs == 3, c .. " has 3 specs") end

-- Fits and level.
local frost = { classes = { "MAGE" }, specs = { MAGE = { 3 } }, min = 30, max = 40 }
check(I.Fits(frost, "MAGE", 3) and I.Fits(frost, "MAGE", 0) and not I.Fits(frost, "MAGE", 1), "spec filter")
check(not I.Fits(frost, "ROGUE", 0) and I.Fits(frost, nil, 0), "class filter")
check(I.Fits({ min = 1, max = 2 }, "ROGUE", 2), "no classes = every class")
check(I.LevelFits(frost, "now", 30) and I.LevelFits(frost, "now", 60) and not I.LevelFits(frost, "now", 29), "level now")
check(I.LevelFits(frost, "band", 45) and not I.LevelFits(frost, "band", 46), "level band")
check(I.LevelFits(frost, "all", 1), "any level")
check(I.LevelText(frost) == "30-40" and I.LevelText({ min = 60, max = 60 }) == "60", "level text")

-- Defaults come from the character: a level 30 mage.
I.Prime()
check(S.class == "MAGE", "defaults to your class")
local function all(list, fn) for _, x in ipairs(list) do if not fn(x) then return false end end return #list > 0 end
check(all(I.Collect(), function(f) return f.min <= 30 and I.Fits(f, "MAGE", S.spec) end), "mage farms at 30")
S.class, S.spec, S.level, S.kind = nil, 0, "all", "all"
check(#I.Collect() == #D.Farms, "everything with no filter")
S.class, S.spec = "MAGE", 3
local got = {}
for _, f in ipairs(I.Collect()) do got[f.id] = true end
check(got.dme_lashers and got.mage_portals and not got.dmn_hunter and not got.zf_bosses, "frost mage list")
S.class, S.spec = "ROGUE", 0
got = {}
for _, f in ipairs(I.Collect()) do got[f.id] = true end
check(got.brd_rogue and got.lockpicking and got.mine_azshara and not got.dme_lashers, "rogue list")
S.kind = "gather"
check(all(I.Collect(), function(f) return f.kind == "gather" end), "type filter")
S.kind, S.text = "all", "winterspring"
check(all(I.Collect(), function(f) return (f.zone .. (f.route or "")):lower():find("winterspring", 1, true) end), "search")
S.text, S.sort = "", "gold"
local list = I.Collect()
check((list[1].gph or 0) >= (list[2].gph or 0) and list[#list].gph == nil, "sorted by gold/hour")
S.sort = "level"
list = I.Collect()
check(list[1].min <= list[#list].min, "sorted by level")
S.class, S.level, S.sort = nil, "all", "gold"

-- Tooltip lines and prices.
local farm
for _, f in ipairs(D.Farms) do if f.id == "zf_bosses" then farm = f end end
ns.Prices.Available = function() return true end
ns.Prices.Auction = function(id) return id == 4338 and 12345 or nil end
local text = table.concat(I.Lines(farm, "WARRIOR"), "\n")
check(text:find("Gore Drinker", 1, true), "class note in the tooltip")
check(text:find("Mageweave Cloth", 1, true) and text:find("Prices now", 1, true), "live price line")
check(text:find("Source:", 1, true) and text:find("rankedboost", 1, true), "source line")
check(text:find("weaken", 1, true), "warning line")
local value, kind = I.ItemValue(4338)
check(value == 12345 and kind == "auction", "auction price")
ns.Prices.Available = function() return false end
ns.Prices.Vendor = function() return 40 end
value, kind = I.ItemValue(4338)
check(value == 40 and kind == "vendor", "vendor fallback")
local summons
for _, f in ipairs(D.Farms) do if f.classic then summons = f end end
check(summons and table.concat(I.Lines(summons, nil), "\n"):find("Classic", 1, true), "classic entries say so")
check(I.GoldText({ gph = 48 }) == "48g" and I.GoldText({ reports = "x" }) == "~" and I.GoldText({}) == "?", "gold text")

-- Strings.
for _, key in ipairs({ "GOLDFARMS_WINDOW", "GOLDFARMS_KIND_SOLO", "GOLDFARMS_KIND_GATHER", "GOLDFARMS_KIND_DUNGEON",
  "GOLDFARMS_KIND_PROFESSION", "GOLDFARMS_KIND_OTHER", "GOLDFARMS_LEVEL_NOW", "GOLDFARMS_PRICES" }) do
  check(type(ns.L[key]) == "string", "string " .. key)
end

print("farms per class:")
for _, c in ipairs(D.Classes) do print("  " .. c .. " " .. perClass[c]) end
print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
