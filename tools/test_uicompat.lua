-- ElvUI and EllesmereUI: the modules each part of them stands in for, and the frames modules
-- anchor to (unit frames, loot window, world map scale, a cropped minimap) while they run.
-- Usage: luajit test_uicompat.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
UnitGUID = function() return "Player-93-0001" end
UnitName = function() return "Tester" end
UnitClass = function() return "Shaman", "SHAMAN" end
GetRealmName = function() return "Testrealm" end
MyForeverSuiteDB = { settings = {} }
MyForeverSuiteCharDB = { known = true }
local running = {}
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return running[name] or H.loaded[name] or false end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
local fails, checks = 0, 0
local function check(what, cond, extra)
  checks = checks + 1
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
ns.Gamepad.On = function() return false end
local R, U = ns.Rivals, ns.UICompat
local function by(name)
  local rival = R.Of(name)
  return rival and rival.title or nil
end
local function frame(name, parent)
  local f = { name = name, parent = parent }
  f.GetObjectType = function() return "Frame" end
  f.GetParent = function(self) return self.parent end
  return f
end
UIParent = frame("UIParent")
local hidden = frame("hidden")
PlayerFrame, TargetFrame, FocusFrame = frame("PlayerFrame", UIParent), frame("TargetFrame", UIParent),
  frame("FocusFrame", UIParent)
LootFrame = frame("LootFrame", UIParent)
ElvUF_Player, ElvUF_Target = frame("ElvUF_Player", UIParent), frame("ElvUF_Target", UIParent)
ElvLootFrame = frame("ElvLootFrame", UIParent)
EllesmereUIUnitFrames_Target = frame("EllesmereUIUnitFrames_Target", UIParent)

-- Nothing running: the game's own frames, and every module free.
check("no UI: the game's target frame", U.UnitFrame("target") == TargetFrame)
check("no UI: no replacement player frame", U.Replacement("player") == nil)
check("no UI: the game's loot window", U.LootFrame() == LootFrame)
check("no UI: the map scale is the suite's", U.OwnsWorldMapScale() == false)
for _, name in ipairs({ "XPBarText", "LootRolls", "TotemTimers", "BagOptions", "HideUnitFrames", "MovableWindows" }) do
  check("no UI: " .. name .. " free", by(name) == nil)
end

-- ElvUI: each part locks the modules it takes over, only while that part is on.
running.ElvUI = true
local private = {
  actionbar = { enable = true },
  unitframe = { enable = true, disabledBlizzardFrames = { player = true, target = true, focus = false } },
  general = { loot = true, lootRoll = true, totemTracker = true, worldMap = true },
  bags = { enable = true },
}
ElvUI = { { private = private, global = { general = { smallerWorldMap = true } } } }
check("ElvUI bars hide the XP bar: XP Bar Text steps aside", by("XPBarText") == "ElvUI")
check("ElvUI bars hide the XP bar: Quest XP Bar steps aside", by("QuestXPBar") == "ElvUI")
check("ElvUI bars hide the rep bar: Rep Bar Text steps aside", by("RepBarText") == "ElvUI")
check("ElvUI loot rolls: Loot Rolls steps aside", by("LootRolls") == "ElvUI")
check("ElvUI totem tracker: Totem Timers step aside", by("TotemTimers") == "ElvUI")
check("ElvUI bags: Bag Options steps aside", by("BagOptions") == "ElvUI")
check("ElvUI player frame: Hide Unit Frames steps aside", by("HideUnitFrames") == "ElvUI")
check("ElvUI target frame stands in", U.UnitFrame("target") == ElvUF_Target)
check("ElvUI player frame stands in", U.Replacement("player") == ElvUF_Player)
check("ElvUI keeps the game's focus frame", U.UnitFrame("focus") == FocusFrame)
check("ElvUI loot window stands in", U.LootFrame() == ElvLootFrame)
check("ElvUI smaller map owns the map scale", U.OwnsWorldMapScale() == true)
private.actionbar.enable = false
private.general = { loot = false, lootRoll = false, totemTracker = false, worldMap = true }
private.bags.enable = false
private.unitframe.disabledBlizzardFrames.player = false
private.unitframe.disabledBlizzardFrames.target = false
check("ElvUI bars off: XP Bar Text free", by("XPBarText") == nil)
check("ElvUI loot rolls off: Loot Rolls free", by("LootRolls") == nil)
check("ElvUI totem tracker off: Totem Timers free", by("TotemTimers") == nil)
check("ElvUI bags off: Bag Options free", by("BagOptions") == nil)
check("ElvUI leaves the player frame: Hide Unit Frames free", by("HideUnitFrames") == nil)
check("ElvUI leaves the target frame: the game's", U.UnitFrame("target") == TargetFrame)
check("ElvUI loot window off: the game's", U.LootFrame() == LootFrame)
ElvUI[1].global.general.smallerWorldMap = false
check("ElvUI normal map size: the map scale is the suite's", U.OwnsWorldMapScale() == false)
running.ElvUI = nil
ElvUI = nil

