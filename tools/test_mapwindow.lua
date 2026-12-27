-- Checks of Map Windows: apply sets the World Map's scale, the backdrop's alpha and the battlefield map's
-- scale and alpha through widget methods only (no fields, no BattlefieldMapOptions, no EnableMouse), and
-- turning the module off puts the game's own values back.
-- Usage: luajit test_mapwindow.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local combat = false
InCombatLockdown = function() return combat end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_MapWindow"), "MapWindow loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.MapWindow
local I = M.internal

-- Fake frames that record every widget call and refuse new fields (a field write is taint).
local function fakeFrame(name)
  local state = { scale = 1, alpha = 1, mouse = true }
  local methods = {
    GetScale = function() return state.scale end,
    SetScale = function(_, v) state.scale = v end,
    GetAlpha = function() return state.alpha end,
    SetAlpha = function(_, v) state.alpha = v end,
    EnableMouse = function(_, v) state.mouse = v end,
  }
  local frame = setmetatable({}, {
    __index = methods,
    __newindex = function(_, k) error(name .. " field written: " .. tostring(k)) end,
  })
  return frame, state, methods
end
local blackout, blackoutState = fakeFrame("BlackoutFrame")
local world, worldState, worldMethods = fakeFrame("WorldMapFrame")
worldMethods.BlackoutFrame = blackout
local battle, battleState = fakeFrame("BattlefieldMapFrame")
local options = setmetatable({}, { __newindex = function(_, k) error("BattlefieldMapOptions written: " .. k) end })
BattlefieldMapOptions = options
BattlefieldMapFrame = battle
ns.WorldMap.Get = function() return world end
local isLoaded = ns.AddOns.IsLoaded
ns.AddOns.IsLoaded = function(name) return name == "Blizzard_BattlefieldMap" or isLoaded(name) end

M.db = M.db or {}
local db = M.db
db.scale, db.noBlackout, db.battleScale, db.battleOpacity = 80, true, 150, 40
M.enabled = true
local ok, err = pcall(I.apply)
check(ok, "apply runs without writing Blizzard fields: " .. tostring(err))
check(worldState.scale == 0.8, "World Map scale 80%")
check(blackoutState.alpha == 0, "backdrop hidden")
check(blackoutState.mouse == true, "backdrop mouse untouched")
check(battleState.scale == 1.5, "battlefield map scale 150%")
check(math.abs(battleState.alpha - 0.4) < 1e-9, "battlefield map alpha 40%")
check(next(options) == nil, "BattlefieldMapOptions untouched")

-- In combat: scales wait, alpha still follows.
combat = true
db.battleOpacity, db.battleScale = 70, 120
I.apply()
check(battleState.scale == 1.5, "no scale change in combat")
check(math.abs(battleState.alpha - 0.7) < 1e-9, "alpha changes in combat")
combat = false

-- Backdrop option off: the game's alpha comes back.
db.noBlackout = false
I.apply()
check(blackoutState.alpha == 1, "backdrop back when the option is off")

-- Module off: everything restored.
M.enabled = false
I.apply()
check(worldState.scale == 1, "World Map scale restored")
check(battleState.scale == 1, "battlefield map scale restored")
check(battleState.alpha == 1, "battlefield map alpha restored")
check(blackoutState.alpha == 1, "backdrop alpha restored")

-- No leftover option for pin sizes (they tainted the map).
for _, opt in ipairs(M.options) do
  check(opt.key ~= "arrow" and opt.key ~= "group" and opt.key ~= "battleArrow" and opt.key ~= "battleGroup",
    "no pin size option " .. tostring(opt.key))
end
local src = io.open(addons .. "/MyForeverSuite_MapWindow/MapWindow.lua"):read("*a")
check(not src:find("[.:]SetPinSize") and not src:find(":EnableMouse") and not src:find("options%.opacity"),
  "no SetPinSize, EnableMouse or opacity writes in the source")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
