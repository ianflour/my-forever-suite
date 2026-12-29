-- Checks of the Attunements guide: each step's giver / objectives / turn-in with places, the click
-- target by quest state, QuestieDB objective text, class chains for your class and side, folding
-- groups, character milestones, and world positions placed through C_Map.
-- Usage: luajit test_attunements.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local done, bag, log = {}, {}, {}
C_QuestLog = { IsQuestFlaggedCompleted = function(q) return done[q] or false end,
  GetLogIndexForQuestID = function(q) return log[q] and 1 or nil end,
  ReadyForTurnIn = function(q) return log[q] == "ready" end, IsComplete = function(q) return log[q] == "ready" end }
C_Item = { GetItemCount = function(id) return bag[id] or 0 end, GetItemNameByID = function() return nil end }
UnitFactionGroup = function() return "Horde" end
UnitClass = function() return "Warlock", "WARLOCK" end
UnitLevel = function() return 58 end
UnitFullName = function() return "Me", "Tester" end
GetRealmName = function() return "Tester" end
time = function() return 1000 end
local stats = { [1198] = "6,120", [98] = "312", [588] = "--", [932] = "44" }
GetStatistic = function(id) return stats[id] or "--" end
local skillLines = { { "Professions", true }, { "Tailoring", false, nil, 280 }, { "Cooking", false, nil, 150 } }
GetNumSkillLines = function() return #skillLines end
GetSkillLineInfo = function(i) local s = skillLines[i] return s[1], s[2], nil, s[4] end
-- The client's skill list (C_SkillInfo), as Forever has it.
C_SkillInfo = { GetNumSkillLines = function() return #skillLines end,
	GetSkillLineInfo = function(i) local s = skillLines[i] return s and { name = s[1], isHeader = s[2], rank = s[4] } end }
