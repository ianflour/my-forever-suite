-- Checks of the modules added together: Item Uses, Attunements, Action Bar Glow, Group Finder
-- Filters, Fishing Log, Alt Items, Twink Helper and Stance Keybinds (their logic, on stubs).
-- Usage: luajit test_newmodules.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local done, bag = {}, {}
C_QuestLog = { IsQuestFlaggedCompleted = function(q) return done[q] or false end }
C_Item = { GetItemCount = function(id) return bag[id] or 0 end, GetItemNameByID = function(id) return "Item " .. id end,
  GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, id == 2589 and 7 or 4 end,
  RequestLoadItemDataByID = function() end }
C_Spell = { GetSpellName = function(id) return "Spell " .. id end }
UnitFactionGroup = function() return "Alliance" end
UnitClass = function() return "Warrior", "WARRIOR" end
local level = 19
UnitLevel = function() return level end
UnitFullName = function() return "Me", "Tester" end
GetRealmName = function() return "Tester" end
time = function() return 1000 end
InCombatLockdown = function() return false end
LOCALIZED_CLASS_NAMES_MALE = { DRUID = "Druid", MAGE = "Mage" }
format = string.format
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local function load(name)
  check(H.loadAddon(addons, "MyForeverSuite_" .. name), name .. " loads")
  local m = ns.modules[name]
  local db = {}
  for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
  rawset(m, "db", db)
  rawset(m, "Print", function() end)
  return m, m.internal
end

