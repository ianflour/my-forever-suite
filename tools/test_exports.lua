-- Checks of AI Export and WoWSims Export: the sim's JSON (talent string, spec and page, items, race), and the
-- AI text's sections, with a fake character.
-- Usage: luajit test_exports.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local links = {
  [1] = "|cff0070dd|Hitem:10001:0:0:0:0:0:0:0:20|h[Test Helm]|h|r",
  [16] = "|cnIQ4:|Hitem:10002:1900:0:0:0:0:-12:0:20|h[Test Sword]|h|r",
}
UnitGUID = function() return "Player-1-0000ABCD" end
GetPlayerInfoByGUID = function() return "Paladin", "PALADIN", "Human", "Human", 0, "Ford", "" end
UnitFullName = function() return "Ford", "Bronco" end
GetRealmName = function() return "Forever" end
UnitRace = function() return "Human", "Human" end
UnitFactionGroup = function() return "Alliance" end
UnitLevel = function() return 20 end
UnitName = function() return "Ford" end
UnitClass = function() return "Paladin", "PALADIN" end
GetInventoryItemLink = function(_, slot) return links[slot] end
GetProfessions = function() return 1, 2 end
GetProfessionInfo = function(i) if i == 1 then return "Mining", 0, 150, 225, 0, 0, 186 end return "Blacksmithing", 0, 120, 150, 0, 0, 164 end
C_Item = { GetItemInfo = function(link) return link:match("%[(.-)%]"), link, 3, 25 end }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_WoWSimsExport"), "WoWSimsExport loads")
assert(H.loadAddon(addons, "MyForeverSuite_AIExport"), "AIExport loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local W = ns.modules.WoWSimsExport.internal
local A = ns.modules.AIExport

-- Talents: ret paladin, 5 points in the first Retribution talent, 2 in the third.
local ret = W.TREES.PALADIN[3]
ns.Talents.Entries = function()
  return { { definitionID = ret[1], name = "Benediction", rank = 5, max = 5 }, { definitionID = ret[3], name = "Improved Judgement", rank = 2, max = 2 },
    { definitionID = W.TREES.PALADIN[1][2], name = "Spiritual Focus", rank = 0, max = 5 } }
end
local s, pts = W.TalentString("PALADIN", W.Ranks())
check(s == "--502", "talent string trims each tree and keeps empty trees: " .. s)
check(pts[3] == 7, "points per tree")
check(W.Spec("PALADIN", pts, W.Ranks()) == "retribution" and W.Page("PALADIN", "retribution") == "paladin/retribution", "spec and sim page")
check(W.Page("PRIEST", "holy_disc") == "priest/healer" and W.Page("WARRIOR", "fury") == "warrior/dps", "shared pages by role")
check(W.Race("Scourge") == "Undead" and W.Race("Skyborne", "Skyborne", "Horde") == "WindshaperSkyborne", "race names")
local item = W.Item(links[16])
check(item and item.id == 10002 and item.enchant == 1900 and item.random_suffix == -12, "item from a colored link")
local c, page = W.Character()
local json = W.JSON(c)
check(json:find('"flavor":"forever"', 1, true) and json:find('"talents":"--502"', 1, true), "JSON fields")
check(json:find('"items":[{"id":10001},null,', 1, true) ~= nil, "items in sim slot order with nulls: " .. json:sub(1, 400))
check(json:find('"professions":[{"level":150,"name":"Mining"},{"level":120,"name":"Blacksmithing"}]', 1, true) ~= nil, "professions")
check(json:find('"name":"Ford Bronco"', 1, true) ~= nil, "Forever full name")

-- AI text.
local db = {}
for k, v in pairs(A.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(A, "db", db)
ns.Talents.Tabs = function() return { { groupID = 1, name = "Retribution", spent = 7 } } end
local text = A.internal.Text("What should I upgrade?")
check(text:find("WoW: Forever", 1, true) and text:find("## Equipped items", 1, true) and text:find("## Talents", 1, true), "AI text sections")
check(text:find("**Head:** Test Helm", 1, true) and text:find("item 10002, enchant 1900", 1, true), "AI item lines")
check(text:find("Mining 150/225", 1, true) and text:find("What should I upgrade?", 1, true), "professions and question")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
