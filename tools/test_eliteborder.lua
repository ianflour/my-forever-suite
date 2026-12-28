-- Checks of Hide Elite Border on the modern unit frames: only the portrait dragons go (alpha 0),
-- nothing else is touched, they come back when off, and no method of a Blizzard frame is hooked.
-- Usage: luajit test_eliteborder.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local methodHooks = 0
hooksecurefunc = function(target, method)
  if type(target) == "table" and type(method) == "string" then methodHooks = methodHooks + 1 end
end
local function T(atlas, file, key)
  local t = { atlas = atlas, file = file, key = key, alpha = 1 }
  return setmetatable(t, { __index = {
    IsObjectType = function(_, kind) return kind == "Texture" end,
    GetAtlas = function(self) return self.atlas end,
    GetTexture = function(self) return self.file end,
    GetParentKey = function(self) return self.key end,
    SetAlpha = function(self, a) self.alpha = a end,
    GetAlpha = function(self) return self.alpha end,
    SetTexture = function(self, f) self.file = f end,
    SetAtlas = function(self, a) self.atlas = a end,
  } })
end
local function F(regions, children)
  return setmetatable({ regions = regions or {}, children = children or {} }, { __index = {
    GetRegions = function(self) return unpack(self.regions) end,
    GetChildren = function(self) return unpack(self.children) end,
    HookScript = function() end,
  } })
end
local dragon = T("UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold", nil, "BossPortraitFrameTexture")
local rare = T("UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver")
local health = T("UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health")
local flare = T("UI-HUD-ActionBar-Flare")
local foreverDragon = T("ui-hud-unitframe-target-portraiton-boss-gold-c60")
local questIcon = T("ui-hud-unitframe-target-portraiton-boss-quest")
local ring = T("ui-hud-unitframe-target-portraiton-boss-iconring")
local classic = T("hud-TargetingFrame-rare-elite")
local playerDragon = T("UI-HUD-UnitFrame-Player-PortraitOn-Elite")
TargetFrame = F({}, { F({ dragon, rare, health, flare, foreverDragon, questIcon, ring, classic }) })
PlayerFrame = F({}, { F({ playerDragon }) })
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
assert(H.loadAddon(addons, "MyForeverSuite_HideEliteBorder"))
local m = ns.modules.HideEliteBorder
local db = {}
for k, v in pairs(m.defaults) do db[k] = v end
rawset(m, "db", db)
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
methodHooks = 0
rawset(m, "enabled", true)
local ok, err = pcall(m.OnEnable, m)
check(ok, "enables: " .. tostring(err))
check(dragon.alpha == 0 and rare.alpha == 0, "target dragons hidden")
check(playerDragon.alpha == 0, "your own frame's dragon hidden")
check(health.alpha == 1 and flare.alpha == 1, "other art left alone")
check(foreverDragon.alpha == 0, "Forever's -c60 dragon hidden")
check(questIcon.alpha == 1 and ring.alpha == 1, "quest boss icon and icon ring left alone")
check(classic.atlas == "hud-TargetingFrame" and classic.alpha == 1, "classic frame: dragon art swapped for the plain frame")
check(methodHooks == 0, "no Blizzard frame method hooked")
db.player = false
m:OnOptionChanged("player")
check(playerDragon.alpha == 1 and dragon.alpha == 0, "per frame: player back, target still hidden")
rawset(m, "enabled", false)
m:OnDisable()
check(dragon.alpha == 1 and rare.alpha == 1 and foreverDragon.alpha == 1, "dragons back when off")
check(classic.atlas == "hud-TargetingFrame-rare-elite", "classic frame art back when off")
print(("%d checks, %d failed"):format(checks, fails))
print(fails == 0 and "ALL PASSED" or "FAILURES")
