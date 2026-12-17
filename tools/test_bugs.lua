-- Checks of the Bug Tracker: capture, dedup, filter, and the taint probe.
-- Usage: luajit test_bugs.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
local tainted = {}
issecurevariable = function(t, k)
  local by = tainted[t] and tainted[t][k]
  if by then return false, by end
  return true
end
issecretvalue = function() return false end
debugstack = function() return "stack line" end
local printed = {}
print = (function(real) return function(...) printed[#printed + 1] = table.concat({ ... }, " ") real(...) end end)(print)
local fakeSystem = { GetName = function() return "PlayerFrame" end, GetObjectType = function() return "Frame" end, foo = 1 }
EditModeManagerFrame = { registeredSystemFrames = { fakeSystem }, editModeActive = false,
  GetObjectType = function() return "Frame" end }
tainted[EditModeManagerFrame] = { editModeActive = "MyForeverSuite" }
tainted[fakeSystem] = { foo = "LFGForever" }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
H.loadAddon(addons, "MyForeverSuite_BugTracker")
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
local m = ns.modules.BugTracker
check("on by default", m.defaults.enabled == true)
m.db = { enabled = true, everything = false, blocked = true, warnings = true, chat = true, autoProbe = false, log = {}, layout = {} }
m.enabled = true
ns.Errors.Provide = ns.Errors.Provide
m:OnEnable()
-- find the SCRIPT_ERROR handler the module registered
local handlers = {}
for _, e in ipairs(m.events or {}) do handlers[e[1]] = e[2] end
check("listens to SCRIPT_ERROR", handlers.SCRIPT_ERROR ~= nil)
handlers.SCRIPT_ERROR("SCRIPT_ERROR", 0, "Interface/AddOns/MyForeverSuite/Core.lua:10: boom", "stack", "locals")
handlers.SCRIPT_ERROR("SCRIPT_ERROR", 0, "Interface/AddOns/MyForeverSuite/Core.lua:10: boom", "stack", "locals")
handlers.SCRIPT_ERROR("SCRIPT_ERROR", 0, "Interface/AddOns/OtherAddon/x.lua:1: not ours", "stack", "locals")
check("suite error kept once with count 2", #m.db.log == 1 and m.db.log[1].count == 2, #m.db.log)
check("other addon's error skipped", #m.db.log == 1)
check("errors API sees it", ns.Errors.SessionCount() == 1 and ns.Errors.SavedCount() == 1)
handlers.ADDON_ACTION_FORBIDDEN("ADDON_ACTION_FORBIDDEN", "MyForeverSuite", "TargetUnit")
check("blocked action kept", #m.db.log == 2 and m.db.log[2].kind == "blocked", m.db.log[2] and m.db.log[2].message)
local text = ns.BugTracker.Probe()
check("probe names suite-tainted Edit Mode field", text:find("EditModeManagerFrame.editModeActive  <-  MyForeverSuite", 1, true) ~= nil)
check("probe names other addon on a system frame", text:find("PlayerFrame.foo  <-  LFGForever", 1, true) ~= nil)
local said = false
for _, line in ipairs(printed) do if line:find("caught an error", 1, true) then said = true end end
check("chat line printed", said)
ns.Errors.ClearAll()
check("clear empties the log", #m.db.log == 0 and ns.Errors.SessionCount() == 0)
for _, e in ipairs(H.errors) do io.write("ERR ", e, "\n") end
io.write(fails == 0 and "all passed\n" or (fails .. " failed\n"))
os.exit(fails == 0 and 0 or 1)
