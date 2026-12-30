-- Checks of the battleground helpers: Battleground Timers (captures from messages, learned
-- capture times, Arathi Basin prediction, flag return, spirit healer), Flag Carriers (who carries
-- what), Queue Helper (waits, the ready alert, the countdown) and Battleground Reputation's honor.
-- Usage: luajit test_pvp.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
date, time = os.date, os.time
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  print((ok and "ok   " or "FAIL ") .. what)
  if not ok then fails = fails + 1 end
end
local function load(name)
  assert(H.loadAddon(addons, "MyForeverSuite_" .. name), name .. " loads")
  local m = ns.modules[name]
  local db = {}
  for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
  rawset(m, "db", db)
  return m, m.internal
end

-- Battleground Timers.
local bt, BT = load("BattlegroundTimers")
local clockNow, where = 1000, "Arathi Basin"
GetTime = function() return clockNow end
GetInstanceInfo = function() return where, "pvp" end
check(BT.Message("Bob has assaulted the stables!", "Horde") == "start", "an assault starts a capture")
local c = BT.captures.stables
check(c and c.side == "Horde" and c.ends == 1060, "Arathi Basin: one minute, the side that assaulted")
clockNow = 1063
check(BT.Message("The Horde has taken the stables!", "Horde") == "taken" and not BT.captures.stables, "taken: the timer ends")
check(bt.db.durations["Arathi Basin"] == 63, "the real capture time is learned")
BT.Message("Ann has assaulted the mine!", "Alliance")
check(BT.captures.mine.ends == 1063 + 63, "the next capture uses the learned time")
BT.Message("Bob has defended the mine!", "Horde")
check(not BT.captures.mine and bt.db.durations["Arathi Basin"] == 63, "defended: no time learned")
where = "Alterac Valley"
BT.Message("Iceblood Tower is under attack!  If left unchecked, the Alliance will destroy it!", nil)
c = BT.captures["iceblood tower"]
check(c and c.side == "Alliance" and c.ends == 1063 + 301, "Alterac Valley: 301 s on Forever, side from the text")
BT.Message("Iceblood Tower was destroyed by the Alliance!", nil)
check(not BT.captures["iceblood tower"], "destroyed: the timer ends")
BT.Message("The Stormpike Aid Station is under attack!  If left unchecked, the Horde will capture it!", nil)
check(BT.captures["stormpike aid station"] ~= nil, "\"The\" left off a graveyard's name")
-- Defenders win a node back: the timer ends, but no capture time is learned from it.
clockNow = 1100
BT.Message("Stonehearth Bunker is under attack!  If left unchecked, the Horde will destroy it!", nil)
clockNow = 1150
BT.Message("Stonehearth Bunker was taken by the Alliance!", nil)
check(not BT.captures["stonehearth bunker"] and bt.db.durations["Alterac Valley"] == nil, "retaken by the defenders: nothing learned")
-- A real capture by the side that started it is learned.
BT.Message("Frostwolf Graveyard is under attack!  If left unchecked, the Alliance will capture it!", nil)
clockNow = 1150 + 245
BT.Message("The Frostwolf Graveyard was taken by the Alliance!", nil)
check(bt.db.durations["Alterac Valley"] == 245, "Alterac Valley: the real capture time is learned")
-- The map's timers: a node being captured that no message named is added, a known one corrected.
local pois = { [1] = { name = "Iceblood Graveyard", left = 100 }, [2] = { name = "The Stormpike Aid Station", left = 30 } }
C_AreaPoiInfo = {
  GetAreaPOIForMap = function() return { 1, 2 } end,
  GetAreaPOISecondsLeft = function(id) return pois[id].left end,
  GetAreaPOIInfo = function(_, id) return { name = pois[id].name, areaPoiID = id } end,
}
C_Map = C_Map or {}
C_Map.GetBestMapForUnit = function() return 91 end
BT.mapTimers()
c = BT.captures["iceblood graveyard"]
check(c and c.ends == clockNow + 100 and c.fromMap, "map: a capture nobody announced is added")
check(BT.captures["stormpike aid station"].ends == clockNow + 30, "map: a known capture gets the map's time")
clockNow = clockNow + 100
BT.Message("Iceblood Graveyard was taken by the Alliance!", nil)
check(bt.db.durations["Alterac Valley"] == 245, "map-only capture: its time isn't learned")
-- Forever: no countdown on the map, the node's icon turns to its "In Conflict" one.
bt.db.durations["Alterac Valley"] = nil
for k in pairs(BT.captures) do BT.captures[k] = nil end
local icons = { [10] = 999, [11] = 998 } -- slot -> areaPoiID shown (999/998: normal icons)
local names = { [10] = "Stonehearth Bunker", [11] = "Snowfall Graveyard" }
C_AreaPoiInfo = {
  GetAreaPOIForMap = function() return { 10, 11 } end,
  GetAreaPOIInfo = function(_, slot) return { name = names[slot], areaPoiID = icons[slot] } end,
}
icons[11] = 1387 -- already contested when you arrive: start unknown, no timer
GetInstanceInfo = function() return "Orgrimmar", "none" end
BT.mapTimers() -- out of the battleground: the map's state is forgotten
GetInstanceInfo = function() return where, "pvp" end
BT.mapTimers()
check(next(BT.captures) == nil, "first look at the map: nothing started")
icons[10] = 1391 -- Horde starts on Stonehearth Bunker
BT.mapTimers()
c = BT.captures["stonehearth bunker"]
check(c and c.side == "Horde" and c.ends == clockNow + 301, "icon turns In Conflict: 301 s timer, Horde")
check(BT.captures["snowfall graveyard"] == nil, "a capture running on arrival gets no timer")
icons[10] = 999
BT.mapTimers()
check(BT.captures["stonehearth bunker"] == nil, "icon back to normal: timer gone")
-- Posting in instance chat, like BigWigs: only while the game allows addon chat.
local sent, lockdown = {}, false
C_ChatInfo = {
  SendChatMessage = function(text, kind) sent[#sent + 1] = kind .. ":" .. text end,
  InChatMessagingLockdown = function() return lockdown end,
}
C_Timer = { After = function(_, fn) fn() end }
GetGameTime = function() return 21, 30 end
FACTION_HORDE, FACTION_ALLIANCE = "Horde", "Alliance"
rawset(bt, "enabled", true)
bt.db.announce = true
icons[10] = 1391
BT.mapTimers()
check(#sent == 1 and sent[1] == "INSTANCE_CHAT:Stonehearth Bunker: Horde capture in 5:01 (falls ~21:36)", "posted on its own: " .. tostring(sent[1]))
BT.announce("stonehearth bunker")
check(#sent == 1, "posted once")
BT.announce("stonehearth bunker", true)
check(#sent == 2, "a click posts it again")
icons[10] = 999
BT.mapTimers()
-- chat locked: nothing sent, a click shows the line to copy
local okEnable, errEnable = pcall(BT.build)
check(okEnable, "panel builds: " .. tostring(errEnable))
lockdown = true
icons[10] = 1391
BT.mapTimers()
check(#sent == 2, "chat locked: not posted")
BT.announce("stonehearth bunker", true)
check(#sent == 2 and BT.copyLine() == "/i Stonehearth Bunker: Horde capture in 5:01 (falls ~21:36)", "chat locked: a click shows the line to copy")
local postText = BT.PostText()
check(postText == "/i Stonehearth Bunker: Horde capture, falls ~21:36", "Post button macro: the fall time, not a countdown: " .. postText)
lockdown = false
icons[10] = 999
BT.mapTimers()
-- someone else posted it already; a short Arathi Basin assault isn't posted
BT.heard["iceblood tower"] = clockNow
BT.Message("Iceblood Tower is under attack!  If left unchecked, the Horde will destroy it!", nil)
check(#sent == 2, "someone posted it already: not posted again")
where = "Arathi Basin"
BT.Message("Bob has assaulted the stables!", "Horde")
check(#sent == 2, "short Arathi Basin assault: not posted")
where = "Alterac Valley"
bt.db.announce = false
C_AreaPoiInfo = nil
where = "Warsong Gulch"
check(BT.Message("Bob captured the Alliance flag!", "Horde") == "flag" and BT.flagsBack() == clockNow + 23, "flags back after a capture")
BT.Message("The flags are now placed at their bases.", nil)
check(BT.flagsBack() == nil, "flags back: the timer ends")
check(BT.Message("Hello there", nil) == nil, "other messages are ignored")
-- Arathi Basin prediction.
where = "Arathi Basin"
local scores = BT.ParseScores({ { text = "Bases: 3  Resources: 1200/2000" }, { text = "Bases: 2  Resources: 1500/2000" } })
check(scores and scores.Alliance.bases == 3 and scores.Horde.res == 1500, "scores from the widgets, Alliance first")
local w, left, final1, final2 = BT.Predict(scores)
-- Alliance 800 at 10/6 a second = 480 s; Horde 500 at 10/9 = 450 s: the Horde wins first.
check(w == "Horde" and math.floor(left + 0.5) == 450 and final1 == 2000 and final2 == 1950, "Horde wins: " .. tostring(w) .. " " .. tostring(left) .. " " .. tostring(final2))
local named = BT.ParseScores({ { text = "Horde Bases: 1 Resources: 10/2000" }, { text = "Alliance Bases: 4 Resources: 20/2000" } })
check(named and named.Horde.bases == 1 and named.Alliance.bases == 4, "a line that names its side")
check(BT.Predict(BT.ParseScores({ { text = "Bases: 0  Resources: 0/2000" }, { text = "Bases: 0  Resources: 0/2000" } })) == nil, "nobody holds a base: no prediction")
clockNow = 2000
BT.learnRates({ Alliance = { bases = 2, res = 100, cap = 2000 }, Horde = { bases = 0, res = 0, cap = 2000 } })
clockNow = 2020
BT.learnRates({ Alliance = { bases = 2, res = 140, cap = 2000 }, Horde = { bases = 0, res = 0, cap = 2000 } })
check(bt.db.rates["Arathi Basin"][2] == 2, "resource rate learned for 2 bases")
-- Spirit healer.
UnitIsDeadOrGhost = function() return true end
GetAreaSpiritHealerTime = function() return 17 end
local lines = BT.Lines()
check(lines[1] and lines[1]:find("0:17", 1, true), "spirit healer countdown first: " .. tostring(lines[1]))
UnitIsDeadOrGhost = function() return false end

-- Flag Carriers.
local fc, FC = load("FlagCarriers")
check(FC.Message("The Alliance flag was picked up by Bob!") == "pickup" and FC.carriers.Alliance == "Bob", "pickup: the carrier")
FC.Message("The Horde Flag was picked up by Ann-Realm!")
check(FC.carriers.Horde == "Ann-Realm", "both carriers")
check(FC.Message("The Alliance flag was dropped by Bob!") == "clear" and not FC.carriers.Alliance, "dropped: no carrier")
FC.Message("The Alliance flag was picked up by Bob!")
check(FC.Message("Ann captured the Alliance flag!") == "reset" and not FC.carriers.Alliance and not FC.carriers.Horde, "a capture: both flags reset")
UnitExists = function(u) return u == "nameplate3" end
UnitName = function(u) if u == "nameplate3" then return "Ann" end end
check(FC.UnitFor("Ann-Realm") == "nameplate3", "carrier found on a nameplate, realm left off")
check(FC.UnitFor("Zed") == nil, "carrier not in sight")

-- Queue Helper.
local qh, QH = load("QueueHelper")
local status, waited, expiry = "queued", 90000, 85
local played = {}
GetMaxBattlefieldID = function() return 1 end
GetBattlefieldStatus = function() return status, "Alterac Valley" end
GetBattlefieldTimeWaited = function() return waited end
GetBattlefieldEstimatedWaitTime = function() return 300000 end
GetBattlefieldPortExpiration = function() return expiry end
PlaySound = function(id) played[#played + 1] = id end
FlashClientIcon = function() played[#played + 1] = "flash" end
local t0 = os.time()
QH.Scan()
check(QH.queues[1] and math.abs(QH.queues[1].since - (t0 - 90)) <= 1, "queued: waited from the game's count")
local l = QH.Lines()[1]
check(l and l:find("est. 5:00", 1, true), "the game's estimate: " .. tostring(l))
status = "confirm"
QH.Scan()
check(played[1] == 8459 and played[2] == "flash", "ready: sound and taskbar flash")
check(qh.db.waits["Alterac Valley"] and #qh.db.waits["Alterac Valley"] == 1, "the wait is remembered")
l = QH.Lines()[1]
check(l and l:find("1:25", 1, true), "countdown to enter: " .. tostring(l))
expiry = 15
QH.Lines()
check(played[3] == 8960, "a warning before the invite runs out")
QH.Lines()
check(#played == 3, "the warning plays once")
expiry = 60000
check(QH.Lines()[1]:find("1:00", 1, true), "milliseconds read as seconds")
qh.db.waits["Alterac Valley"] = { 100, 300, 200 }
check(QH.Usual("Alterac Valley") == 200, "usual wait: the median")
qh.db.waits["Alterac Valley"] = { 100, 300, 200, 400 }
check(QH.Usual("Alterac Valley") == 250, "even count: the middle two")
qh.db.sound = false
status = "none"; QH.Scan(); status = "confirm"; QH.Scan()
check(#played == 4 and played[4] == "flash", "sounds off: no sound, the taskbar still flashes")

-- Battleground Reputation: honor.
assert(H.loadAddon(addons, "MyForeverSuite_BattlegroundRep"))
local br = ns.modules.BattlegroundRep
local honor, hks = br.HonorGained({ honor = 100, hks = 3 }, { honor = 340, hks = 9 }, nil)
check(honor == 240 and hks == 6, "honor from today's totals")
honor, hks = br.HonorGained({ honor = 100, hks = 3 }, { honor = 340, hks = 9 }, { honor = 300, hks = 7 })
check(honor == 300 and hks == 7, "the scoreboard wins when it says more")
honor = br.HonorGained({ honor = 900, hks = 3 }, { honor = 10, hks = 0 }, nil)
check(honor == nil, "totals reset at midnight: no honor guessed")
local per = br.ByBattleground({
  { zone = "Alterac Valley", bg = true, seconds = 1800, result = "win", gains = { [729] = 900 }, honor = 600, hks = 20 },
  { zone = "Alterac Valley", bg = true, seconds = 1800, result = "loss", gains = { [729] = 300 } },
})
-- 600 honor over the 30 min match plus the default 2 min before it
check(per[1].honorPerHour == 1125 and per[1].hks == 20, "honor per hour only over matches that recorded it")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
