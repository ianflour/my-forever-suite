-- Checks of fixes from the module audit: secret tables in Group Finder Filters, Junk Delete leaving
-- Item Lock's items alone, Item Lock's danger windows, Bag Clicks with holes in a bag's button list,
-- Gathering Tracking's blocked-action match, Item Quests leaving out hidden quests, Flag Carriers.
-- Usage: luajit test_auditfixes.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
-- A table the game keeps secret: any table marked here.
local secretTables = setmetatable({}, { __mode = "k" })
issecretvalue = function() return false end
canaccesstable = function(t) return not secretTables[t] end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
SlashCmdList = {}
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
local function load(name)
  check(H.loadAddon(addons, "MyForeverSuite_" .. name), name .. " loads")
  local m = ns.modules[name]
  local db = {}
  for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
  rawset(m, "db", db)
  rawset(m, "Print", function() end)
  return m, m.internal
end
local function secret(t)
  secretTables[t] = true
  return t
end

-- ns.IsTable.
check(ns.IsTable({}) and not ns.IsTable(secret({})) and not ns.IsTable("x") and not ns.IsTable(nil), "IsTable: plain yes, secret no")
local savedCan = canaccesstable
canaccesstable = false
issecrettable = function(t) return secretTables[t] and true or false end
check(ns.IsTable({}) and not ns.IsTable(secret({})), "IsTable falls back to issecrettable")
issecrettable = false
check(ns.IsTable(secret({})), "IsTable: neither check in the client, a table is readable")
canaccesstable, issecrettable = savedCan, nil

