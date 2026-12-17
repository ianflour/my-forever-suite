-- Checks the suite's fit with ElvUI, EllesmereUI and the popular bag, bar and nameplate addons:
-- which modules step aside for which part, and that their bag slots and action buttons are found.
-- Usage: luajit test_compat.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
UnitGUID = function() return "Player-93-0001" end
UnitName = function() return "Tester" end
GetRealmName = function() return "Testrealm" end
MyForeverSuiteDB = { settings = {} }
MyForeverSuiteCharDB = { known = true }
local running = {}
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return running[name] or H.loaded[name] or false end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
local R = ns.Rivals
ns.Bags.REAGENT = 5
local function by(name)
  local rival = R.Of(name)
  return rival and rival.title or nil
end

-- ElvUI: each part counts only while its own switch is on.
running.ElvUI = true
local private = {
  actionbar = { enable = true },
  unitframe = { enable = true, disabledBlizzardFrames = { player = true, party = false } },
  nameplates = { enable = false },
  chat = { enable = true },
  general = { minimap = { enable = true } },
  tooltip = { enable = true },
  auras = { enable = true, disableBlizzard = true },
  bags = { enable = true },
}
ElvUI = { { private = private, db = { bags = { itemLevel = true } } } }
check("ElvUI action bars: menu bars step aside", by("MovableMenuBars") == "ElvUI")
check("ElvUI action bars: short keybinds step aside", by("ShortKeybinds") == "ElvUI")
check("ElvUI unit frames: elite border steps aside", by("HideEliteBorder") == "ElvUI")
check("ElvUI keeps Blizzard's party frames: Party Frames free", by("PartyFrames") == nil)
check("ElvUI nameplates off: nameplate modules free", by("NameplateColors") == nil)
check("ElvUI chat: Hide Chat steps aside", by("HideChat") == "ElvUI")
check("ElvUI auras: Buff Timers step aside", by("BuffTimers") == "ElvUI")
check("item marks never step aside", by("AlreadyKnown") == nil and by("UpgradeArrows") == nil)
private.unitframe.disabledBlizzardFrames.player = false
check("ElvUI leaves the player frame: Druid Mana Bar free", by("DruidManaBar") == nil)
private.actionbar.enable = false
check("ElvUI action bars off: menu bars free", by("MovableMenuBars") == nil)
private.nameplates.enable = true
check("ElvUI nameplates on: Nameplate Colors steps aside", by("NameplateColors") == "ElvUI")

-- ElvUI bags: slots found from their BagID/SlotID fields.
local function slot(bag, id)
  return { BagID = bag, SlotID = id, GetBagID = function() error("GetBagID taints on ElvUI slots") end,
    GetID = function() return id end, IsVisible = function() return true end,
    GetEffectiveAlpha = function() return 1 end, HookScript = function() end }
