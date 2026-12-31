-- Simulated login of the split suite with real saved variables: which packs load, and does
-- anything pull in packs that aren't wanted.
-- Usage: luajit sim.lua <AddOns dir> <account SavedVariables file> <character SavedVariables file>
local addons, svFile, charFile = arg[1], arg[2], arg[3]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
local function loadSV(file)
  local env = {}
  local fn = assert(loadfile(file))
  setfenv(fn, env)
  fn()
  return env
end
local sv, csv = loadSV(svFile), loadSV(charFile)
MyForeverSuiteDB, MyForeverSuiteCharDB = sv.MyForeverSuiteDB, csv.MyForeverSuiteCharDB or {}
MyForeverSuiteESDB, MyForeverSuiteESCharDB = sv.MyForeverSuiteESDB or {}, csv.MyForeverSuiteESCharDB or {}
UnitGUID = function() return "Player-93-0001" end
-- A real (empty) status bar manager: as a Mock, StatusBars.lua's pool loop never ends.
StatusTrackingBarManager = { barContainers = {} }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
local loads, phase = {}, "files"
C_AddOns.IsAddOnLoaded = function(name) return H.loaded[name] or false end
C_AddOns.LoadAddOn = function(name)
  if H.loaded[name] then return true end
  if not H.loadAddon(addons, name) then return false, "MISSING" end
  if name:find("^MyForeverSuite_Lib") then return true end
  loads[#loads + 1] = { name = name, phase = phase, trace = phase ~= "early" and debug.traceback("", 2) or nil }
  return true
end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
local function report(title) print(("%-28s packs loaded: %d / %d"):format(title, ns.Packs.Loaded())) end
report("after files")
phase = "early"
ns.Packs.LoadWanted()
report("after ADDON_LOADED")
phase = "start"
local ok, err = pcall(ns.Start)
print("Start:", ok, err)
report("after Start")
if os.getenv("MFS_LIST") then for name in pairs(H.loaded) do if name:find("^MyForeverSuite_") then print("PACK", name) end end end
phase = "settings-register"
ok, err = pcall(ns.RegisterSettings)
print("RegisterSettings:", ok, err)
report("after RegisterSettings")
local unexpected = 0
for _, l in ipairs(loads) do
  if l.phase ~= "early" then
    unexpected = unexpected + 1
    print("LOADED LATE", l.phase, l.name, (l.trace or ""):gsub("\n", " <- "):sub(1, 400))
  end
end
local on = 0
for _, name in ipairs(ns.order) do if ns.modules[name].enabled then on = on + 1 end end
print("modules on:", on, "late loads:", unexpected)
phase = "enable"
ns.SetEnabled("Townsfolk", true)
print("enable Townsfolk -> loaded:", not ns.Packs.IsStub(ns.modules.Townsfolk), "on:", ns.modules.Townsfolk.enabled)
-- The newest modules: on, every option flipped, off again. ns.Call is a mock here
-- (securecallfunction), so the handlers are called directly to really run them.
for _, name in ipairs({ "MapPoints", "MapReveal", "MapWindow", "CompactMinimap", "BugTracker",
    "AutoAccept", "AutoGossip", "AutoDecline", "AutoVendor", "QuestAutomation", "ChatTweaks", "HideClutter", "GameTweaks",
    "FlightTimes", "DarkmoonDecks", "TooltipTweaks", "WindowExtras", "RecipeSources", "QuestXPBar", "XPBarText", "CombatLogging", "MovableMenuBars", "Performance", "WhatsTraining", "BattlegroundRep", "GroupFinderZone", "TrinketMenu", "ThreatMeter", "DangerAlerts", "GearScore", "RangeText", "BattlegroundTimers", "FlagCarriers", "QueueHelper", "MailCharacters", "QuickFix", "MuteSounds", "SettingsBackup", "ProfessionLeveling", "ItemUses", "Attunements", "ActionBarGlow", "GroupFinderFilters", "FishingLog", "AltItems", "TwinkHelper", "StanceKeybinds", "TransportTimers", "PetTooltip", "PetEncyclopedia", "AIExport", "WoWSimsExport", "GoldFarms", "AuctionQuestItems", "NameplateThreat", "Enchants", "InstanceLimit" }) do
  local ok2, err2 = pcall(function()
    ns.SetEnabled(name, true)
    local m = ns.modules[name]
    m.enabled = true
    if m.OnEnable then m:OnEnable() end
    for _, option in ipairs(m.options or {}) do
      local value = m.db[option.key]
      local flip = value
      if type(value) == "boolean" then flip = not value
      elseif type(value) == "number" then flip = option.max or value
      elseif option.choices then flip = option.choices[1][1] end
      m.db[option.key] = flip
      if m.OnOptionChanged then m:OnOptionChanged(option.key) end
      m.db[option.key] = value
      if m.OnOptionChanged then m:OnOptionChanged(option.key) end
    end
    m.enabled = false
    if m.OnDisable then m:OnDisable() end
  end)
  print(("new module %-16s ok: %s %s"):format(name, tostring(ok2), tostring(err2)))
end
phase = "settings-open"
local before = ns.Packs.Loaded()
local okOpen, errOpen = pcall(function()
  ns.OpenSettings()
  -- (the page itself needs real frames; these are the parts that read the modules)
  for _, name in ipairs(ns.order) do ns.SettingsUI.isOn(name) end
  ns.SettingsUI.collectSearchText()
end)
print("open settings, show every module that's off:", okOpen, errOpen)
print(("settings pulled in %d packs"):format(ns.Packs.Loaded() - before))
for _, l in ipairs(loads) do
  if l.phase == "settings-open" then print("SETTINGS LOADED", l.name, (l.trace or ""):gsub("\n", " <- "):sub(1, 500)) end
end
ns.SetEnabled("Townsfolk", false)
print("freeable after turning Townsfolk off:", ns.Packs.Freeable())
ns.Packs.LoadAll()
report("after LoadAll")
for _, e in ipairs(H.errors) do print("ERR", e) end
-- Every L.KEY any file uses must resolve to a text once all packs are loaded.
local enUS
do
  local index = getmetatable(ns.L).__index
  for i = 1, 20 do local n, v = debug.getupvalue(index, i); if n == "enUS" then enUS = v end; if not n then break end end
end
local missing, checked = {}, 0
local function scan(path)
  local f = io.open(path); if not f then return end
  local src = f:read("*a"); f:close()
  for key in src:gmatch("%f[%w_]L%.([A-Z][A-Z0-9_]+)") do
    checked = checked + 1
    if enUS[key] == nil then missing[key] = path end
  end
end
local dirs = { "MyForeverSuite" }
for line in io.lines(here .. "packs.txt") do if line ~= "" then dirs[#dirs + 1] = "MyForeverSuite_" .. line end end
for _, lib in ipairs({ "ItemStats", "FriendlyPlates", "StatusBars", "BagClicks", "GroupInvites" }) do dirs[#dirs + 1] = "MyForeverSuite_Lib" .. lib end
for _, d in ipairs(dirs) do
  local p = io.popen('dir /s /b "' .. (addons .. "/" .. d):gsub("/", "\\") .. '\\*.lua" 2>nul')
  for path in p:lines() do scan(path) end
  p:close()
end
local n = 0
for key, path in pairs(missing) do n = n + 1; if n <= 15 then print("MISSING TEXT", key, path) end end
print("text references checked:", checked, "missing:", n)