-- Group Finder Filters: secret tables never error and never hide a listing.
local gff, GF = load("GroupFinderFilters")
local results = {
  [1] = { info = { numMembers = 1 }, player = { lfgRoles = secret({ tank = true }), classFilename = "WARRIOR" } },
  [2] = { info = { numMembers = 3, activityIDs = secret({ 9 }) }, counts = secret({ TANK = 1, HEALER = 1, DAMAGER = 2 }) },
  [3] = { info = { numMembers = 3, activityID = 9 }, counts = { TANK = 1, HEALER = 1, DAMAGER = 1 } },
}
C_LFGList = {
  GetSearchResultInfo = function(id) return results[id].info end,
  GetSearchResultPlayerInfo = function(id) return results[id].player end,
  GetSearchResultMemberCounts = function(id) return results[id].counts end,
  GetActivityInfoTable = function() return { maxNumPlayers = 5, fullName = "Deadmines" } end,
}
gff.db.offer.DAMAGER = true
local ok, m1 = pcall(GF.Matches, 1)
check(ok and m1 == true, "secret roles: the player passes the filter")
gff.db.offer.DAMAGER = nil
gff.db.need.HEALER = true
local ok2, m2 = pcall(GF.Matches, 2)
check(ok2 and m2 == true, "secret role counts: the group passes the filter")
check(GF.Matches(3) == false, "readable counts still filter")
local ok3, vis = pcall(GF.Visible, secret({ 1, 2, 3 }))
check(ok3 and #vis == 0, "a secret result list: nothing to walk, no error")
local ok4, text = pcall(GF.RoleText, 2, results[2].info)
check(ok4 and type(text) == "string", "role text with secret counts")
gff.db.need.HEALER = nil

-- Junk Delete skips items Item Lock protects.
local lock = load("ItemLock")
local jd, JD = load("JunkDelete")
ns.Bags.IsJunk = function() return true end
local junk = { itemID = 4242, hyperlink = "item:4242", quality = 0 }
check(JD.eligible(0, 1, junk) == true, "junk is eligible")
lock.db.locked[4242] = true
rawset(lock, "enabled", false)
check(JD.eligible(0, 1, junk) == true, "Item Lock off: its list doesn't count")
rawset(lock, "enabled", true)
check(JD.eligible(0, 1, junk) == false and ns.ItemLocked(4242), "a locked item is never deleted")
check(not ns.ItemLocked(nil) and not ns.ItemLocked(1), "unlocked items")

-- Item Lock: trade, mail and auction windows count as danger.
local function shownFrame(on) return { IsShown = function() return on end } end
MerchantFrame, TradeFrame, SendMailFrame, AuctionHouseFrame = shownFrame(false), shownFrame(false), shownFrame(false), false
SpellIsTargeting = function() return false end
check(lock.internal.danger() == false, "no window open: no danger")
TradeFrame = shownFrame(true)
check(lock.internal.danger() == true, "trade window: danger")
TradeFrame, SendMailFrame = shownFrame(false), shownFrame(true)
check(lock.internal.danger() == true, "send mail: danger")
SendMailFrame, AuctionHouseFrame = shownFrame(false), shownFrame(true)
check(lock.internal.danger() == true, "auction house: danger")
AuctionHouseFrame = false

-- Bag Clicks: holes in a bag frame's button list are skipped.
check(H.loadAddon(addons, "MyForeverSuite_LibBagClicks"), "LibBagClicks loads")
local placed = {}
local button = { IsVisible = function() return true end, GetBagID = function() return 0 end, GetID = function() return 3 end }
local bagFrame = {
  IsVisible = function() return true end, GetEffectiveAlpha = function() return 1 end,
  EnumerateValidItems = function()
    local list, i = { [1] = false, [2] = button, [3] = {} }, 0
    return function()
      i = i + 1
      if i <= 3 then return i, list[i] or nil end
    end
  end,
}
local savedFrames, savedEach, savedPad = ns.ItemButtons.Frames, ns.BagAddons.EachButton, ns.Gamepad.On
ns.ItemButtons.Frames = function() return { bagFrame } end
ns.BagAddons.EachButton = function() end
ns.Gamepad.On = function() return false end
C_Container = C_Container or {}
C_Container.GetContainerItemID = function() return 77 end
local set = ns.BagClicks.New({ enabled = true }, function(id) return id end, function() end)
set.Clear = function() end
set.Place = function(_, b, bag, slot, value) placed[#placed + 1] = { b, bag, slot, value } end
local okB, errB = pcall(set.Update, set)
check(okB, "nil and bare buttons don't break the scan: " .. tostring(errB))
check(#placed == 1 and placed[1][1] == button and placed[1][3] == 3 and placed[1][4] == 77, "the real button gets its overlay")
ns.ItemButtons.Frames, ns.BagAddons.EachButton, ns.Gamepad.On = savedFrames, savedEach, savedPad

-- Gathering Tracking: a blocked SetTracking from any suite pack stops the swapping.
local gt, GT = load("GatheringTracking")
GT.onBlocked("ADDON_ACTION_BLOCKED", "SomeOtherAddon", "C_Minimap.SetTracking()")
check(not GT.IsBlocked(), "another addon's block is not ours")
GT.onBlocked("ADDON_ACTION_BLOCKED", "MyForeverSuite_GatheringTracking", "UseAction()")
check(not GT.IsBlocked(), "another action is not ours")
GT.onBlocked("ADDON_ACTION_BLOCKED", nil, nil)
check(not GT.IsBlocked(), "no names: nothing happens")
GT.onBlocked("ADDON_ACTION_BLOCKED", "MyForeverSuite_GatheringTracking", "C_Minimap.SetTracking()")
check(GT.IsBlocked(), "the pack's own blocked SetTracking")

-- Item Quests: quests Questie hides never show; quests left out count into "+N more".
local it = load("ItemTooltips")
local IQ = it.internal.itemQuests
check(IQ ~= nil, "Item Quests internals")
if IQ then
  local Q = ns.QuestieDB
  local hiddenQ = { [2] = true }
  Q.Hidden = function(id) return hiddenQ[id] or false end
  Q.ItemQuests = function(item) if item == 10 then return { { id = 1 }, { id = 2 }, { id = 3 } } end end
  Q.Quest = function(id) return { name = "Quest " .. id, level = 10 } end
  Q.HasRace = function() return true end
  Q.HasClass = function() return true end
  UnitRace = function() return "Human", "Human", 1 end
  UnitClass = function() return "Warrior", "WARRIOR", 1 end
  C_QuestLog = { GetLogIndexForQuestID = function() return nil end, IsQuestFlaggedCompleted = function() return false end }
  local list = IQ.playerQuests(10)
  local ids = {}
  for _, e in ipairs(list or {}) do ids[#ids + 1] = e.id end
  check(#ids == 2 and ids[1] == 1 and ids[2] == 3, "a hidden quest is left out: " .. table.concat(ids, ","))
end

-- Flag Carriers: the macro keeps Name-Realm; the class is looked up once per name.
local fc, FC = load("FlagCarriers")
local scans = 0
GetNumBattlefieldScores = function() scans = scans + 1 return 1 end
C_PvP = { GetScoreInfo = function() return { name = "Ann-Realm", classToken = "MAGE" } end }
GetBattlefieldScore = function() return nil end
local clock = 100
GetTime = function() return clock end
check(FC.classOf("Ann-Realm") == "MAGE" and FC.classOf("Ann") == "MAGE" and scans == 1, "class remembered by name")
check(FC.classOf("Zed") == nil and FC.classOf("Zed") == nil and scans == 2, "an unknown name waits before another scan")
clock = 110
FC.classOf("Zed")
check(scans == 3, "and is looked for again later")
local attrs = {}
local fakeButton = { SetAttribute = function(_, k, v) attrs[k] = v end }
FC.carriers.Alliance = "Ann-Realm"
-- The buttons table is local to the module: drive applyTargets through a button of our own.
local ok5 = pcall(function()
  local i = 1
  while true do
    local name, value = debug.getupvalue(FC.applyTargets, i)
    if not name then break end
    if name == "buttons" then value.Alliance = fakeButton end
    i = i + 1
  end
  FC.applyTargets()
end)
check(ok5 and attrs.macrotext == "/targetexact Ann-Realm", "the macro targets the full Name-Realm: " .. tostring(attrs.macrotext))

-- Work moved from login to first use.
-- New Item: the packed id ranges unpack on first use and answer like the old table.
local NI = ns.NewItems
check(ns.TableData.newItems == nil and type(ns.TableData.newItemsPacked) == "string", "new item ranges stay packed until used")
check(NI.Has(5290) and not NI.Has(5289) and not NI.Has(5291), "a one-item range")
check(NI.Has(34085) and NI.Has(34086) and NI.Has(34087) and not NI.Has(34088), "a longer range")
check(NI.Has(291874) and NI.Has(999999) and not NI.Has(1) and not NI.Has("5290"), "the last range, newer ids, bad ids")
check(type(ns.TableData.newItems) == "table" and ns.TableData.newItemsPacked == nil, "unpacked once")

-- Group Finder Filters: the panel waits for the Group Finder to open.
do
  local shown, onShow = false, {}
  LFGBrowseSearchEntry_Update = false
  LFGBrowseFrame = {
    UpdateResults = function() end,
    IsVisible = function() return shown end,
    GetRight = function() return nil end,
    GetEffectiveScale = function() return 1 end,
    HookScript = function(_, script, fn) if script == "OnShow" then onShow[#onShow + 1] = fn end end,
  }
  LFGParentFrame = LFGBrowseFrame
  rawset(gff, "enabled", true)
  GF.setup()
  check(GF.panel() == nil, "no panel while the Group Finder is closed")
  GF.setup()
  check(#onShow == 2, "the open hook is added once: " .. #onShow)
  shown = true
  for _, fn in ipairs(onShow) do fn() end
  check(GF.panel() ~= nil, "the panel is built when the Group Finder opens")
  rawset(gff, "enabled", false)
  LFGBrowseFrame, LFGParentFrame = false, false
end

-- Character Window: tabs, durability bars and item level marks wait for the window to open.
do
  local cw, CW = load("CharacterWindow")
  local hooks = {}
  CharacterFrame = {
    IsShown = function() return false end,
    HookScript = function(_, script, fn) hooks[#hooks + 1] = { script, fn } end,
  }
  PaperDollSidebarTabs = false -- start() itself needs the real window: leave it out
  rawset(cw, "enabled", true)
  CW.updateDetails = function() end
  CW.updateWeaponSkills = function() end
  CW.updateDurability = function() end
  ns.AddOns.WhenLoaded = function(_, fn) fn() end
  cw:OnEnable()
  check(not CW.Opened(), "not built before the window opens")
  check(#hooks == 1 and hooks[1][1] == "OnShow", "waits for the window's OnShow")
  CW.onOpen()
  check(CW.Opened(), "built when the window opens")
  rawset(cw, "enabled", false)
  CharacterFrame = false
end

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
