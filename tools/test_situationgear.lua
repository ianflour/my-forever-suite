-- Checks of Situation Gear: profession bonuses from tooltips, which gear goes on for gathering,
-- fishing and the Argent Dawn, that only better and bound items are used, and that your own gear
-- comes back.
-- Usage: luajit test_situationgear.lua <AddOns dir>
io.stdout:setvbuf("no")
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local now = 100
GetTime = function() return now end
local mounted = false
IsMounted = function() return mounted end
InCombatLockdown = function() return false end
CursorHasItem = function() return false end
GetCursorInfo = function() return nil end
IsInventoryItemLocked = function() return false end
UnitIsDead = function() return true end
local instance = 0
GetInstanceInfo = function() return "Somewhere", "none", 0, "", 5, 0, false, instance end
GetRealZoneText = function() return "Elwynn Forest" end
local standing = 5
C_Reputation = { GetFactionDataByID = function(id) return id == 529 and { reaction = standing } or nil end }
C_TooltipInfo = {}
UNIT_SKINNABLE_LEATHER = "Skinnable"
LootFrame = { IsShown = function() return false end }
-- Items: "item:ID:enchant" links; tooltip text per item ID.
local function link(id, enchant) return "|cffffffff|Hitem:" .. id .. ":" .. (enchant or "") .. "|h[Item " .. id .. "]|h|r" end
local TEXT = {
  [100] = { "Plain Gloves", "Hands" },
  [101] = { "Herb Gloves", "Hands", "Herbalism +5" },
  [102] = { "Miner Gloves", "Hands", "Mining +2" },
  [103] = { "Fishing Hat", "Head", "Equip: Increased Fishing +5." },
  [104] = { "Plain Hat", "Head" },
  [105] = { "Unbound Herb Boots", "Feet", "Herbalism +3" },
  [12846] = { "Argent Dawn Commission", "Trinket" },
  [200] = { "Own Trinket", "Trinket", "Use: Something" },
  [201] = { "Passive Trinket", "Trinket", "Equip: +10 Stamina" },
  [300] = { "Fishing Pole", "Main Hand", "Requires Fishing (1)" },
}
local LOC = { [100] = "INVTYPE_HAND", [101] = "INVTYPE_HAND", [102] = "INVTYPE_HAND", [103] = "INVTYPE_HEAD",
  [104] = "INVTYPE_HEAD", [105] = "INVTYPE_FEET", [12846] = "INVTYPE_TRINKET", [200] = "INVTYPE_TRINKET",
  [201] = "INVTYPE_TRINKET", [300] = "INVTYPE_2HWEAPON" }
local function idOf(l) return tonumber(l:match("item:(%d+)")) end
C_Item = {
  GetItemInfoInstant = function(l)
    local id = type(l) == "number" and l or idOf(l)
    return id, nil, nil, LOC[id], 1, id == 300 and 2 or 4, id == 300 and 20 or 1
  end,
  GetItemInfo = function(l) return "x", l, 2, 10, 1 end,
}
GetInventoryItemID = function(_, slot) return nil end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
-- The player's gear and bags.
local worn = { [10] = link(100), [1] = link(104), [13] = link(200), [14] = link(201) }
local bags = { { link = link(101), bound = true }, { link = link(102), bound = true }, { link = link(103), bound = true },
  { link = link(105), bound = false }, { link = link(12846), bound = true } }
GetInventoryItemID = function(_, slot) return worn[slot] and idOf(worn[slot]) end
ns.Equipment.Worn = function(slot) return worn[slot] end
ns.Equipment.CanUse = function() return true end
ns.Equipment.WeaponSubclass = function(slot) return worn[slot] and idOf(worn[slot]) == 300 and 20 or nil end
ns.Equipment.HasUse = function(l) return idOf(l) == 200 end
ns.Bags.Each = function(fn)
  for i, b in ipairs(bags) do
    if b.link then
      local a, b2, c, d = fn(0, i, { hyperlink = b.link, isBound = b.bound, itemID = idOf(b.link), isLocked = false })
      if a ~= nil then return a, b2, c, d end
    end
  end
end
local swaps = 0
ns.Equipment.Swap = function(_, bagSlot, inv)
  local b = bags[bagSlot]
  b.link, worn[inv] = worn[inv], b.link
  swaps = swaps + 1
  return true
