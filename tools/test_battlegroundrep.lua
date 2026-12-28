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
-- hours from the faction's full-cost rate: 1299 rep over 900+1800+1800 s plus 3 x 2 min between matches
check(hours and math.abs(hours - 300 / (1299 / (4860 / 3600))) < 0.001, "hours from the faction rate: " .. tostring(hours))
-- no saved match gave the faction rep: today's pace
local _, _, paced = m.Outlook(890, 2700, 3000, {}, today)
check(paced and math.abs(paced - 1) < 0.001, "hours at today's pace without history: " .. tostring(paced))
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
-- no start times: each match also costs the default 2 minutes before it
check(math.floor(per[1].perHour + 0.5) == 3882, "rep per hour with time between matches: " .. tostring(per[1].perHour))
check(per[2].name == "Warsong Gulch" and math.floor(per[2].perHour + 0.5) == 750, "then Warsong Gulch")
check(per[3].perHour == 0, "matches without rep last")
-- Measured gaps: 5 min and 7 min between matches, a 3 h break ignored (gets the median 6 min).
local t = 1000000
local timed = {
  { zone = "Alterac Valley", bg = true, start = t, seconds = 1200, result = "win", gains = { [729] = 1200 } },
  { zone = "Alterac Valley", bg = true, start = t + 1200 + 300, seconds = 1200, result = "win", gains = { [729] = 1200 } },
  { zone = "Alterac Valley", bg = true, start = t + 2700 + 420, seconds = 1200, result = "loss", gains = { [729] = 600 } },
  { zone = "Alterac Valley", bg = true, start = t + 4320 + 3 * 3600, seconds = 1200, result = "win", gains = { [729] = 1200 } },
  { zone = "Alterac Valley", bg = true, start = t + 20000, seconds = 30, result = "loss", gains = {} },
}
per = m.ByBattleground(timed)
check(per[1].matches == 4, "a match under a minute isn't counted: " .. per[1].matches)
-- 4200 rep over 4 x 20 min + 5 + 7 + 6 (+ the first match's median 6) = 104 min
check(math.floor(per[1].perHour + 0.5) == 2423, "measured gaps: " .. tostring(per[1].perHour))
check(per[1].gap == 360, "typical gap: " .. tostring(per[1].gap))
local rate, n = m.FactionRate(729, timed)
check(n == 4 and math.floor(rate + 0.5) == 2423, "faction rate: " .. tostring(rate))
local left, _, hours = m.Outlook(729, 5000, 6000, timed, { gains = {}, seconds = 0 })
check(left == 1000 and hours and math.abs(hours - 1000 / rate) < 1e-9, "hours from the faction rate")
-- Experience
check(m.XPGained({ level = 30, xp = 1000, max = 5000 }, { level = 30, xp = 3500, max = 5000 }) == 2500, "xp in one level")
check(m.XPGained({ level = 30, xp = 4000, max = 5000 }, { level = 31, xp = 700, max = 5400 }) == 1700, "xp across a level-up")
check(m.XPGained({ level = 30, xp = 4000, max = 5000 }, { level = 33, xp = 0, max = 6000 }) == nil, "two levels: unknown")
check(m.XPGained(nil, { level = 30, xp = 1, max = 2 }) == nil, "no start: unknown")
timed[1].xp, timed[2].xp, timed[3].xp = 3000, 3000, 1500
per = m.ByBattleground(timed)
-- 7500 XP over the first three matches' full cost: 1560 + 1500 + 1620 s = 78 min
check(math.floor(per[1].xpPerHour + 0.5) == 5769, "xp per hour: " .. tostring(per[1].xpPerHour))
local xl, xm, xh = m.XPOutlook({ level = 30, xp = 1000, max = 11000 }, timed)
check(xl == 10000 and xm == 4 and math.abs(xh - 10000 / per[1].xpPerHour) < 1e-9, "next level: " .. tostring(xm) .. " " .. tostring(xh))
check(select(2, m.XPOutlook({ level = 30, xp = 0, max = 100 }, old)) == nil, "no xp saved: no estimate")
m:OnDisable()

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