-- EllesmereUI: whole packs, each with its own switch where it has one.
EllesmereUIDB = { profiles = { Default = { addons = {
  EllesmereUIActionBars = {},
  EllesmereUIResourceBars = { totemBar = { enabledClasses = { SHAMAN = true } } },
} } } }
running.EllesmereUIActionBars = true
check("EllesmereUI bars hide the XP bar: XP Bar Text steps aside", by("XPBarText") == "EllesmereUI Action Bars")
EllesmereUIDB.profiles.Default.addons.EllesmereUIActionBars.useBlizzardDataBars = true
check("EllesmereUI keeps the game's data bars: XP Bar Text free", by("XPBarText") == nil)
running.EllesmereUIResourceBars = true
check("EllesmereUI totem bar for shamans: Totem Timers step aside", by("TotemTimers") == "EllesmereUI Resource Bars")
EllesmereUIDB.profiles.Default.addons.EllesmereUIResourceBars.totemBar.enabledClasses = nil
check("EllesmereUI totem bar off: Totem Timers free", by("TotemTimers") == nil)
running.EllesmereUIBags = true
check("EllesmereUI bags: Bag Options steps aside", by("BagOptions") == "EllesmereUI Bags")
ns.Gamepad.On = function() return true end
check("EllesmereUI bags stand down for the gamepad style: Bag Options free", by("BagOptions") == nil)
ns.Gamepad.On = function() return false end
running.EllesmereUIQoL = true
check("EllesmereUI window mover off: Movable Windows free", by("MovableWindows") == nil)
EllesmereUIDB.shifterEnabled = true
check("EllesmereUI window mover on: Movable Windows steps aside", by("MovableWindows") == "EllesmereUI Quality of Life")
running.EllesmereUIUnitFrames = true
check("EllesmereUI unit frames: Hide Unit Frames steps aside", by("HideUnitFrames") == "EllesmereUI Unit Frames")
check("EllesmereUI leaves the game's target frame shown: the game's", U.UnitFrame("target") == TargetFrame)
TargetFrame.parent = hidden
check("EllesmereUI hid the target frame: its own stands in", U.UnitFrame("target") == EllesmereUIUnitFrames_Target)
check("EllesmereUI without a player frame of its own: no replacement", U.Replacement("player") == nil)
check("EllesmereUI keeps the game's loot window", U.LootFrame() == LootFrame)
running = {}

-- A minimap cropped to a band (EllesmereUI's rectangular minimap) keeps pins inside the band.
local insets = { 0, 0, 0, 0 }
Minimap.GetWidth = function() return 140 end
Minimap.GetHitRectInsets = function() return unpack(insets) end
GetMinimapShape = function() return "SQUARE" end
local P = ns.MinimapPins
check("square map: corner spot inside", P.Inside(60, 60) == true)
local x, y = P.ToEdge(10, 100)
check("square map: pin goes to the top edge", math.abs(x - 7) < 0.01 and math.abs(y - 70) < 0.01, x .. "," .. y)
insets = { 0, 0, 17, 17 }
check("cropped map: spot in the cut band is outside", P.Inside(10, 60) == false)
check("cropped map: spot in the band is inside", P.Inside(60, 50) == true)
x, y = P.ToEdge(10, 100)
check("cropped map: pin goes to the band's edge", math.abs(y - 53) < 0.01 and math.abs(x - 5.3) < 0.01, x .. "," .. y)
x, y = P.ToEdge(100, 10)
check("cropped map: side edge unchanged", math.abs(x - 70) < 0.01 and math.abs(y - 7) < 0.01, x .. "," .. y)
GetMinimapShape = function() return "ROUND" end
check("round map ignores the crop", P.Inside(0, 60) == true)

print(checks .. " checks, " .. fails .. " failing")
os.exit(fails == 0 and 0 or 1)
