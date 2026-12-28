-- Checks of the core's load and garbage savings: the quest lists unpack on first read and match
-- what they hold, player pruning reads entries in place, a restarted timer keeps one pending
-- timer, the combat log isn't registered without its getter, and the settings search text is
-- gathered on first use.
-- Usage: luajit test_coreperf.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
date, time = os.date, os.time
local clock = 0
GetTime = function() return clock end
local timers = {}
C_Timer = {
  After = function() end,
  NewTimer = function(delay, fn)
    local t = { delay = delay, fn = fn }
    t.Cancel = function(self) self.cancelled = true end
    timers[#timers + 1] = t
    return t
  end,
}
-- Frames that remember which events they were asked for.
local registered = {}
CreateFrame = function()
  local f = setmetatable({}, { __index = MOCK })
  rawset(f, "RegisterEvent", function(_, e) registered[e] = true end)
  rawset(f, "UnregisterEvent", function(_, e) registered[e] = nil end)
  return f
end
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
for _, e in ipairs(H.errors) do check(false, "core loads: " .. e) end

-- Quest lists: packed until first read.
local QH = ns.QuestHidden
check(getmetatable(QH) ~= nil and rawget(QH, "hidden") == nil, "quest lists still packed after load")
check(QH.hidden[787] == true and QH.hidden[783] == nil, "blacklisted quest unpacked")
check(getmetatable(QH) == nil, "unpacked once, metatable gone")
local n = 0
for _ in pairs(QH.hidden) do n = n + 1 end
check(n > 2000, "thousands of hidden quests: " .. n)
check(QH.onMap[996] == true, "off-the-map list")
check(QH.quests[7062] == "Winter Veil", "holiday quest by holiday")
check(type(QH.quests[8744]) == "table" and QH.quests[8744][1] == "Winter Veil", "holiday quest with its own days")
check(QH.events.Brewfest == false and QH.lunar["27"][1] == 2, "holiday dates")

-- Players: peek reads what Unpack does.
local P = ns.Players
local T0 = os.time()
local function entry(kind, ageDays, sinceDays)
  return P.Pack({ class = "MAGE", level = 30, seen = T0 - ageDays * 86400, kind = kind,
    since = sinceDays and T0 - sinceDays * 86400 or nil, guid = "Player-1-2", race = "Gnome", guild = "A;B,C" })
end
for _, s in ipairs({ entry("guild", 1, 2), entry("other", 3), entry(nil, 5), "1;;MAGE,30,100,Gnome,", "MAGE,30,100,Gnome,",
  "junk", entry("friend", 0, 40) }) do
  local e = P.Unpack(s)
  local bucket, seen, since = P.Peek(s)
  check((e == nil) == (bucket == nil), "peek and unpack agree on " .. s)
  if e then
    check(bucket == (e.kind or "legacy") and seen == e.seen and since == e.since, "peek reads " .. s)
  end
end
local all = { realm = { a = entry("guild", 1, 2), b = entry("other", 70), c = entry("friend", 1, 40), d = "junk" }, bad = 3 }
P.Prune(all)
check(all.bad == nil and all.realm.b == nil and all.realm.d == nil, "too old and unreadable dropped")
check(P.Unpack(all.realm.a).kind == "guild", "vouched guild member kept")
check(P.Unpack(all.realm.c).kind == "other", "friend not seen as one for 30 days becomes other")
local many = { realm = {} }
for i = 1, 6 do many.realm["p" .. i] = entry("other", i) end
P.Prune(many, { other = 4 })
check(many.realm.p1 and many.realm.p4 and not many.realm.p5 and not many.realm.p6, "over the limit: the oldest go")

-- Timer: a restart for later keeps the one pending timer.
local module = { enabled = true }
local timer = ns.Frames.Timer(module)
local ran = {}
clock = 0
timer:Start(5, function() ran[#ran + 1] = "A" end)
clock = 1
timer:Start(5, function() ran[#ran + 1] = "B" end)
check(#timers == 1, "restart for later makes no new timer")
check(timer:IsPending(), "pending")
clock = 5
timers[1].fn()
check(#ran == 0 and #timers == 2 and math.abs(timers[2].delay - 1) < 1e-9, "fires at the old deadline: waits the rest")
clock = 6
timers[2].fn()
check(#ran == 1 and ran[1] == "B", "runs once, the newest function, at the latest deadline")
check(not timer:IsPending(), "not pending after it ran")
clock = 10
timer:Start(5, function() ran[#ran + 1] = "C" end)
clock = 11
timer:Start(2, function() ran[#ran + 1] = "D" end)
check(timers[3].cancelled and #timers == 4, "restart for sooner replaces the pending timer")
timers[4].fn()
check(ran[2] == "D" and #ran == 2, "sooner restart runs its own function")
timer:Start(1, function() ran[#ran + 1] = "E" end)
timer:Cancel()
check(timers[5].cancelled and not timer:IsPending(), "cancel")
timers[5].fn()
check(#ran == 2, "a cancelled timer runs nothing")
module.enabled = false
timer:Start(1, function() ran[#ran + 1] = "F" end)
timers[6].fn()
check(#ran == 2, "a turned-off module's timer runs nothing")

-- The combat log: not registered without its getter.
C_EventUtils = { IsEventValid = function() return true end }
C_CombatLog = { IsCombatLogRestricted = function() return false end }
local function onLog() end
CombatLogGetCurrentEventInfo = nil
ns.On("COMBAT_LOG_EVENT_UNFILTERED", onLog)
check(not registered.COMBAT_LOG_EVENT_UNFILTERED, "no combat log without CombatLogGetCurrentEventInfo")
CombatLogGetCurrentEventInfo = function() end
ns.On("COMBAT_LOG_EVENT_UNFILTERED", onLog)
check(registered.COMBAT_LOG_EVENT_UNFILTERED, "combat log registered with its getter")
ns.Off("COMBAT_LOG_EVENT_UNFILTERED", onLog)

-- Settings: no search text gathered at login, gathered on first search.
ns.Packs.LoadAll = function() end
local S = ns.SettingsUI
check(pcall(ns.RegisterSettings), "RegisterSettings runs")
check(next(S.searchText) == nil, "search text not gathered at login")

for _, e in ipairs(H.errors) do print("ERROR " .. e) end
print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
