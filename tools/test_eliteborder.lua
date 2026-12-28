-- Checks of Hide Elite Border: the portrait dragon goes (alpha 0), an elite or rare border is swapped
-- for the normal one, nothing else is touched, the dragon comes back when off, and no method of a
-- Blizzard frame is hooked.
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
local function T(atlas, file)
  local t = { atlas = atlas, file = file, alpha = 1 }
  return setmetatable(t, { __index = {
    GetAtlas = function(self) return self.atlas end,
    GetTexture = function(self) return self.file end,
    SetAlpha = function(self, a) self.alpha = a end,
    GetAlpha = function(self) return self.alpha end,
    SetTexture = function(self, f) self.file = f end,
    SetAtlas = function(self, a) self.atlas = a end,
  } })
end
local function F(fields)
  return setmetatable(fields, { __index = { HookScript = function() end } })
end
local dragon = T("ui-hud-unitframe-target-portraiton-boss-gold-c60")
local frameArt = T("UI-HUD-UnitFrame-Target-PortraitOn")
local health = T("UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health")
TargetFrame = F({ TargetFrameContainer = { BossPortraitFrameTexture = dragon, FrameTexture = frameArt },
  healthbar = health })
local classicBorder = T("hud-TargetingFrame-rare-elite")
FocusFrame = F({ TargetFrameContainer = { FrameTexture = classicBorder } })
local oldBorder = T(nil, "Interface\\TargetingFrame\\UI-TargetingFrame-Elite")
Boss1TargetFrame = F({ borderTexture = oldBorder })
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
check(m.options == nil or #m.options == 0, "no options")
methodHooks = 0
rawset(m, "enabled", true)
local ok, err = pcall(m.OnEnable, m)
check(ok, "enables: " .. tostring(err))
check(dragon.alpha == 0, "target dragon hidden")
check(frameArt.atlas == "UI-HUD-UnitFrame-Target-PortraitOn" and frameArt.alpha == 1, "normal border left alone")
check(health.alpha == 1, "other art left alone")
check(classicBorder.atlas == "hud-TargetingFrame", "classic elite border swapped for the normal one")
check(oldBorder.file == "Interface\\TargetingFrame\\UI-TargetingFrame", "old elite border file swapped")
check(methodHooks == 0, "no Blizzard frame method hooked")
dragon.alpha = 1
m.internal.update()
check(dragon.alpha == 0, "a new elite target: hidden again")
rawset(m, "enabled", false)
m:OnDisable()
check(dragon.alpha == 1, "dragon back when off")
print(("%d checks, %d failed"):format(checks, fails))
print(fails == 0 and "ALL PASSED" or "FAILURES")
os.exit(fails == 0 and 0 or 1)
