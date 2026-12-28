-- Checks of Enchants: every row reads, the filters (slot, source, temporary, levels, skill, search) pick the
-- right rows, and costs take the cheaper of vendor and auction prices.
-- Usage: luajit test_enchants.lua <AddOns dir>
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
assert(H.loadAddon(addons, "MyForeverSuite_Enchants"), "Enchants loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.Enchants
local I = M.internal
local S = I.state

-- The real data reads.
local all = I.All()
check(#all > 100, "many enchants: " .. #all)
local bad = 0
for _, e in ipairs(all) do
  if e.name == "" or e.effect == "" or #e.slots == 0 or #e.reagents % 2 ~= 0 then bad = bad + 1 end
  for i = 1, #e.reagents, 2 do
    if not I.items[e.reagents[i]] then bad = bad + 1 end
  end
end
check(bad == 0, "every row has a name, effect, slot and known materials")

-- Made-up rows for the filters.
I.enchants = {
  { 1, 0, "Enchant Bracer - Test Stamina", "Stamina +3", { 6 }, 333, 120, 0, 0, false, { 900, 2, 901, 1 } },
  { 2, 0, "Enchant Weapon - Test", "Agility +5", { 12 }, 333, 250, 0, 0, false, { 900, 4 } },
  { 3, 950, "Test Armor Kit", "Armor +24", { 5, 7, 9, 10 }, 165, 150, 30, 25, false, { 902, 3 } },
  { 4, 951, "Test Sharpening Stone", "Sharpened +2", { 12 }, 0, 0, 5, 0, true, {} },
}
I.items = { [900] = { "Test Dust", 1, 0 }, [901] = { "Test Rod", 1, 500 }, [902] = { "Test Leather", 1, 0 },
  [950] = { "Test Armor Kit", 1, 0 }, [951] = { "Test Sharpening Stone", 1, 20 } }
local auction = { [900] = 100, [901] = 800, [902] = 50, [950] = 120 }
ns.Prices.Auction = function(id) return auction[id] end
local ranks = { [333] = 200 }
ns.Professions.Rank = function(line) return ranks[line] end
local function names()
  local out = {}
  for _, e in ipairs(I.Collect()) do out[#out + 1] = e.spell end
  table.sort(out)
  return table.concat(out, ",")
end
-- Rows built from the made-up data each time.
I.All = function()
  local out = {}
  for i, r in ipairs(I.enchants) do
    local slots = {}
    for _, c in ipairs(r[5]) do slots[c] = true end
    out[i] = { index = i, spell = r[1], item = r[2] ~= 0 and r[2] or nil, name = r[3], effect = r[4], slots = r[5],
      slotSet = slots, line = r[6], skill = r[7], level = r[8], ilvl = r[9], temporary = r[10], reagents = r[11],
      search = (r[3] .. "\n" .. r[4]):lower() }
  end
  return out
end
S.kind = "permanent"
check(names() == "1,2,3", "permanent only: " .. names())
S.kind = "both"
check(names() == "1,2,3,4", "permanent and temporary")
S.kind = "temporary"
check(names() == "4", "temporary only")
S.kind = "both"
S.slot = 12
check(names() == "2,4", "one-hand weapon slot")
S.slot = 13
check(names() == "2,4", "two-hand slot also lists one-hand weapon enchants")
S.slot = 7
check(names() == "3", "hands slot: the armor kit")
S.slot = 0
S.source = 165
check(names() == "3", "source: Leatherworking")
S.source = "other"
check(names() == "4", "source: not crafted")
S.source = "all"
S.skill = "mine"
check(names() == "1,4", "what I can make: Enchanting 200, nothing for Leatherworking")
S.skill = 150
check(names() == "1,3,4", "skill up to 150")
S.skill = "any"
S.level = -1
check(names() == "1,2,4", "my level 20 hides the level 30 kit")
S.level = 0
S.ilvl = 15
check(names() == "1,2,4", "item level up to 15 hides the ilvl 25 kit")
S.ilvl = 0
S.text = "rod"
check(names() == "1", "search finds a material")
S.text = "agility"
check(names() == "2", "search finds an effect")
S.text = ""

-- Costs: cheaper of vendor and auction, buying an item when that's cheaper than its materials.
local e = I.All()
local cost, unknown = I.Cost(e[1])
check(cost == 2 * 100 + 500 and not unknown, "bracer: 2 dust at AH + rod from the vendor (500 < 800): " .. tostring(cost))
local bought
cost, unknown, bought = I.Cost(e[3])
check(cost == 120 and bought, "kit: buying it (120) beats 3 leather (150)")
cost = I.Cost(e[4])
check(cost == 20, "stone: vendor price")
auction[900] = nil
cost, unknown = I.Cost(e[2])
check(cost == 0 and unknown, "unknown material price is flagged")
S.sort = "cost"
check(#I.Collect() == 4, "sort by cost works")

-- Materials on hand: this character's count from the game, other characters' from Syndicator.
S.sort = "slot"
local bags = { [900] = 2, [901] = 1 }
C_Item = { GetItemCount = function(id) return bags[id] or 0 end }
UnitName = function() return "Me" end
local alts = { [902] = { { character = "Alt", bags = 2, bank = 1 }, { character = "Me", bags = 9 } } }
Syndicator = { API = { GetInventoryInfoByItemID = function(id) return { characters = alts[id] or {} } end } }
I.ForgetHave()
check(I.Ready(e[1]) == "mine", "bracer: 2 dust and the rod are in my bags")
check(I.Ready(e[2]) == nil, "weapon: 4 dust needed, 2 held")
check(I.Ready(e[3]) == "alts", "kit: 3 leather on an alt")
local h = I.Have(902)
check(h.mine == 0 and h.alts == 3 and h.list[1][1] == "Alt", "my own Syndicator entry isn't counted as an alt")
check(I.HaveText(902, 3):find("0 + 3", 1, true) ~= nil, "material line says what alts hold")
S.have = "mine"
check(names() == "1", "materials filter: all on this character")
S.have = "chars"
check(names() == "1,3", "materials filter: across my characters")
S.have = "any"

-- Shift-click: missing materials onto an Auctionator shopping list, added up over clicks.
local made = {}
Auctionator = { API = { v1 = {
  ConvertToSearchString = function(_, t) return t.searchString .. ";" .. t.quantity end,
  CreateShoppingList = function(_, name, terms) made.name, made.terms = name, terms end } } }
ns.Print = function() end
check(I.AddToShopping(e[2]) and made.terms[1] == "Test Dust;2", "weapon: 4 dust needed, 2 held, 2 to buy")
check(I.AddToShopping(e[3]) and #made.terms == 2 and made.terms[2] == "Test Leather;3", "kit: leather added to the same list")
check(I.AddToShopping(e[2]) and made.terms[1] == "Test Dust;4", "clicking again adds up")
check(not I.AddToShopping(e[1]), "bracer: nothing missing, list unchanged")
print(checks .. " checks, " .. fails .. " failing")
os.exit(fails == 0 and 0 or 1)
