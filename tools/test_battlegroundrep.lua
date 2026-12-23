-- Checks of the Battleground Reputation module: gains between snapshots, today's totals, the
-- outlook to the next standing, the chat-gain pattern, and a whole match from entering to leaving.
-- Usage: luajit test_battlegroundrep.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
date, time = os.date, os.time
FACTION_STANDING_INCREASED = "Reputation with %s increased by %d."
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_BattlegroundRep"), "pack loads")
local m = ns.modules.BattlegroundRep
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(m, "db", db)

check(m.number(12345) == "12,345" and m.number(-1500) == "-1,500" and m.number(999) == "999", "number grouping")
check(m.clock(65) == "1:05" and m.clock(3725) == "1:02:05", "clock")
local g = m.Gains({ [890] = 100, [509] = 50 }, { [890] = 160, [509] = 50, [730] = 10 })
check(g[890] == 60 and g[509] == nil and g[730] == nil, "gains only for changed, known factions")
check(m.Total({ a = 60, b = 15 }) == 75, "total")

local t0 = os.time()
local history = {
  { start = t0 - 86400 * 2, seconds = 900, gains = { [890] = 999 } },
  { start = t0, seconds = 1800, gains = { [890] = 100 } },
  { start = t0, seconds = 1800, gains = { [890] = 200, [509] = 40 } },
}
local today = m.Today(history, t0)
check(today.matches == 2 and today.seconds == 3600, "today's matches and time")
check(today.gains[890] == 300 and today.gains[509] == 40, "today's gains")
local left, matches, hours = m.Outlook(890, 2700, 3000, history, today)
check(left == 300, "rep left")
-- average over the matches that gave rep: (999+100+200)/3 = 433 → 1 match
check(matches == 1, "matches left: " .. tostring(matches))
check(hours and math.abs(hours - 1) < 0.001, "hours at today's pace: " .. tostring(hours))
check(m.Outlook(890, 3000, 3000, history, today) == nil, "nothing left at the top")

local pattern = m.gainPattern()
local name, amount = ("Reputation with Darkspear Raiders increased by 35."):match(pattern)
check(name == "Darkspear Raiders" and amount == "35", "chat gain parsed: " .. tostring(name))

-- A whole match.
local rep = { [890] = 1000, [509] = 500, [730] = 200 }
C_Reputation = { GetFactionDataByID = function(id)
  if rep[id] then return { name = "F" .. id, reaction = 5, currentStanding = rep[id],
    currentReactionThreshold = 0, nextReactionThreshold = 3000 } end
end, GetNumFactions = function() return 0 end }
UnitFactionGroup = function() return "Alliance" end
local inside = true
IsInInstance = function() return inside, inside and "pvp" or "none" end
-- While loading, the zone text is still the city you queued from; the instance knows better.
GetRealZoneText = function() return "Orgrimmar" end
GetInstanceInfo = function() if inside then return "Warsong Gulch", "pvp" end return "Orgrimmar", "none" end
local winnerSide
GetBattlefieldWinner = function() return winnerSide end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local printed = {}
rawset(m, "Print", function(_, text) printed[#printed + 1] = text end)
local shown
local realShow = m.show
-- The window itself is UI: just record what it was asked to show.
local handlers = {}
rawset(m, "On", function(_, event, fn) handlers[event] = fn end)
m:OnEnable()
check(handlers.PLAYER_ENTERING_WORLD and handlers.UPDATE_BATTLEFIELD_STATUS, "events registered")
rep[890] = 1100
winnerSide = 1
handlers.UPDATE_BATTLEFIELD_STATUS()
check(#timers == 1, "finish is delayed for the win bonus")
rep[890] = 1160
local ok, err = pcall(timers[1])
check(ok, "finish runs: " .. tostring(err))
check(#db.history == 1, "match saved")
local rec = db.history[1]
check(rec and rec.result == "win" and rec.gains[890] == 160 and rec.zone == "Warsong Gulch", "match record")
check(#printed == 1 and printed[1]:find("+160", 1, true), "chat line: " .. tostring(printed[1]))
rep[509] = 530
inside = false
ok, err = pcall(handlers.PLAYER_ENTERING_WORLD)
check(ok, "leaving runs: " .. tostring(err))
check(#db.history == 1 and db.history[1].gains[509] == 30, "late rep updates the same entry")
check(#printed == 1, "no second chat line")
db.keep = 10
for i = 1, 12 do
  inside = true; handlers.PLAYER_ENTERING_WORLD(); inside = false; handlers.PLAYER_ENTERING_WORLD()
end
check(#db.history == 10, "history trimmed to the kept count: " .. #db.history)
-- Rep per battleground; older matches, saved with the zone you queued from, are named by faction.
local old = {
  { zone = "Orgrimmar", seconds = 900, result = "win", gains = { [729] = 1500, [76] = 100 } },
  { zone = "Orgrimmar", seconds = 900, result = "loss", gains = { [729] = 600 } },
  { zone = "Orgrimmar", seconds = 480, result = "loss", gains = {} },
  { zone = "Warsong Gulch", bg = true, seconds = 1800, result = "win", gains = { [889] = 400 } },
}
check(m.Where(old[1]) == "Alterac Valley", "an old match named by its faction")
check(m.Where(old[4]) == "Warsong Gulch", "a new match keeps its battleground")
check(m.Where(old[3]) ~= "Orgrimmar", "no rep, no guess: not the city")
local per = m.ByBattleground(old)
check(per[1].name == "Alterac Valley" and per[1].matches == 2 and per[1].wins == 1, "Alterac Valley first")
check(math.floor(per[1].perHour + 0.5) == 4400, "rep per hour: " .. tostring(per[1].perHour))
check(per[2].name == "Warsong Gulch" and math.floor(per[2].perHour + 0.5) == 800, "then Warsong Gulch")
check(per[3].perHour == 0, "matches without rep last")
m:OnDisable()

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