end
local holder = { slot(0, 1), slot(0, 2) }
local B = { BagFrames = { { Bags = { [0] = holder } } }, BagFrame = {}, BankFrame = {} }
ElvUI[1].GetModule = function(_, name) return name == "Bags" and B or nil end
local seen = {}
ns.BagAddons.EachButton(function(_, bag, id) seen[#seen + 1] = bag .. ":" .. id end)
check("ElvUI bag slots visited", table.concat(seen, ",") == "0:1,0:2", table.concat(seen, ","))
check("ElvUI item levels follow its setting", ns.BagAddons.ShowsItemLevels() == true)
ElvUI[1].db.bags.itemLevel = false
check("ElvUI item levels off: the suite's show", ns.BagAddons.ShowsItemLevels() == false)
private.bags.enable = false
seen = {}
ns.BagAddons.EachButton(function(_, bag, id) seen[#seen + 1] = bag .. ":" .. id end)
check("ElvUI bags off: no ElvUI slots", #seen == 0)
running.ElvUI = nil

-- EllesmereUI: whole packs, and Forever Essentials features by their own switch.
running.EllesmereUIActionBars = true
running.EllesmereUIRaidFrames = true
check("EllesmereUI Action Bars: menu bars step aside", by("MovableMenuBars") == "EllesmereUI Action Bars")
check("EllesmereUI Raid Frames: Party Frames step aside", by("PartyFrames") == "EllesmereUI Raid & Party Frames")
running.EllesmereUIForeverEssentials = true
EllesmereUIDB = {}
check("Forever Essentials flight timer is on by default", by("FlightTimes") == "EllesmereUI Forever Essentials")
EllesmereUIDB.flightTimer = { enabled = false }
check("its flight timer off: Flight Times free", by("FlightTimes") == nil)
check("its threat meter off by default: Threat Meter free", by("ThreatMeter") == nil)
EllesmereUIDB.threatMeter = { enabled = true }
check("its threat meter on: Threat Meter steps aside", by("ThreatMeter") == "EllesmereUI Forever Essentials")
EllesmereUIDB.questRewards = { mode = "icon" }
check("its quest reward marks on: Best Quest Reward steps aside", by("BestQuestReward") ~= nil)
EllesmereUIDB.questRewards.mode = "none"
check("its quest reward marks off: Best Quest Reward free", by("BestQuestReward") == nil)
running.EllesmereUIQoL = true
check("its loot rolls off: Loot Rolls free", by("LootRolls") == nil)
EllesmereUIDB.profiles = { Default = { addons = { EllesmereUIQoL = { lootRolls = { enabled = true } } } } }
check("its loot rolls on: Loot Rolls steps aside", by("LootRolls") == "EllesmereUI Quality of Life")
EllesmereUIDB.waypointCmd = { enabled = true }
check("its /way on: Waypoints step aside", by("Waypoints") == "EllesmereUI Quality of Life")

-- EllesmereUI bags: the game's bag buttons, found under its windows.
running.EllesmereUIBags = true
local function button(bag, id)
  return { GetBagID = function() return bag end, GetID = function() return id end,
    IsObjectType = function(_, kind) return kind == "Button" end, IsVisible = function() return true end,
    GetEffectiveAlpha = function() return 1 end, HookScript = function() end }
end
local function holderOf(...)
  local kids = { ... }
  return { GetChildren = function() return unpack(kids) end }
end
EUI_Bags = holderOf(holderOf(holderOf(button(1, 4)), holderOf(button(2, 7))))
EUI_Bags.RefreshInventory = function() end
seen = {}
ns.BagAddons.EachButton(function(_, bag, id) seen[#seen + 1] = bag .. ":" .. id end)
table.sort(seen)
check("EllesmereUI bag slots found under its window", table.concat(seen, ",") == "1:4,2:7", table.concat(seen, ","))
local windows = {}
ns.BagAddons.EachWindow(function(frame, bank) if frame == EUI_Bags and not bank then windows[#windows + 1] = frame end end)
check("EllesmereUI backpack is a bag window", #windows == 1)
running.EllesmereUIBags = nil

-- Action buttons of bar addons are found as well as the game's.
running.ElvUI = true
running.Bartender4 = true
_G.ElvUI_Bar3Button5 = { action = 29 }
_G.BT4Button13 = { action = 13 }
_G.EABButton2 = { action = 2 }
local found = {}
ns.ActionButtons.EachBar(function(b, bar, index) found[b] = bar .. "/" .. index end)
check("ElvUI button found with its bar", found[_G.ElvUI_Bar3Button5] == "3/5", found[_G.ElvUI_Bar3Button5])
check("Bartender button 13 is bar 2, slot 1", found[_G.BT4Button13] == "2/1", found[_G.BT4Button13])
check("EllesmereUI button found", found[_G.EABButton2] == "1/2", found[_G.EABButton2])
running.EllesmereUIActionBars = nil
found = {}
ns.ActionButtons.EachBar(function(b) found[b] = true end)
check("buttons of an addon that isn't running aren't used", found[_G.EABButton2] == nil)

print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
