-- Checks of the QuestXPBar module: quest XP counting, bar spans, drawing, tooltip.
-- Usage: luajit test_questxp.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
local W = { xp = 1000, max = 4000, quests = {} }
UnitXP = function() return W.xp end
UnitXPMax = function() return W.max end
IsXPUserDisabled = function() return false end
BreakUpLargeNumbers = function(n) return tostring(n) end
GetQuestLogRewardXP = function(id) return W.quests[id] and W.quests[id].xp end
C_QuestLog = {
  GetNumQuestLogEntries = function() return #W.order end,
  GetQuestIDForLogIndex = function(i) return W.order[i] end,
  ReadyForTurnIn = function(id) return W.quests[id] and W.quests[id].ready or false end,
}
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
H.errors = {}
H.loadAddon(addons, "MyForeverSuite_QuestXPBar")
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
check("pack loads", #H.errors == 0, table.concat(H.errors, " | "))
local m = ns.modules.QuestXPBar
local db = {}
for k, v in pairs(m.defaults) do db[k] = v end
m.db, m.enabled = db, true

W.quests = { [1] = { xp = 500, ready = true }, [2] = { xp = 300, ready = false }, [3] = { xp = 200, ready = true },
  [4] = { xp = 0, ready = true } }
W.order = { 0, 1, 2, 3, 4 }
m.count()
check("ready XP summed", m.quests.ready == 700 and m.quests.readyCount == 2, m.quests.ready)
check("open XP summed", m.quests.open == 300 and m.quests.openCount == 1, m.quests.open)
local from, readyTo, openTo, levels = m.spans(1000, 4000)
check("ready span 0.25..0.425", from == 0.25 and math.abs(readyTo - 0.425) < 1e-9, readyTo)
check("open span to 0.5", math.abs(openTo - 0.5) < 1e-9, openTo)
check("no level-up", not levels)
db.inProgress = false
local _, r2, o2 = m.spans(1000, 4000)
check("unfinished hidden when off", o2 == r2)
db.inProgress = true
local _, r3, o3, lv = m.spans(3500, 4000)
check("capped at bar end, level-up flagged", r3 == 1 and o3 == 1 and lv)
local f4, r4, o4 = m.spans(1000, 4000, 400)
check("quests start after rested XP", f4 == 0.35 and math.abs(r4 - 0.525) < 1e-9 and math.abs(o4 - 0.6) < 1e-9, r4)
local f5, r5 = m.spans(1000, 4000, 9000)
check("rested past the bar leaves no room", f5 == 1 and r5 == 1)
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
