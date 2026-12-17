-- Checks of Transport Timers' learned timetables: a timing is kept after the fresh one expires,
-- counts repeats of the same timetable, is account-wide per server type, and can be forgotten.
-- Usage: luajit test_transportlearned.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local now = 100000
GetServerTime = function() return now end
GetRealmName = function() return "Forever" end
local sent = {}
C_ChatInfo = { SendAddonMessage = function(prefix, text, channel) sent[#sent + 1] = { prefix, text, channel } return true end,
  RegisterAddonMessagePrefix = function() end }
local clock = 1000
GetTime = function() return clock end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_TransportTimers"), "pack loads")
local m = ns.modules.TransportTimers
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(m, "db", db)
local route, period
for id, r in pairs(ns.Data.TransportRoutes) do
  if r.period then route, period = id, r.period break end
end
check(route, "a route with a period")
check(m.timing(route) == nil, "nothing known yet")
m.learn(route, 12345, now, 1)
db.sightings.NORMAL = { [route] = { ep = 12345, seen = now, tier = 1 } }
check(m.timing(route).tier == 1, "a fresh timing wins")
now = now + 86400 * 3
local t = m.timing(route)
check(t and t.tier == 3 and t.ep == 12345 and t.seen == 100000, "three days later: the learned timing")
m.learn(route, 12345 + period + 2000, now, 1)
check(m.learnedList()[route].times == 2, "the same timetable again counts")
m.learn(route, 12345 + period / 2, now, 2)
check(m.learnedList()[route].times == 1, "a moved timetable starts over")
check(db.learned.NORMAL[route], "kept per server type")
check(not m.perCharacter or not m.perCharacter.learned, "not per character: every character shares it")
GetRealmName = function() return "Forever PvP" end
check(m.timing(route) == nil, "another server type has its own")
local forget
for _, a in ipairs(m.actions) do if a.confirm and a.fn then forget = a end end
rawset(m, "Print", function() end)
forget.fn()
GetRealmName = function() return "Forever" end
check(m.timing(route) == nil or m.timing(route).tier ~= 3, "forgotten")

-- Sharing learned timetables: own ones go out on our prefix, at most every 15 minutes a channel.
db.share, db.shareLearned = true, true
wipe(db.learned)
m.learn(route, 12345, now, 1)
check(m.sendLearned("GUILD") == 1, "one message to the guild")
local msg = sent[#sent]
check(msg and msg[1] == "MFS_TT" and msg[2]:sub(1, 2) == "L|" and msg[3] == "GUILD", "on our own prefix")
check(m.sendLearned("GUILD") == 0, "not again within 15 minutes")
clock = clock + 901
check(m.sendLearned("GUILD") == 1, "again after 15 minutes")
check(m.sendLearned("YELL") == 0 and m.sendLearned(nil) == 0, "never to strangers")
-- Taken in by someone who has no timing for the route.
local text = msg[2]
wipe(db.learned)
m.onLearnedMessage(text, "Friend-Forever")
local got = m.learnedList()[route]
check(got and got.ep == 12345 and got.shared == "Friend" and got.tier == 3, "a friend's timetable fills the gap")
clock = clock + 901
local before = #sent
m.sendLearned("PARTY")
check(#sent == before, "one you were sent isn't passed on")
-- Your own timing is never replaced by a shared one.
wipe(db.learned)
m.learn(route, 99999, now, 1)
m.onLearnedMessage(text, "Friend-Forever")
check(m.learnedList()[route].ep == 99999, "your own timing stays")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
