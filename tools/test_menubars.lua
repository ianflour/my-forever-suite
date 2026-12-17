-- Checks of MovableMenuBars: the micro menu and bag bar follow your Layout Mode place and scale,
-- come back to it when the game re-anchors them, and go back to the game's place on reset.
-- Usage: luajit test_menubars.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local W = { combat = false }
InCombatLockdown = function() return W.combat end
W.later = {}
C_Timer = { After = function(_, fn) W.later[#W.later + 1] = fn end,
  NewTimer = function(_, fn) W.later[#W.later + 1] = fn return { Cancel = function() end } end }
local function nextFrame()
  local list = W.later
  W.later = {}
  for _, fn in ipairs(list) do fn() end
end
hooksecurefunc = function(target, method, hook)
  if type(target) == "string" then target, method, hook = _G, target, method end
  local orig = target[method]
  target[method] = function(...) local r = { orig(...) } hook(...) return unpack(r) end
end
local function noop() return MOCK end
local methods = {
  Show = function(self) self.shown = true end,
  Hide = function(self) self.shown = false end,
  IsShown = function(self) return self.shown end,
  SetScript = function(self, name, fn) self.scripts[name] = fn end,
  HookScript = function(self, name, fn) self.scripts[name] = fn end,
  ClearAllPoints = function(self) self.points = {} end,
  SetPoint = function(self, p, rel, rp, x, y) self.points[#self.points + 1] = { p, rel, rp, x, y } end,
  GetPoint = function(self, i) local p = self.points[i or 1] if p then return p[1], p[2], p[3], p[4], p[5] end end,
  GetNumPoints = function(self) return #self.points end,
  SetScale = function(self, s) self.scale = s end,
  GetScale = function(self) return self.scale end,
  GetEffectiveScale = function(self) return self.scale end,
  SetSize = function(self, w, h) self.w, self.h = w, h end,
  GetWidth = function(self) return self.w end,
  GetHeight = function(self) return self.h end,
  GetCenter = function(self) return self.cx, self.cy end,
  IsProtected = function(self) return self.protected end,
  SetClampedToScreen = noop,
}
local function newFrame(w, h)
  return setmetatable({ shown = true, scripts = {}, points = {}, scale = 1, w = w or 10, h = h or 10, cx = 500, cy = 400 },
    { __index = function(_, k) return methods[k] or noop end })
end
CreateFrame = function() return newFrame() end
UIParent = newFrame(1920, 1080)
UIParent.cx, UIParent.cy = 960, 540
MicroMenuContainer = newFrame(300, 40)
MicroMenuContainer.cx, MicroMenuContainer.cy = 1700, 30
MicroMenuContainer:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -10, 10)
BagsBar = newFrame(200, 40)
BagsBar:SetPoint("BOTTOMRIGHT", MicroMenuContainer, "TOPRIGHT", 0, 4)
BagsBar.scale = 0.9
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
H.errors = {}
H.loadAddon(addons, "MyForeverSuite_MovableMenuBars")
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
check("pack loads", #H.errors == 0, table.concat(H.errors, " | "))
ns.db = {}
local m = ns.modules.MovableMenuBars
local db = { enabled = true, micro = true, bags = true, positions = {} }
m.db, m.enabled = db, true
m:OnEnable()
local micro, bags = m.bars[1], m.bars[2]
check("unmoved micro menu untouched", MicroMenuContainer.points[1][1] == "BOTTOMRIGHT" and MicroMenuContainer.scale == 1)
check("holders made", micro.holder and bags.holder)
check("holder as big as the bar", micro.holder.w == 300 and micro.holder.h == 40, micro.holder.w)
-- Move it (what dragging in Layout Mode does).
db.positions.micro = { x = -200, y = 300 }
m.apply(micro)
local p = MicroMenuContainer.points
check("moved to your place", #p == 1 and p[1][1] == "CENTER" and p[1][2] == UIParent and p[1][4] == -200 and p[1][5] == 300,
  p[1] and (p[1][1] .. " " .. tostring(p[1][4]) .. " " .. tostring(p[1][5])))
-- The game re-anchors it (Edit Mode layout): back to yours, and that's what reset restores.
MicroMenuContainer:ClearAllPoints()
MicroMenuContainer:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 20)
MicroMenuContainer:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", -320, 60)
nextFrame()
p = MicroMenuContainer.points
check("game re-anchor undone", p[1][1] == "CENTER" and p[1][4] == -200, p[1][1])
check("game's newest place remembered, both points", micro.original[1][4] == -20 and #micro.original == 2,
  micro.original[1] and micro.original[1][4])
check("one point after re-apply", #p == 1, #p)
-- Scale.
db.positions.bags = { x = 100, y = 100, scale = 150 }
m.apply(bags)
check("bag bar scaled on top of the game's size", math.abs(BagsBar.scale - 1.35) < 1e-9, BagsBar.scale)
check("offset in the bar's own scale", math.abs(BagsBar.points[1][4] - 100 / 1.35) < 1e-9, BagsBar.points[1][4])
BagsBar:SetScale(0.8)
check("game size change kept as the base", math.abs(BagsBar.scale - 1.2) < 1e-9, BagsBar.scale)
-- Reset.
db.positions.micro = {}
m.apply(micro)
p = MicroMenuContainer.points
check("reset gives the game's place back", p[1][1] == "BOTTOMRIGHT" and p[1][4] == -20, p[1][1])
-- Turning a bar off.
db.bags = false
m:OnOptionChanged("bags")
check("bag bar back when its box is off", BagsBar.points[1][1] == "BOTTOMRIGHT" and math.abs(BagsBar.scale - 0.8) < 1e-9,
  BagsBar.scale)
db.bags = true
m:OnOptionChanged("bags")
check("and moved again when back on", BagsBar.points[1][1] == "CENTER")
-- Combat: a protected bar waits.
db.positions.micro = { x = 0, y = 0 }
MicroMenuContainer.protected, W.combat = true, true
m.apply(micro)
check("protected bar not moved in combat", MicroMenuContainer.points[1][1] == "BOTTOMRIGHT")
MicroMenuContainer.protected, W.combat = false, false
m.apply(micro)
-- Disable puts everything back.
m:OnDisable()
m.enabled = false
check("disable restores micro menu", MicroMenuContainer.points[1][1] == "BOTTOMRIGHT")
check("disable restores bag bar", BagsBar.points[1][1] == "BOTTOMRIGHT" and math.abs(BagsBar.scale - 0.8) < 1e-9)
MicroMenuContainer:SetPoint("TOP", UIParent, "TOP", 0, 0)
check("no fight once off", MicroMenuContainer.points[#MicroMenuContainer.points][1] == "TOP")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