end
ns.Equipment.Unequip = function(inv)
  bags[#bags + 1] = { link = worn[inv], bound = true }
  worn[inv] = nil
  return true
end
ns.ItemButtons.TooltipLines = function(l)
  local out = {}
  for i, text in ipairs(TEXT[idOf(l)] or {}) do out[i] = { leftText = text } end
  return out
end
local ranks = { [182] = 150, [186] = 0, [356] = 100, [393] = 50 }
ns.Professions.Rank = function(line) return ranks[line] end
ns.Professions.LineName = function(line) return ({ [182] = "Herbalism", [186] = "Mining", [356] = "Fishing", [393] = "Skinning" })[line] end
ns.Professions.Node = function(name) if name == "Peacebloom" then return { 182, 1, 2447 } end if name == "Copper Vein" then return { 186, 1, 2770 } end end
ns.Units.PlayerBusy = function() return nil end
assert(H.loadAddon(addons, "MyForeverSuite_SituationGear"), "load")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local M = ns.modules.SituationGear
check(M ~= nil, "module registered")
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local I = M.internal
check(I.Bonus(link(101), 182) == 5, "Herbalism +5 read from the tooltip")
check(I.Bonus(link(103), 356) == 5, "Increased Fishing +5 read")
check(I.Bonus(link(300), 356) == 0, "a Requires line isn't a bonus")
-- Hovering an herb: the herb gloves go on, the unbound boots don't.
I.OnObject(GameTooltip, { lines = { { leftText = "Peacebloom" } } })
I.Update()
check(idOf(worn[10]) == 101, "herb gloves on after pointing at an herb")
check(worn[8] == nil, "unbound boots left alone (would bind)")
check(db.worn[10] and db.worn[10].back, "own gloves remembered")
-- A vein: Mining isn't learned, so nothing changes.
I.OnObject(GameTooltip, { lines = { { leftText = "Copper Vein" } } })
I.Update()
check(idOf(worn[10]) == 101, "no Mining gear: Mining isn't learned")
-- Time passes: own gloves come back.
now = now + 25
I.Update()
check(idOf(worn[10]) == 100 and db.worn[10] == nil, "own gloves back after the linger time")
-- Mounted: pointing at an herb does nothing.
mounted = true
I.OnObject(GameTooltip, { lines = { { leftText = "Peacebloom" } } })
mounted = false
I.Update()
check(idOf(worn[10]) == 100, "nothing swaps while mounted")
-- Fishing pole in hand: fishing hat goes on; off again when the pole goes.
worn[16] = link(300)
I.Update()
check(idOf(worn[1]) == 103, "fishing hat on with a pole in hand")
worn[16] = nil
I.Update()
check(idOf(worn[1]) == 104, "own hat back when the pole is put away")
-- Argent Dawn: in Stratholme the Commission goes in the slot of the trinket without a use.
instance = 329
I.Update()
check(idOf(worn[14]) == 12846 and idOf(worn[13]) == 200, "Commission replaces the passive trinket in Stratholme")
standing = 8
I.Update()
check(idOf(worn[14]) == 201, "own trinket back at Exalted")
standing = 6
I.Update()
check(idOf(worn[14]) == 12846, "Honored in Stratholme: trash still gives rep, Commission on")
standing = 7
I.Update()
check(idOf(worn[14]) == 201, "Revered in Stratholme: kills give no rep, own trinket back")
instance = 0
C_Map = { GetBestMapForUnit = function() return 1423 end }
standing = 5
I.Update()
check(idOf(worn[14]) == 12846, "Friendly in Eastern Plaguelands: Commission on")
standing = 6
I.Update()
check(idOf(worn[14]) == 201, "Honored in the Plaguelands: kills give no rep, own trinket back")
C_Map = nil
standing = 5
instance = 0
I.Update()
check(idOf(worn[14]) == 201 and next(db.worn) == nil, "outside: nothing left over")
-- Mount Gear holding a slot: it's left alone.
ns.modules.MountGear = { enabled = true, db = { worn = { [14] = { put = "x", back = "y" } } } }
instance = 329
I.Update()
check(idOf(worn[13]) == 12846 and idOf(worn[14]) == 201, "Mount Gear's slot skipped: the other trinket slot is used")
for _, e in ipairs(H.errors) do print("ERROR " .. e) end
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
