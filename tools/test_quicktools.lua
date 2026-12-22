-- Checks of Quick Fix, Mute Sounds, Settings Backup, Talent Planner's Learn Plan and Chat Tweaks'
-- Never Save Chat. Usage: luajit test_quicktools.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
combat = false
InCombatLockdown = function() return combat end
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
local printed = {}
ns.Print = function(msg) printed[#printed + 1] = msg end
ns.Confirm = function(_, _, yes) yes() end
local function use(name)
  assert(H.loadAddon(addons, "MyForeverSuite_" .. name), name .. " loads")
  local M = ns.modules[name]
  local db = {}
  for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
  rawset(M, "db", db)
  rawset(M, "enabled", true)
  return M, M.internal
end

-- Quick Fix ------------------------------------------------------------------
local QF, Q = use("QuickFix")
local ran = {}
for _, n in ipairs({ "MouselookStop", "ResetView", "SetView", "RestartGx", "CloseAllWindows", "SpellStopTargeting",
  "ClearCursor", "CombatLogClearEntries", "FCF_ResetChatWindows" }) do
  _G[n] = function() ran[n] = true end
end
ResetCursor = nil
for _, key in ipairs({ "camera", "graphics", "windows", "cursor", "combatlog", "chat" }) do
  check(Q.Run(key), "/fix " .. key .. " runs")
end
check(ran.MouselookStop and ran.SetView and ran.RestartGx and ran.CloseAllWindows and ran.ClearCursor
  and ran.SpellStopTargeting and ran.CombatLogClearEntries and ran.FCF_ResetChatWindows, "every fix calls the game")
check(not Q.Run("nope"), "an unknown fix does nothing")
RestartGx = nil
printed = {}
Q.Run("graphics")
check(printed[1] and printed[1]:find("isn't available"), "a missing function is reported, no error")
check(#QF.actions == 6, "a settings button per fix")

-- Mute Sounds ----------------------------------------------------------------
local muted, cvars = {}, { Sound_EnablePetSounds = "1" }
MuteSoundFile = function(id) muted[id] = true end
UnmuteSoundFile = function(id) muted[id] = nil end
C_CVar = C_CVar or {}
C_CVar.GetCVar = function(n) return cvars[n] end
C_CVar.SetCVar = function(n, v) cvars[n] = v return true end
ns.AfterCombat = function(fn) fn() end
local MS, S = use("MuteSounds")
check(#S.MOUNT > 400 and #S.CRAFT > 30, "sound lists loaded (" .. #S.MOUNT .. " mount, " .. #S.CRAFT .. " crafting)")
MS:OnEnable()
local function count() local n = 0 for _ in pairs(muted) do n = n + 1 end return n end
check(count() == #S.MOUNT + #S.CRAFT and cvars.Sound_EnablePetSounds == "0", "everything muted, pet sounds off")
MS.db.mounts = false
MS:OnOptionChanged("mounts")
check(count() == #S.CRAFT, "mounts unmuted again, crafting stays")
rawset(MS, "enabled", false)
MS.db.enabled = false
MS:OnDisable()
check(count() == 0 and cvars.Sound_EnablePetSounds == "1", "off: all unmuted, pet sounds back as they were")

-- Settings Backup ------------------------------------------------------------
local binds = { { "JUMP", "SPACE" }, { "MOVEFORWARD", "W", "UP" }, { "TOGGLEBAG1", "B" } }
GetNumBindings = function() return #binds end
GetBinding = function(i)
  local b = binds[i]
  return b[1], "cat", b[2], b[3]
end
local setKeys = {}
SetBinding = function(key, command)
  setKeys[key] = command or false
  for _, b in ipairs(binds) do
    for k = 3, 2, -1 do if b[k] == key and b[1] ~= command then table.remove(b, k) end end
    if b[1] == command then local has for k = 2, #b do has = has or b[k] == key end if not has then b[#b + 1] = key end end
  end
  return true
end
local savedSet
SaveBindings = function(set) savedSet = set end
GetCurrentBindingSet = function() return 2 end
local macros = { [1] = { "Charge", 132337, "/cast Charge" }, [121] = { "Heal", 135907, "/cast Heal" } }
GetNumMacros = function()
  local a, c = 0, 0
  for i in pairs(macros) do if i <= 120 then a = a + 1 else c = c + 1 end end
  return a, c
end
GetMacroInfo = function(i) local m = macros[i] if m then return m[1], m[2], m[3] end end
EditMacro = function(i, n, icon, body) macros[i] = { n, icon, body } return i end
CreateMacro = function(n, icon, body, perChar)
  local i = perChar and 121 or 1
  while macros[i] do i = i + 1 end
  macros[i] = { n, icon, body }
  return i
end
NUM_CHAT_WINDOWS = 3
MAX_ACCOUNT_MACROS = 120
local chat = { { "General", 14, true }, { "Combat Log", 14, true }, { "Trade", 12, true } }
GetChatWindowInfo = function(i) local c = chat[i] return c and c[1], c and c[2], 0, 0, 0, 0.5, c and c[3], false, true end
GetChatWindowMessages = function(i) return "SAY", "GUILD" end
GetChatWindowChannels = function(i) if i == 3 then return "Trade", 1 end end
local groups, channels = {}, {}
for i = 1, 3 do _G["ChatFrame" .. i] = { GetID = function() return i end, AddChannel = function(self, n) channels[i] = n end } end
ChatFrame_RemoveAllMessageGroups = function(f) groups[f:GetID()] = {} end
ChatFrame_AddMessageGroup = function(f, g) table.insert(groups[f:GetID()], g) end
ChatFrame_RemoveAllChannels = function() end
UnitName = function() return "Ford" end
GetRealmName = function() return "Bronco" end
local SB, B = use("SettingsBackup")
local b = B.Save()
check(b and b.char == "Ford - Bronco" and b.binds.MOVEFORWARD and #b.binds.MOVEFORWARD == 2, "backup holds the key bindings")
check(#b.macros == 2 and b.macros[2].char, "account and character macros")
check(#b.chat == 3 and b.chat[3].channels[1] == "Trade", "chat windows with channels")
check(#SB.db.backups == 1, "kept for the account")
-- change things, then restore
binds = { { "JUMP", "B" }, { "MOVEFORWARD", "W" }, { "TOGGLEBAG1" } }
macros[1] = { "Charge", 132337, "/cast Intercept" }
macros[121] = nil
B.Restore(b)
local function keysOf(cmd) for _, x in ipairs(binds) do if x[1] == cmd then return table.concat(x, ",", 2) end end end
check(keysOf("JUMP") == "SPACE" and keysOf("TOGGLEBAG1") == "B", "bindings back: " .. tostring(keysOf("JUMP")) .. " / " .. tostring(keysOf("TOGGLEBAG1")))
check(savedSet == 2, "bindings saved to the character's set")
check(macros[1][3] == "/cast Charge" and macros[121] and macros[121][1] == "Heal", "macro updated and missing one recreated")
check(groups[3] and groups[3][1] == "SAY" and channels[3] == "Trade", "chat window set up again")
check(groups[2] == nil, "the combat log keeps its filters")
combat = true
printed = {}
check(B.Restore(b) == false and printed[1]:find("combat"), "no restore in combat")
combat = false
for i = 1, 12 do B.Save() end
check(#SB.db.backups == 10, "only the newest 10 are kept")

-- Learn Plan -----------------------------------------------------------------
local TP, T = use("TalentPlanner")
local purchased, committed = {}, false
local tree = { configID = 7, nodes = { [1] = { id = 1, max = 2 }, [2] = { id = 2, max = 1 }, [3] = { id = 3, max = 1 } },
  ranks = { [1] = 0, [2] = 0, [3] = 0 } }
C_Traits = {
  GetNodeInfo = function(_, id) return { ranksPurchased = purchased[id] or 0 } end,
  PurchaseRank = function(_, id) if id == 3 then return false end purchased[id] = (purchased[id] or 0) + 1 return true end,
  CommitConfig = function() committed = true return true end,
}
local unspent = 3
T.tree = tree
T.currency = function() return 0, unspent end
T.pointsOf = function() return 10 end
T.describe = function(node) return "node" .. node.id end
T.withIcon = function(s) return s end
local plan = { picks = { 1, 1, 2, 3 } }
T.getPlan = function() return plan end
check(T.learnable(plan) == 3, "3 unspent points: 3 picks learnable")
printed = {}
check(T.learnPlan() == 3 and committed and purchased[1] == 2 and purchased[2] == 1, "learned the plan's picks in order and applied them")
committed = false
purchased = {}
unspent = 4
check(T.learnPlan() == 3 and committed, "stops where the game says no")
check(printed[#printed]:find("stopped at node3"), "and says where: " .. tostring(printed[#printed]))
combat = true
check(T.learnPlan() == 0, "not in combat")
combat = false

-- Never Save Chat ------------------------------------------------------------
local logging = true
C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.IsLoggingChat = function() return logging end
LoggingChat = function(on) logging = on end
local CT = use("ChatTweaks")
CT.db.noChatLog = true
CT.db.saved[1] = { { "hello" } }
CT.stopChatLog()
check(logging == false, "the chat log file is turned off")
CT.db.history = true
CT.saveHistory()
check(next(CT.db.saved) == nil, "no chat history is saved")

print(checks .. " checks, " .. fails .. " failing")
os.exit(fails == 0 and 0 or 1)