LOCALIZED_CLASS_NAMES_MALE = { WARLOCK = "Warlock" }
local PROFS = { [1] = { "Mining", 186, 210 }, [2] = { "Blacksmithing", 164, 300 }, [5] = { "Cooking", 185, 80 } }
GetProfessions = function() return 1, 2, nil, nil, 5 end
GetProfessionInfo = function(i) local p = PROFS[i] return p[1], 0, p[3], 300, 0, 0, p[2], 0 end
-- QuestieDB (the suite's helper reads the LibQuestieDB global).
LibQuestieDB = { RequireContract = function() return true end }
-- C_Map: a world spot -> continent 1414 at (0.5, 0.5) -> zone 1443 "Desolace" at (0.3, 0.6).
CreateVector2D = function(x, y) return { GetXY = function() return x, y end } end
C_Map = {
  GetMapPosFromWorldPos = function(_, _, override)
    if override then return override, CreateVector2D(0.3, 0.6) end
    return 1414, CreateVector2D(0.5, 0.5)
  end,
  GetMapInfoAtPosition = function() return { mapID = 1443, name = "Desolace" } end,
}
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
ns.QuestieDB.IsReady = function() return true end
ns.QuestieDB.Quest = function(id)
  if id == 7848 then return { objectivesText = { "Venture to the Molten Core entry portal.", "Return." } } end
end
assert(H.loadAddon(addons, "MyForeverSuite_Attunements"), "pack loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local m = ns.modules.Attunements
local I = m.internal
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(m, "db", db)
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local function plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- Molten Core: giver, QuestieDB text, collect with its source, turn-in.
local mc = I.ChainByKey("mc")
local state, lines, target = I.StepInfo(mc.steps[1], true)
local text = plain(table.concat(lines, "\n"))
check(state == "next", "not started: next")
check(text:find("Get it from: Lothos Riftwaker - Burning Steppes (26.5, 24.5)", 1, true), "giver with zone and spot")
check(text:find("Venture to the Molten Core entry portal. Return.", 1, true), "QuestieDB objective text")
check(text:find("Collect: Core Fragment - Core Fragment 100%, Blackrock Depths", 1, true), "item and where it drops")
check(text:find("Turn in to: Lothos Riftwaker", 1, true), "turn-in")
check(target == "c14387", "click goes to the giver")
log[7848] = "ready"
state, _, target = I.StepInfo(mc.steps[1], true)
check(state == "ready" and target == "c14387", "ready: click goes to the turn-in")
log[7848] = nil

-- Horde Onyxia: kill objectives inside a dungeon, quest started from an item.
local ony = I.ChainByKey("onyH")
local warlord
for _, step in ipairs(ony.steps) do if step[1] == 4903 then warlord = step end end
_, lines = I.StepInfo(warlord, false)
text = plain(table.concat(lines, "\n"))
check(text:find("Kill: Highlord Omokk - Blackrock Spire", 1, true), "kill targets with their dungeon")
check(text:find("Starts from:", 1, true), "starts from an item")
-- Manaclaw only has a world position: placed through C_Map. (Rexxar had one until ForeverDB 2026.12.23 gave him a zone.)
local p = I.Place("c10663")
check(p and p.map == 1443 and p.zone == "Desolace" and math.abs(p.x - 30) < 0.01 and math.abs(p.y - 60) < 0.01,
  "world position placed in its zone")

-- The list: your side's raids, your class's chains, folding.
local items = I.NavItems()
local keys, groups = {}, {}
for _, it in ipairs(items) do
  if it.kind == "group" then groups[it.key] = it else keys[it.key] = it end
end
check(keys.onyH and not keys.onyA, "only your side's Onyxia")
check(groups.class and groups.class.name == "Warlock Quests", "class group named")
local warlockChains, otherClass = 0, false
for k in pairs(keys) do
  if k:find("^warlock") then warlockChains = warlockChains + 1 end
  if k:find("^mage") or k:find("^warrior") then otherClass = true end
end
check(warlockChains > 5 and not otherClass, "your class's chains only: " .. warlockChains)
for _, a in ipairs(I.Chains("class", "H", "WARLOCK")) do
  if a.side == "A" then check(false, "an Alliance chain for a Horde warlock: " .. a.name) break end
end
I.Toggle("class")
local folded = 0
for _, it in ipairs(I.NavItems()) do if it.kind == "entry" and it.key:find("^warlock") then folded = folded + 1 end end
check(folded == 0, "folded group hides its entries")
I.Toggle("class")
check(#I.NavItems() == #items, "unfolds again")

-- Milestones.
local ms = {}
for _, x in ipairs(I.Milestones()) do ms[x.key] = x end
check(ms.level and ms.level.got == 5, "level 58: five of six")
check(ms.kills and ms.kills.value == 6120 and ms.kills.got == 2, "kills from the statistic, with commas")
check(ms.honor and ms.honor.value == nil and ms.honor.got == 0, "a statistic with no value")
check(ms.proftailoring and ms.proftailoring.got == 3 and ms.cooking.value == 80 and ms.cooking.got == 1, "professions")
check(ms.fishing and ms.fishing.value == 0 and ms.firstaid, "secondary professions always listed")
-- Professions from GetProfessions (this client), alongside the old skill list.
check(ms.profmining and ms.profmining.value == 210 and ms.profmining.got == 2, "Mining from GetProfessions")
check(ms.profblacksmithing and ms.profblacksmithing.got == 4, "Blacksmithing 300: all goals")
check(ms.proftailoring and ms.proftailoring.value == 280, "Tailoring from the skill list")
check(ms.profalchemy == nil, "an unlearned profession isn't listed")
check(ms.camped == nil, "an unknown statistic is left out")

-- Save keeps the class chains for the alts list.
I.Save()
local me = db.chars["Me-Tester"]
check(me and #me.classProgress == warlockChains, "class progress saved")
check(table.concat(I.Lines(), "\n"):find("Molten Core", 1, true), "character lines")

-- Dungeons: from QuestieDB's dungeon list and the suite's instances, quests by the dungeon's area.
UnitRace = function() return "Orc", "Orc", 2 end
UnitClass = function() return "Warlock", "WARLOCK", 9 end
local Q = ns.QuestieDB
Q.Dungeons = function()
  return { { areaID = 1581, name = "The Deadmines", spots = { { uiMapID = 1436, x = 0.42, y = 0.72 } } },
    { areaID = 2017, name = "Stratholme", spots = { { uiMapID = 1423, x = 0.27, y = 0.11 } } } }
end
local areaQuests = { [1581] = { 101, 102, 103, 104 } }
local indexed = false
Q.IndexAreas = function() indexed = true return true end
Q.AreasIndexed = function() return indexed end
Q.QuestsInArea = function(area) return areaQuests[area] or {} end
local dq = {
  [101] = { name = "Red Silk Bandanas", level = 17, starters = { npcs = { 900 }, objects = {}, items = {} }, objectivesText = { "Bring 10 bandanas." } },
  [102] = { name = "Collecting Memories", level = 18, starters = { npcs = { 900 }, objects = {}, items = {} } },
  [103] = { name = "Alliance only", level = 18, races = 1 + 4 + 8 + 64, starters = { npcs = {}, objects = {}, items = {} } },
  [104] = { name = "Daily", level = 18, repeatable = true, starters = { npcs = {}, objects = {}, items = {} } },
}
Q.Quest = function(id) return dq[id] end
Q.Npc = function() return { name = "Scout Riell", spawns = { { uiMapID = 1436, x = 0.56, y = 0.47 } } } end
ns.WorldMap.MapName = function() return "Westfall" end
C_Timer = { NewTicker = function(_, fn) local t = { Cancel = function() end } return t end, After = function() end }
I.ResetDungeons()
local ds = I.Dungeons()
local function find(name) for _, d in ipairs(ds) do if d.name == name then return d end end end
local vc = find("The Deadmines")
check(vc and vc.areaID == 1581 and vc.instance and vc.high == 26, "Deadmines from QuestieDB with the suite's levels")
check(find("Zul'Gurub") and find("Zul'Gurub").raid, "raids from the suite's list too")
check(find("The Drowned City") ~= nil, "Forever dungeons listed")
check(not ds[1].raid and ds[#ds].raid, "dungeons first, raids last")
local cards = I.DungeonCards(vc)
check(cards[2].title:find("Finding", 1, true) == nil or not indexed, "indexing note before the index")
Q.IndexAreas(1)
local quests = I.DungeonQuests(vc)
check(#quests == 2, "other faction's and repeatable quests left out: " .. #quests)
done[101] = true
log[102] = "active"
local got, of = I.DungeonProgress(vc)
check(got == 1 and of == 2, "progress counts handed in quests")
cards = I.DungeonCards(vc)
check(cards[1].body:find("Westfall (42.0, 72.0)", 1, true) and cards[1].target[1] == 1436, "entrance with a waypoint")
check(cards[2].title:find("[x]", 1, true) and cards[3].title:find("[>]", 1, true), "done and active quests marked")
check(cards[3].body:find("Scout Riell", 1, true), "who gives the quest")
local strat = I.DungeonCards(find("Stratholme"))
check(strat[1].body:find("Key:", 1, true), "Stratholme shows its key")
local entries = I.DungeonEntries()
check(#entries == #ds and entries[1].sub ~= nil, "list entries for every dungeon")
db.view.selected = "d:The Deadmines"

-- Chains: 102 needs 105 (outside) which needs one of 106 (Alliance) / 107; 101 leads on to 102.
dq[105] = { name = "Find the Scout", level = 15, areaID = 40, prerequisites = { all = {}, any = { 106, 107 } },
  starters = { npcs = { 900 }, objects = {}, items = {} } }
dq[106] = { name = "Alliance start", level = 14, races = 1 + 4 + 8 + 64, prerequisites = { all = {}, any = {} },
  starters = { npcs = {}, objects = {}, items = {} } }
dq[107] = { name = "Horde start", level = 14, prerequisites = { all = {}, any = {} }, starters = { npcs = {}, objects = {}, items = {} } }
dq[101].areaID, dq[101].prerequisites = 1581, { all = {}, any = {} }
dq[102].areaID, dq[102].prerequisites = 1581, { all = { 105, 101 }, any = {} }
local chain = I.Chain(102)
check(table.concat(chain, ",") == "105,107,101,102" or table.concat(chain, ",") == "107,105,101,102",
  "chain in order, the Horde pick of the any-of: " .. table.concat(chain, ","))
check(chain[1] == 107 and chain[2] == 105, "prerequisite before the quest that needs it")
local chains = I.DungeonChains(vc)
check(#chains == 1 and chains[1].last == 102, "101 is part of 102's chain, not shown twice")
cards = I.DungeonCards(vc)
local text = {}
for _, c in ipairs(cards) do text[#text + 1] = c.title end
text = table.concat(text, "\n")
check(text:find("Chain: Collecting Memories (1 of 4)", 1, true), "chain heading with progress")
check(text:find("(outside)", 1, true), "steps outside the dungeon marked")
-- Keys: Workshop Key from a quest chain, Scepter added to the list.
local keyQuests = { [6893] = { name = "Workshop Key", npcDrops = {}, objectDrops = {}, vendors = {}, questRewards = { 107 } } }
Q.Item = function(id) return keyQuests[id] end
local hasScepter = false
for _, k in ipairs(I.keys) do if k[1] == 17191 then hasScepter = k[2] == "Maraudon" end end
check(hasScepter, "Maraudon's Scepter of Celebras added to the keys")
local kc = I.KeyCards(6893)
check(kc[1].title:find("Workshop Key", 1, true) and kc[1].body:find("Gnomeregan", 1, true), "key card says what it opens")
check(#kc == 2 and kc[2].title:find("Horde start", 1, true), "the quest that gives the key")
keyQuests[6893].questRewards = {}
check(I.KeyCards(6893)[2].title:find("doesn't know", 1, true), "unknown source said so")
db.view.selected = "k:6893"

-- Rewards (made-up quest rows, so ForeverDB updates don't break this).
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(id) return ({ [900001] = "Shiny Key", [900002] = "Sword", [900003] = "Shield" })[id] end
C_Reputation = C_Reputation or {}
C_Reputation.GetFactionDataByID = function(id) return id == 529 and { name = "Argent Dawn" } or nil end
-- the harness's BreakUpLargeNumbers is a mock: group digits here
ns.Text.Number = function(n) return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end
local L = ns.L
local rl = I.RewardLines({ xp = 9950, m = 12500, f = { [529] = 200, ["Undercity"] = 25 }, r = { 900001 }, c = { 900002, 900003 } })
local plain = rl[1] and rl[1][2]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
check(#rl == 2 and rl[1][1] == L.ATTUNEMENTS_REWARD, "a reward line and a choice line")
check(plain and plain:find("9,950 XP", 1, true) and plain:find("+200 Argent Dawn", 1, true)
  and plain:find("+25 Undercity", 1, true) and plain:find("Shiny Key", 1, true), "reward: " .. tostring(plain))
check(rl[2] and rl[2][1] == L.ATTUNEMENTS_CHOICE and rl[2][2]:find("Sword", 1, true) and rl[2][2]:find("Shield", 1, true), "choices")
check(#I.RewardLines({}) == 0, "no rewards: no lines")
-- Real data: every attunement quest's reward rows read.
local bad = 0
for _, a in ipairs(I.attunements) do
  for _, step in ipairs(a.steps or {}) do
    local ok = pcall(I.RewardLines, I.quests[step[1]] or {})
    if not ok then bad = bad + 1 end
  end
end
check(bad == 0, "reward lines for every step: " .. bad .. " failed")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
