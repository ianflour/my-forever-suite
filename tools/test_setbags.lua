-- Checks of Set Bags: a special bag (quiver, soul bag) never gets a set item, and a move the game
-- refuses isn't counted as moved nor retried.
-- Usage: luajit test_setbags.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
-- Bags: 0 = backpack (item 100 in slot 1), 1 = normal bag (empty), 2 = quiver (family 1, empty).
local bags = { [0] = { 100 }, [1] = { false, false }, [2] = { false } }
local families = { [0] = 0, [1] = 0, [2] = 1 }
local cursor, refuse = nil, false
C_Container = {
  GetContainerNumSlots = function(b) return bags[b] and #bags[b] or 0 end,
  GetContainerItemID = function(b, s) return bags[b] and bags[b][s] or nil end,
  GetContainerItemInfo = function(b, s) local id = bags[b] and bags[b][s] if id then return { itemID = id } end end,
  GetContainerNumFreeSlots = function(b) return 1, families[b] end,
  PickupContainerItem = function(b, s)
    if cursor then
      if refuse then return end
      bags[b][s] = cursor.id; bags[cursor.bag][cursor.slot] = false; cursor = nil
    else
      cursor = { id = bags[b][s], bag = b, slot = s }
    end
  end,
}
GetCursorInfo = function() return cursor and "item" or nil end
ClearCursor = function() cursor = nil end
C_Item = { GetItemFamily = function() return 0 end }
C_EquipmentSet = {
  GetEquipmentSetIDs = function() return { 1 } end,
  GetEquipmentSetInfo = function() return "Tank" end,
  GetItemIDs = function() return { 100 } end,
}
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
ns.Bags.LAST = 2
assert(H.loadAddon(addons, "MyForeverSuite_SetBags"), "SetBags loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local M = ns.modules.SetBags
local I = M.internal
rawset(M, "db", { bags = {}, chat = true })
rawset(M, "enabled", true)

check(I.fits(100, 1) == true, "a normal bag takes anything")
check(I.fits(100, 2) == false, "a quiver doesn't take a set item")
C_Item.GetItemFamily = function() return 1 end
check(I.fits(100, 2) == true, "a quiver takes arrows")
C_Item.GetItemFamily = function() return 0 end

M.db.bags.Tank = 2
check(I.moveOne() == false and bags[0][1] == 100, "set assigned to a quiver: nothing moves")
M.db.bags.Tank = 1
refuse = true
check(I.moveOne() == true and I.moved() == 0 and cursor == nil, "refused move: not counted, cursor cleared")
check(I.moveOne() == false, "refused item isn't retried")
print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