-- Item Uses.
local _, IU = load("ItemUses")
local linen = IU.Recipes(2589, false)
local skills = {}
for _, g in ipairs(linen) do skills[g.name] = #g.list end
check(skills.Tailoring and skills.Engineering and skills["First Aid"], "Linen Cloth: tailoring, engineering, first aid")
check(linen[1] and #linen[1].list >= #linen[#linen].list, "most recipes first")
ns.Professions.Rank = function(line) if line == 197 then return 150 end end
local mine = IU.Recipes(2589, true)
check(#mine == 1 and mine[1].name == "Tailoring", "only your professions: " .. #mine)
check(IU.spells[17034] and IU.ClassNames(IU.spells[17034][1]) == "Druid", "Maple Seed: a druid spell")
check(IU.crates[2447] and IU.writs[3391], "crate fills and writs")

-- Attunements.
local _, AT = load("Attunements")
local progress = AT.Progress("A")
local byKey = {}
for _, p in ipairs(progress) do byKey[p.key] = p end
check(byKey.onyA and not byKey.onyH, "only your side's Onyxia chain")
check(byKey.onyA.got == 0 and byKey.onyA.next[1] == 4182, "starts at Dragonkin Menace")
done[4182], done[4183] = true, true
check(AT.Progress("A")[2].got == 2, "two steps done")
done[9123] = true
for _, p in ipairs(AT.Progress("A")) do
  if p.key == "naxx" then check(p.complete, "Naxxramas: any of the three versions") end
end
bag[12344] = 1
for _, p in ipairs(AT.Progress("A")) do
  if p.key == "ubrs" then check(p.complete, "the Seal of Ascension counts as attuned") end
end
AT.Save()
check(ns.modules.Attunements.db.chars["Me-Tester"], "saved for this character")
local lines = table.concat(AT.Lines(), "\n")
check(lines:find("Onyxia's Lair", 1, true) and lines:find("Barrow Deeps", 1, true), "window lines")

-- Action Bar Glow.
local _, AB = load("ActionBarGlow")
check(AB.IsWeaponItem("Instant Poison II") and AB.IsWeaponItem("Dense Sharpening Stone")
  and not AB.IsWeaponItem("Linen Cloth"), "weapon buff items by name")

-- Group Finder Filters.
local gff, GF = load("GroupFinderFilters")
local s5, s40 = GF.Slots(5), GF.Slots(40)
check(s5.TANK == 1 and s5.DAMAGER == 3 and s40.TANK == 4 and s40.HEALER == 8, "role slots by size")
local results = {
  [1] = { info = { numMembers = 1 }, player = { lfgRoles = { tank = true }, classFilename = "WARRIOR" } },
  [2] = { info = { numMembers = 1 }, player = { lfgRoles = { dps = true }, classFilename = "MAGE" } },
  [3] = { info = { numMembers = 3, activityIDs = { 9 } }, counts = { TANK = 1, HEALER = 0, DAMAGER = 2 } },
  [4] = { info = { numMembers = 5, activityIDs = { 9 } }, counts = { TANK = 1, HEALER = 1, DAMAGER = 3 } },
}
C_LFGList = {
  GetSearchResultInfo = function(id) return results[id].info end,
  GetSearchResultPlayerInfo = function(id) return results[id].player end,
  GetSearchResultMemberCounts = function(id) return results[id].counts end,
  GetActivityInfoTable = function() return { maxNumPlayers = 5 } end,
}
check(GF.Matches(1) and GF.Matches(2) and GF.Matches(3) and GF.Matches(4), "no filter: everything")
gff.db.offer.TANK = true
check(GF.Matches(1) and not GF.Matches(2) and GF.Matches(3), "players offering tank; groups untouched")
gff.db.offer.TANK = nil
gff.db.classes.MAGE = true
check(not GF.Matches(1) and GF.Matches(2), "players of a class")
gff.db.classes.MAGE = nil
gff.db.need.HEALER = true
check(GF.Matches(3) and not GF.Matches(4), "groups needing a healer")
results[4].counts = nil
check(GF.Matches(4), "a listing whose roles can't be read is never hidden")
gff.db.need.HEALER = nil
check(not GF.Filtering(), "no filter on: the game's list stays in view")
results[4].counts = { TANK = 1, HEALER = 1, DAMAGER = 3 }
results[5] = { info = { numMembers = 3, isDelisted = true, activityIDs = { 9 } }, counts = { TANK = 0, HEALER = 0, DAMAGER = 3 } }
gff.db.need.HEALER = true
check(GF.Filtering(), "a filter on")
local vis = GF.Visible({ 4, 3, 1, 5, 2 })
check(#vis == 3 and vis[1] == 3 and vis[2] == 1 and vis[3] == 2, "only matching listings, in the game's order, delisted left out")
gff.db.need.HEALER = nil
check(GF.RoleText(3, results[3].info):find("0/1", 1, true) ~= nil, "a group's roles against what it wants")
check(GF.RoleText(1, results[1].info) ~= "", "a player's offered roles")
local opened
local savedUtil = ChatFrameUtil
ChatFrameUtil = { OpenChat = function(text) opened = text end }
GF.Whisper("Bob")
check(opened == "/w Bob ", "a whisper goes through the chat box's own text")
GF.Whisper(nil)
check(opened == "/w Bob ", "no name, no whisper")
ChatFrameUtil = savedUtil
-- The suite's list over the game's: built from the game's sorted results, shown only while filtering.
-- Frames of its own here: the harness's CreateFrame hands out one shared stand-in.
local function fakeFrame()
  return setmetatable({ shown = true }, { __index = function(_, k)
    if type(k) ~= "string" or not k:match("^[A-Z]") then return nil end
    if k == "IsShown" then return function(f) return f.shown end end
    if k == "Show" then return function(f) f.shown = true end end
    if k == "Hide" then return function(f) f.shown = false end end
    if k == "SetShown" then return function(f, v) f.shown = not not v end end
    if k == "GetFrameLevel" then return function() return 5 end end
    if k == "GetHeight" then return function() return 300 end end
    if k:match("^Create") then return function() return fakeFrame() end end
    return function() end
  end })
end
local realCreateFrame = CreateFrame
CreateFrame = function() return fakeFrame() end
local browse = fakeFrame()
browse.ScrollBox = fakeFrame()
browse.results, browse.totalResults = { 4, 3, 1, 2 }, 4
browse.searching, browse.searchFailed, browse.ScrollBar = false, false, false
LFGBrowseFrame = browse
rawset(gff, "enabled", true)
gff.db.sections = false
GF.refreshList()
check(GF.list() == nil or not GF.list():IsShown(), "no filter, no sections: the suite's list stays hidden")
gff.db.sections = true
GF.refreshList()
check(GF.list() and GF.list():IsShown() and #GF.shown() == 4, "sections on: the list shows every listing without a filter")
local its = GF.items()
check(its[1].header == "group" and its[1].count == 2 and its[4].header == "solo" and its[4].count == 2,
  "a Groups and a Players section with their counts")
GF.Toggle("group")
GF.refreshList()
its = GF.items()
check(its[1].header == "group" and its[1].collapsed and its[2].header == "solo" and #its == 4, "a folded section keeps only its header")
check(gff.db.collapsed.group == true, "the fold is remembered")
GF.Toggle("group")
check(gff.db.collapsed.group == nil, "and opens again")
gff.db.sections = false
local plainItems = GF.Items({ 3, 1 })
check(#plainItems == 2 and plainItems[1].id == 3 and not plainItems[1].header, "sections off: plain listings in the game's order")
gff.db.sections = true
gff.db.need.HEALER = true
GF.refreshList()
local L1 = GF.list()
check(L1 and L1:IsShown(), "a filter on: the suite's list shows")
check(#GF.shown() == 3 and GF.shown()[1] == 3, "it lists only the matching listings")
browse.searching = true
GF.refreshList()
check(not L1:IsShown(), "while the game searches, its spinner stays in view")
browse.searching = false
gff.db.only = false
GF.refreshList()
check(not L1:IsShown(), "Show Only Matching off: the game's list")
gff.db.only = true
gff.db.need.HEALER = nil
rawset(gff, "enabled", false)
LFGBrowseFrame = nil
CreateFrame = realCreateFrame

-- Fishing Log.
local fl, FL = load("FishingLog")
check(FL.ObjectID("GameObject-0-4170-0-12345-180655-0000123456") == 180655, "pool object from its GUID")
check(FL.ObjectID("Creature-0-1-0-1-2-3") == nil, "not a game object")
FL.Record("Stranglethorn Vale", "Oily Blackmouth School", { [6358] = 1 })
FL.Record("Stranglethorn Vale", "Oily Blackmouth School", { [6358] = 1 })
FL.Record("Stranglethorn Vale", "-", { [6358] = 1 })
FL.Record("Stranglethorn Vale", "-", { [6303] = 1 })
local spots = FL.Spots(6358)
check(#spots == 2 and spots[1].pool == "Oily Blackmouth School" and spots[1].share == 1, "the pool is the best spot")
check(fl.db.log["Stranglethorn Vale"].catches == 4, "catches counted")

-- Alt Items.
local ai, AI = load("AltItems")
ai.db.chars["Alt-Tester"] = { class = "MAGE", bags = { [2589] = 5 }, bank = { [2589] = 20 }, mail = {}, worn = {} }
ai.db.chars["Me-Tester"] = { class = "WARRIOR", bags = { [2589] = 1 }, bank = {}, mail = {}, worn = {} }
local holders = AI.Holders(2589, true)
check(#holders == 1 and holders[1].key == "Alt-Tester" and holders[1].total == 25, "others' counts")
check(AI.Where(holders[1]) == "bags 5, bank 20", "where: " .. AI.Where(holders[1]))
check(#AI.Holders(2589) == 2, "with this character")
check(AI.KindOf(2589) == "trade", "Linen Cloth is a trade good")
ai.db.chars["Old-Some Realm"] = { class = "MAGE", bags = { [2589] = 2 }, bank = {}, mail = {}, worn = {}, at = 5 }
ai.db.bankers.trade = "Old-Some Realm"
AI.MigrateKeys()
check(ai.db.chars["Old-SomeRealm"] and not ai.db.chars["Old-Some Realm"] and ai.db.bankers.trade == "Old-SomeRealm",
  "realm spaces taken out of saved keys")
ai.db.chars["Old-SomeRealm"], ai.db.bankers.trade = nil, nil
local savedEnum = Enum
Enum = { BagIndex = { Keyring = -1, ReagentBag = 5, CharacterBankTab_1 = 6, CharacterBankTab_2 = 7 } }
local bankList, bagList = AI.bankIds(), AI.bagIds()
check(#bankList == 2 and bankList[1] == 6 and bankList[2] == 7, "bank = the character bank tabs, not the keyring")
check(bagList[#bagList] == 5, "the reagent bag counts as a bag")
Enum = savedEnum
-- The public API over Alt Items and the Wishlist (atlas1000 reads these).
local API = MyForeverSuiteAPI.v1
rawset(ai, "enabled", true)
local holders = API.GetItemHolders(2589, true)
check(holders and #holders == 1 and holders[1].name == "Alt" and holders[1].total == 25, "API: who else carries Linen Cloth")
rawset(ai, "enabled", false)
check(API.GetItemHolders(2589) == nil, "API: nothing while Alt Items is off")
UnitGUID = function() return "Player-1-0001" end
UnitName = function() return "Me" end
local wl = load("Wishlist")
wl.db.characters["Player-1-0001"] = { name = "Me", items = {} }
rawset(wl, "enabled", true)
local fired = 0
API.RegisterCallback("WISHLIST_CHANGED", function() fired = fired + 1 end, "test")
check(API.IsOnWishlist(2589) == false and API.AddToWishlist(2589) and API.IsOnWishlist(2589), "API: add to the Wishlist")
check(API.RemoveFromWishlist(2589) and API.IsOnWishlist(2589) == false, "API: take off the Wishlist")
check(fired == 2, "API: WISHLIST_CHANGED fired: " .. fired)
rawset(wl, "enabled", false)
check(API.IsOnWishlist(2589) == nil, "API: no Wishlist while it's off")

-- Twink Helper.
local th, TH = load("TwinkHelper")
level = 17
check(TH.Cap() == 19, "automatic: the bracket you're in")
th.db.cap = "29"
check(TH.Cap() == 29, "a picked cap")
th.db.cap = "off"
check(TH.Cap() == nil, "off")
th.db.cap = "auto"
check(TH.WouldPass(500, 19, 1000, 1400, 19) and not TH.WouldPass(300, 19, 1000, 1400, 19), "a quest that would ding")
check(not TH.WouldPass(5000, 18, 0, 1400, 19), "below the cap, leveling is fine")
check(TH.GrayLevel(19) == 13 and TH.GrayLevel(29) == 22 and TH.GrayLevel(45) == 35, "gray levels")
check(TH.TargetGivesXP(14, 19, 0) == 14 and TH.TargetGivesXP(13, 19, 0) == nil, "a level 13 mob is gray at 19")
check(TH.TargetGivesXP(20, 19, 40) == nil, "a much higher helper takes the XP")
for _, source in ipairs({ "FT", "MOCHA", "FB" }) do
  local names = TH.BuildsFor(source, "WARRIOR", 19)
  check(#names > 0, source .. ": warrior builds for 19")
  local rowsA = TH.Rows("WARRIOR", source, names[1], 19, "Alliance")
  local rowsH = TH.Rows("WARRIOR", source, names[1], 19, "Horde")
  check(#rowsA > 5 and #rowsH > 5 and rowsA[1].label, source .. ": build rows for each side")
end
for _, bracket in ipairs({ 29, 39 }) do
  local names = TH.BuildsFor("FB", "HUNTER", bracket)
  local rows = TH.Rows("HUNTER", "FB", names[1], bracket, "Horde")
  check(#names > 0 and #rows > 5, "hunter builds for " .. bracket)
  check(TH.D.Specs[bracket] and TH.D.Specs[bracket].HUNTER, "hunter talent specs for " .. bracket)
end
-- Talent specs: every class has one for every tree from 29 up, and at least one at 19; each names its points.
local TREES = { DRUID = { "Balance", "Feral Combat", "Restoration" }, HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
  MAGE = { "Arcane", "Fire", "Frost" }, PALADIN = { "Holy", "Protection", "Retribution" }, PRIEST = { "Discipline", "Holy", "Shadow" },
  ROGUE = { "Assassination", "Combat", "Subtlety" }, SHAMAN = { "Elemental", "Enhancement", "Restoration" },
  WARLOCK = { "Affliction", "Demonology", "Destruction" }, WARRIOR = { "Arms", "Fury", "Protection" } }
for _, bracket in ipairs({ 19, 29, 39, 49, 59 }) do
  local total = TH.BracketInfo(bracket).talents
  for class, trees in pairs(TREES) do
    local list = TH.D.Specs[bracket] and TH.D.Specs[bracket][class] or {}
    local have = {}
    for _, sp in ipairs(list) do
      have[sp.spec] = true
      local sum = 0
      for n in sp.points:gmatch("(%d+) ") do sum = sum + tonumber(n) end
      local ranks = 0
      for r in sp.talents:gmatch(" (%d+)/%d+") do ranks = ranks + tonumber(r) end
      check(sum == total and ranks == total and sp.summary ~= "", format("%s %s %d: %d points", class, sp.spec, bracket, ranks))
    end
    if bracket == 19 then
      check(#list > 0, format("%s has a talent spec at 19", class))
    else
      for _, t in ipairs(trees) do check(have[t], format("%s %s has a talent spec at %d", class, t, bracket)) end
    end
  end
end
-- Wuber guides: a level 20 summoner Warlock, a level 60 Wuber Eats Mage; their items resolved; cap 20 holds.
local W = TH.D.Wuber
check(W.WARLOCK.level == 20 and W.WARLOCK.cap == "20" and W.MAGE.level == 60, "Wuber guides: Warlock 20, Mage 60")
for class, g in pairs(W) do
  for _, grp in ipairs(g.items) do
    for _, x in ipairs(grp.items) do
      local f = TH.Item(x[1])
      check(f and (f.req or 0) <= g.level, format("%s Wuber item %d resolved, usable at %d", class, x[1], g.level))
    end
  end
end
th.db.cap = "20"
level = 20
UnitXP, UnitXPMax = function() return 100 end, function() return 9000 end
local xs = TH.XPState()
check(TH.Cap() == 20 and xs and xs.state == "CAP", "cap 20: the summoner stays at 20")
level = 19
th.db.cap = "auto"
local goals = TH.RepGoals({ { name = "Cloak", source = "Silverwing Sentinels Revered, vendor" } }, "Alliance")
check(#goals == 1 and goals[1].need == "Revered" and goals[1].faction == "Silverwing Sentinels", "reputation goal")
check(#TH.RepGoals({}, "Horde") == 1, "Warsong Outriders always")
-- Consumables: a kit for 19, 29 and 39, every item with how it stacks.
for _, bracket in ipairs({ 19, 29, 39 }) do
  for _, class in ipairs({ "WARRIOR", "MAGE", "PRIEST", "HUNTER" }) do
    local kit = TH.Kit(bracket, class)
    check(#kit >= 5, format("%s kit at %d: %d", class, bracket, #kit))
    for _, c in ipairs(kit) do
      check(TH.D.Stacking[c.id], c.name .. ": how it stacks, from the game data")
      check(c.stack.kind ~= "elixir" or #(c.stack.groups or {}) > 0, c.name .. ": what an elixir changes")
    end
  end
end
local function find(kit, name)
  for _, c in ipairs(kit) do if c.name == name then return c end end
end
local kit29 = TH.Kit(29, "WARRIOR")
check(find(kit29, "Greater Healing Potion").stack.kind == "potion", "potions share the cooldown")
check(find(kit29, "Solid Sharpening Stone").stack.kind == "weapon", "a sharpening stone is a weapon enhancement")
local clash = false
for _, names in ipairs(TH.Clashes(TH.Kit(29, "MAGE"))) do
  for _, n in ipairs(names) do clash = clash or n == "Elixir of Fire Power" end
end
check(not clash, "Fire Power stacks with the mage's other elixirs")
check(find(TH.Kit(19, "PRIEST", "Horde"), "Really Sticky Glue"), "Horde carries Really Sticky Glue")
check(not find(TH.Kit(19, "PRIEST", "Alliance"), "Really Sticky Glue"), "Alliance can't get Really Sticky Glue")
check(TH.D.Stacking[TH.D.ConsumableIDs["Discombobulator Ray"]].kind == "other", "the ray lands on the enemy: no buff")
local priest = TH.Rows("PRIEST", "MOCHA", "Healing / Support", 19, "Alliance")
local chest
for _, r in ipairs(priest) do if r.slot == "CHEST" then chest = r end end
check(chest and chest.name == "Filigreed Pristine Gown" and chest.tip[1]:find("Bloody Apron", 1, true), "priest chest names Bloody Apron as the HP choice")
-- Every tab of the window builds its rows, for this class and another.
C_Item.GetItemInfo = function(id) return "Item " .. id, nil, 2 end
C_Item.GetItemIconByID = function() return 134400 end
UnitXP, UnitXPMax = function() return 700 end, function() return 1400 end
th.db.view.class = nil
for _, bracket in ipairs({ 19, 29, 39 }) do
  th.db.view.bracket = bracket
  for _, class in ipairs({ "WARRIOR", "PRIEST" }) do
    th.db.view.class = class ~= "WARRIOR" and class or nil
    for _, tab in ipairs(TH.TABS) do
      local ok, rows = pcall(tab[3])
      check(ok and #rows > 0, format("%s tab, %s %d: %s", tab[1], class, bracket, ok and #rows or tostring(rows)))
    end
  end
end
-- The Wuber tab: the summoner guide for a Warlock, Wuber Eats for a Mage, a pointer for other classes.
for _, class in ipairs({ "WARLOCK", "MAGE" }) do
  th.db.view.class = class
  local rows
  for _, tab in ipairs(TH.TABS) do if tab[1] == "wuber" then rows = tab[3]() end end
  local items, head = 0, nil
  for _, r in ipairs(rows) do
    if r.type == "item" then items = items + 1 end
    if r.type == "header" and not head then head = r.text end
  end
  check(head == TH.D.Wuber[class].title and items >= 4, format("Wuber tab for %s: %s, %d items", class, tostring(head), items))
end
th.db.view.class = nil
-- A hunter's Gear tab has the pet section: a family, where to tame it and what to train.
for _, bracket in ipairs({ 19, 29, 39, 49 }) do
  th.db.view.bracket, th.db.view.class = bracket, "HUNTER"
  local rows
  for _, tab in ipairs(TH.TABS) do if tab[1] == "gear" then rows = tab[3]() end end
  local pet, tame, train, best
  for _, r in ipairs(rows) do
    local t = r.text or ""
    if t:find("^Pet %(level " .. bracket) then pet = true end
    if t:find("^Tame: ") and not t:find("?", 1, true) then tame = true end
    if t:find("%(pet level %d+") then train = true end
    if t:find("^Best rare: ") then best = true end
  end
  if not (pet and tame and train) then for i = 1, math.min(#rows, 400) do if rows[i].text then print("  ", rows[i].text) end end end
  check(pet and tame and train, format("hunter %d: pet, tame and training rows", bracket))
  check(best, format("hunter %d: best normal and rare tames", bracket))
  if bracket == 19 then
    local seen = {}
    for _, side in ipairs({ "Alliance", "Horde" }) do
      th.db.view.faction = side
      for _, tab in ipairs(TH.TABS) do if tab[1] == "gear" then
        for _, r in ipairs(tab[3]()) do if (r.text or ""):find("^Best normal tame: ") then seen[side] = (seen[side] or "") .. r.text end end
      end end
    end
    th.db.view.faction = nil
    check(seen.Alliance and seen.Horde and seen.Alliance ~= seen.Horde, "hunter 19: Horde gets its own tames")
  end
end
th.db.view = {}
for _, tab in ipairs({ "gear", "consumables", "twink" }) do
  local ok, err = pcall(TH.Toggle, tab)
  check(ok, "opens on the " .. tab .. " tab: " .. tostring(err))
end
check(pcall(TH.Hide), "closes")
th.db.twinks = { ["Me-Tester"] = { level = 19 } }
check(TH.ImportForeverTwink({ roster = { ["Alt-Tester"] = { level = 29, class = "MAGE" }, ["Me-Tester"] = { level = 5 } } },
  { cap = 29, pvp = { wins = 3, losses = 1 } }), "imports ForeverTwink")
check(th.db.twinks["Alt-Tester"].level == 29 and th.db.twinks["Me-Tester"].level == 19, "roster: new twinks only")
check(th.db.cap == "29" and th.db.pvp.wins == 3, "cap and battleground record")
check(not TH.ImportForeverTwink({ roster = {} }, {}), "only once")
th.db.cap, th.db.pvp, th.db.twinks = "auto", {}, {}
th.db.importedFT = false
ForeverTwinkDB, ForeverTwinkCharDB = false, false
ns.db.foreverTwink = { roster = { ["Alt-Tester"] = { level = 39 } }, chars = { ["Me-Tester"] = { cap = 39 } } }
TH.ImportFT()
check(th.db.cap == "39" and th.db.twinks["Alt-Tester"].level == 39, "imports the copy kept while ForeverTwink ran")
check(ns.db.foreverTwink.chars["Me-Tester"] == nil, "that character's copy is dropped after")
th.db.cap, th.db.twinks, ns.db.foreverTwink = "auto", {}, nil
level = 19

-- Stance Keybinds.
local _, SK = load("StanceKeybinds")
local binds = { { "ACTIONBUTTON1", nil, "1" }, { "JUMP", nil, nil, "SPACE" }, { "MOVEFORWARD", nil, "W" } }
GetNumBindings = function() return #binds end
GetBinding = function(i) local b = binds[i] return b[1], "", b[3], b[4] end
local set = {}
SetBinding = function(key, command) set[#set + 1] = { key, command } end
SaveBindings = function() end
GetCurrentBindingSet = function() return 2 end
local snap = SK.Snapshot()
check(snap.JUMP and snap.JUMP[2] == "SPACE" and snap.ACTIONBUTTON1[1] == "1", "snapshot keeps both key slots")
SK.Restore({ ACTIONBUTTON1 = { "Q" } })
local cleared, bound = 0, false
for _, s in ipairs(set) do
  if s[2] == nil then cleared = cleared + 1 end
  if s[1] == "Q" and s[2] == "ACTIONBUTTON1" then bound = true end
end
check(cleared == 2 and bound, "restore clears others and binds the saved keys")
IsAltKeyDown, IsControlKeyDown, IsShiftKeyDown = function() return false end, function() return true end,
  function() return true end
check(SK.combo("F") == "CTRL-SHIFT-F" and SK.combo("LSHIFT") == nil, "key combos")

check(#H.errors == 0, table.concat(H.errors, " | "))
print(("%d checks, %d failed"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
