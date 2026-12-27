-- Checks of the shared quest availability: reputation, breadcrumbs, skipped follow-ups, parent
-- quests, Questie's own check, and quests the server doesn't have (asked once, kept per build).
-- Usage: luajit test_questdoable.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local done, log, asked = {}, {}, {}
C_QuestLog = {
  IsQuestFlaggedCompleted = function(id) return done[id] == true end,
  GetLogIndexForQuestID = function(id) return log[id] and 1 or nil end,
  GetTitleForQuestID = function() return nil end,
  RequestLoadQuestByID = function(id) asked[#asked + 1] = id end,
}
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Warrior", "WARRIOR", 1 end
UnitLevel = function() return 30 end
UnitQuestTrivialLevelRange = function() return 8 end
GetBuildInfo = function() return "1.60.1", "71427" end
local rep = { [529] = 3500 }
C_Reputation = { GetFactionDataByID = function(id) return rep[id] and { currentStanding = rep[id] } or nil end }
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end, NewTicker = function() return { Cancel = function() end } end }
local doable = {}
QuestieLoader = { ImportModule = function(_, name)
  if name == "QuestieDB" then return { IsDoable = function(id) if doable[id] == nil then return true end return doable[id] end } end
  if name == "QuestieCorrections" then return { hiddenQuests = { [77] = true } } end
end }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local Q = ns.QuestieDB
local function quest(extra)
  local q = { name = "A Quest", level = 30, requiredLevel = 20, races = 0, classes = 0, repeatable = false,
    starters = { npcs = {}, objects = {}, items = {} }, finishers = { npcs = {}, objects = {} },
    prerequisites = { all = {}, any = {} }, exclusiveTo = {} }
  for k, v in pairs(extra or {}) do q[k] = v end
  return q
end
Q.HasRace = function() return true end
Q.HasClass = function() return true end
local function avail(id, q)
  local kind, why = Q.Availability(id, q)
  return kind or why
end
-- The server answers: unknown first (asked once), then kept.
check(avail(10, quest()) == "available", "unknown to the server yet: still available to the check")
check(#asked == 1 and asked[1] == 10, "the server was asked once")
avail(10, quest())
check(#asked == 1, "not asked twice while waiting")
local fired = 0
Q.OnQuestsChecked(function() fired = fired + 1 end)
Q.Answered(10, false)
for _, fn in ipairs(timers) do fn() end
check(fired == 1, "listeners told once the answer came")
check(Q.Exists(10) == false and avail(10, quest()) == "missing", "the server doesn't have it: not available")
check(MyForeverSuiteDB.questExists.build == "71427" and MyForeverSuiteDB.questExists.ids[10] == false, "answer kept for this build")
Q.Exists(11)
Q.Answered(11, true)
check(Q.Exists(11) == true, "the server has it")
check(Q.Exists(12, true) == nil and #asked == 2, "no-ask mode doesn't ask")
-- Reputation.
check(avail(20, quest({ minRep = { id = 529, value = 3000 } })) == "available", "enough reputation")
check(avail(21, quest({ minRep = { id = 529, value = 9000 } })) == "reputation", "not enough reputation")
check(avail(22, quest({ minRep = { id = 999, value = 0 } })) == "reputation", "a faction you haven't met")
check(avail(23, quest({ maxRep = { id = 529, value = 3000 } })) == "reputation", "too much reputation")
-- Breadcrumb, follow-up, parent.
done[500] = true
check(avail(30, quest({ breadcrumbFor = 500 })) == "excluded", "breadcrumb to a quest you've done")
check(avail(31, quest({ next = 500 })) == "excluded", "follow-up already done")
-- Further along the chain: 33 -> 34 -> 35 -> 500 (done).
local realQuest = Q.Quest
local chain = { [34] = quest({ next = 35 }), [35] = quest({ next = 500 }) }
Q.Quest = function(id) return chain[id] end
check(avail(33, quest({ next = 34 })) == "excluded", "a later quest of the chain is done")
chain[35] = quest({ next = 600 })
check(avail(33, quest({ next = 34 })) == "available", "nothing later in the chain done")
Q.Quest = realQuest
check(avail(32, quest({ parent = 501 })) == "parent", "parent quest not in the log")
log[501] = true
check(avail(32, quest({ parent = 501 })) == "available", "parent quest in the log")
-- Questie's own check, and its hidden list.
doable[40] = false
check(avail(40, quest()) == "hidden", "Questie says it can't be done")
check(Q.Hidden(77) == true and Q.Hidden(78) == false, "Questie's hidden quests")
-- Without Questie: the copied lists (Generated/QuestHidden.lua) and the holiday dates.
local today
C_DateAndTime = { GetCurrentCalendarTime = function() return today end }
local function on(y, m, d, h) today = { year = y, month = m, monthDay = d, hour = h or 12, minute = 0 } end
on(2026, 7, 1)
check(Q.SuiteHidden(787) == true, "a quest that isn't in the game is hidden")
check(Q.SuiteHidden(783) == false, "a normal quest isn't hidden")
check(Q.SuiteHidden(7062) == true, "Winter Veil quest hidden in July")
on(2026, 12, 16)
check(Q.SuiteHidden(7062) == false, "Winter Veil quest shown on 16 December")
on(2027, 1, 1)
check(Q.SuiteHidden(7062) == false, "Winter Veil quest shown on 1 January (over New Year)")
on(2027, 1, 3)
check(Q.SuiteHidden(7062) == true, "Winter Veil over on 3 January")
-- Questie's event table gives the start hour (06:00 since its late-2026 update).
on(2026, 12, 15, 5)
check(Q.SuiteHidden(7062) == true, "Winter Veil not started before 06:00 on 15 December")
-- Darkmoon Faire: 1 December 2026 is a Tuesday, so the faire runs Monday 7th 04:00 to Monday 14th 04:00.
on(2026, 12, 6)
check(not Q.HolidayOn("Darkmoon Faire"), "no faire on the 6th")
on(2026, 12, 7, 3)
check(not Q.HolidayOn("Darkmoon Faire"), "faire not open before 04:00 on the 7th")
on(2026, 12, 10)
check(Q.HolidayOn("Darkmoon Faire"), "faire on the 10th")
on(2026, 12, 14, 5)
check(not Q.HolidayOn("Darkmoon Faire"), "faire over after 04:00 on the 14th")
check(not Q.HolidayOn("Brewfest"), "Brewfest isn't in classic")
for _, e in ipairs(H.errors) do print("ERROR " .. e) end
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
