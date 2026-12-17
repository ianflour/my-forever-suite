-- Checks of the CombatLogging module: which content starts the log, advanced logging, the stop
-- delay, hand starts and stops, warnings.
-- Usage: luajit test_combatlog.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local W = { log = false, inside = false, kind = "none", difficulty = 0, id = 1, group = true, cvar = "0",
  now = 1000, time = 100, combat = false, timers = {}, sounds = 0 }
LoggingCombat = function(on) if on ~= nil then W.log = on end return W.log end
IsInInstance = function() return W.inside, W.kind end
GetInstanceInfo = function() return "Place", W.kind, W.difficulty, "", 0, 0, false, W.id end
GetDifficultyInfo = function(id)
  local heroic = id == 2 or id == 5 or id == 6
  return "d", "party", heroic, id == 8, false, id == 23
end
IsInGroup = function() return W.group end
GetCVar = function() return W.cvar end
SetCVar = function(_, v) W.cvar = v end
InCombatLockdown = function() return W.combat end
GetServerTime = function() return W.now end
GetTime = function() return W.time end
PlaySound = function() W.sounds = W.sounds + 1 end
W.lead, W.assist, W.raid, W.sent = false, false, true, {}
UnitIsGroupLeader = function() return W.lead end
UnitIsGroupAssistant = function() return W.assist end
IsInRaid = function() return W.raid end
LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
C_ChatInfo = { SendChatMessage = function(text, channel) W.sent[#W.sent + 1] = { text, channel } end }
SOUNDKIT = { RAID_WARNING = 8959 }
C_Timer = {
  NewTimer = function(delay, fn)
    local t = { delay = delay, fn = fn }
    t.Cancel = function() t.cancelled = true end
    W.timers[#W.timers + 1] = t
    return t
  end,
  After = function(delay, fn) C_Timer.NewTimer(delay, fn) end,
}
local function run(upTo)
  local list = W.timers
  W.timers = {}
  for _, t in ipairs(list) do
    if not t.cancelled then
      if t.delay <= upTo then t.fn() else W.timers[#W.timers + 1] = t end
    end
  end
end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
H.errors = {}
H.loadAddon(addons, "MyForeverSuite_CombatLogging")
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
check("pack loads", #H.errors == 0, table.concat(H.errors, " | "))
local printed = {}
ns.Print = function(text) printed[#printed + 1] = text end
local m = ns.modules.CombatLogging
check("module defined", m ~= nil and m.title == ns.L.COMBATLOGGING_TITLE)
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
m.db, m.enabled = db, true
local function enter(kind, difficulty, id)
  W.inside, W.kind, W.difficulty, W.id = kind ~= "none", kind, difficulty or 0, id or W.id
  m.OnOptionChanged(m, "zone")
  run(1)
end
m:OnEnable()
run(1)
check("off in the open world", W.log == false)
enter("raid", 14, 100)
check("starts in a normal raid", W.log == true and db.state.ours == true)
check("advanced logging turned on", W.cvar == "1")
check("said so", printed[1] == ns.L.COMBATLOGGING_STARTED, printed[1])
-- Leaving: kept for the stop delay, then stopped.
W.now = W.now + 600
enter("none")
check("still on right after leaving", W.log == true)
local pending = W.timers[1]
check("stop timer for the delay", pending and pending.delay == 120, pending and pending.delay)
enter("raid", 14, 100)
check("re-entering cancels the stop", pending.cancelled and W.log == true)
enter("none")
run(120)
check("stopped after the delay", W.log == false and db.state.ours == nil)
local said = table.concat(printed, " | ")
check("says how long", said:find("10:00", 1, true) ~= nil, said)
check("upload reminder", said:find(ns.L.COMBATLOGGING_UPLOAD_HINT, 1, true) ~= nil)
-- Difficulties.
enter("raid", 17, 101)
check("LFR skipped by default", W.log == false)
db.lfr = true
enter("raid", 17, 101)
check("LFR when chosen", W.log == true)
db.stopDelay = 0
enter("none")
check("stop right away with no delay", W.log == false)
db.normalDungeons = false
enter("party", 1, 200)
check("normal dungeon skipped when off", W.log == false)
enter("party", 23, 201)
check("mythic dungeon logged", W.log == true)
enter("none")
db.normalDungeons = true
enter("pvp", 0, 300)
check("battlegrounds off by default", W.log == false)
W.group = false
db.groupOnly = true
enter("party", 1, 202)
check("group only: not alone", W.log == false)
W.group, db.groupOnly = true, false
-- A log you started yourself is never stopped.
enter("none")
m.Toggle()
check("hand start", W.log == true and not db.state.ours)
enter("raid", 14, 102)
enter("none")
run(999)
check("hand start not stopped on leaving", W.log == true)
m.Toggle()
check("hand stop", W.log == false)
-- A log you stop inside stays off there, and starts again in the next instance.
enter("raid", 14, 103)
check("auto start", W.log == true)
m.Toggle()
check("stopped by hand", W.log == false)
enter("raid", 14, 103)
check("stays off in the same instance", W.log == false)
enter("raid", 14, 104)
check("starts in the next instance", W.log == true)
-- Warnings at ready checks and pulls.
m.Toggle()
local before = #printed
for _, entry in ipairs(m.events or {}) do
  if entry[1] == "READY_CHECK" then entry[2]() end
end
check("warns at a ready check when off", printed[#printed] == ns.L.COMBATLOGGING_WARNING and W.sounds == 1)
for _, entry in ipairs(m.events or {}) do
  if entry[1] == "READY_CHECK" then entry[2]() end
end
check("warning throttled", W.sounds == 1)
-- Advanced logging waits for combat to end.
W.cvar, W.combat = "0", true
enter("raid", 14, 105)
check("log starts in combat", W.log == true)
check("cvar waits for combat", W.cvar == "0")
-- Disabling stops only its own log.
W.combat = false
m:OnDisable()
check("disable stops its own log", W.log == false)
-- New file after boss fights.
m.enabled = true
W.log, W.combat = false, false
db.state.ours, db.state.held = nil, nil
local files = 0
local real = LoggingCombat
LoggingCombat = function(on) if on == true and not W.log then files = files + 1 end return real(on) end
enter("none")
enter("raid", 14, 120)
local base = files
m.OnEncounterEnd(nil, 1, "Boss", 14, 20, 0)
run(1)
check("split off by default", files == base and W.log)
db.split = "wipes"
m.OnEncounterEnd(nil, 1, "Boss", 14, 20, 1)
run(1)
check("wipes: kill not split", files == base)
m.OnEncounterEnd(nil, 1, "Boss", 14, 20, 0)
check("wipes: log off for a moment", W.log == false)
run(1)
check("wipes: new file after wipe", files == base + 1 and W.log and db.state.ours == true, files - base)
check("said so", printed[#printed] == string.format(ns.L.COMBATLOGGING_SPLIT_WIPE_DONE, "Boss"), printed[#printed])
db.split = "all"
m.OnEncounterEnd(nil, 1, "Boss", 14, 20, 1)
run(1)
check("all: new file after kill", files == base + 2 and W.log)
local hints = 0
for _, line in ipairs(printed) do if line == ns.L.COMBATLOGGING_UPLOAD_HINT then hints = hints + 1 end end
check("no upload reminder per split", hints == 1, hints)
db.split = "off"
LoggingCombat = real
m:OnDisable()
W.sent = {}
-- Raid warning announce.
m.enabled = true
check("no announce by default", #W.sent == 0, #W.sent)
db.announce, W.lead = true, true
enter("none")
enter("raid", 14, 110)
check("raid warning as leader", W.sent[1] and W.sent[1][2] == "RAID_WARNING"
  and W.sent[1][1] == ns.L.COMBATLOGGING_ANNOUNCE_TEXT, W.sent[1] and W.sent[1][2])
m.Toggle()
W.lead = false
m.Toggle()
check("raid chat without lead", W.sent[2] and W.sent[2][2] == "RAID", W.sent[2] and W.sent[2][2])
m.Toggle()
W.combat = true
m.Toggle()
check("waits for combat", #W.sent == 2)
W.combat = false
for _, entry in ipairs(m.events or {}) do end
ns.On("PLAYER_REGEN_ENABLED", function() end)
m.Toggle()
W.group = false
m.Toggle()
check("alone: nothing sent", #W.sent == 2, #W.sent)
W.group = true
m.Toggle()
m:OnDisable()
-- Slash command and rival.
local found
for _, line in ipairs(ns.Commands()) do if line.command == "/mfs log" then found = true end end
m.enabled = true
for _, line in ipairs(ns.Commands()) do if line.command == "/mfs log" then found = true end end
check("/mfs log listed", found)
local rival
for _, entry in ipairs(ns.Rivals.LIST or {}) do
  if entry.addon == "Loggerhead" then rival = entry end
end
check("Loggerhead is a rival", rival ~= nil or io.open(core .. "/Lib/Rivals.lua"):read("*a"):find('"Loggerhead"') ~= nil)
check("old AutoCombatLog gone", ns.modules.AutoCombatLog == nil)
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
