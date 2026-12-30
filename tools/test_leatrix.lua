-- Checks of the Leatrix Plus style modules: AutoAccept, QuestAutomation, AutoVendor,
-- ChatTweaks, GameTweaks, FlightTimes, TooltipTweaks, WindowExtras, AutoDecline.
-- Usage: luajit test_leatrix.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
-- World state the mocks read; set before the packs load, since they keep API locals.
local W = { now = 100, clock = 5000, onTaxi = false, money = 1000000, calls = {}, cvars = {} }
local function called(name, ...) W.calls[#W.calls + 1] = { name, ... } end
local function count(name)
  local n = 0
  for _, c in ipairs(W.calls) do if c[1] == name then n = n + 1 end end
  return n
end
GetTime = function() return W.now end
time = function() return W.clock end
UnitOnTaxi = function() return W.onTaxi end
GetMoney = function() return W.money end
InCombatLockdown = function() return W.combat or false end
C_Timer = { After = function(_, fn) W.after = fn end,
  NewTimer = function(_, fn) W.timer = fn; return { Cancel = function() end } end,
  NewTicker = function(_, fn) W.ticker = fn; return { Cancel = function() W.ticker = nil end } end }
C_CVar = { GetCVar = function(n) return W.cvars[n] end, SetCVar = function(n, v) W.cvars[n] = v end,
  GetCVarBool = function(n) return W.cvars[n] == "1" end }
-- bags: two grays, one locked by Item Lock, one white
W.bags = {
  { 0, 1, { itemID = 1, quality = 0, hyperlink = "|Hitem:1|h", stackCount = 2 } },
  { 0, 2, { itemID = 2, quality = 0, hyperlink = "|Hitem:2|h", stackCount = 1 } },
  { 0, 3, { itemID = 3, quality = 1, hyperlink = "|Hitem:3|h", stackCount = 1 } },
}
C_Container = { UseContainerItem = function(bag, slot)
  called("Use", bag, slot)
  for i, e in ipairs(W.bags) do if e[1] == bag and e[2] == slot then table.remove(W.bags, i) break end end
end, GetContainerItemQuestInfo = function() return {} end }
C_Item = { GetItemInfo = function() return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, 25 end,
  GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, W.itemClass[id] or 15 end,
  IsItemDataCachedByID = function() return true end, GetItemSpell = function() return nil end }
W.itemClass = { [50] = 12, [51] = 7 }
Enum = setmetatable({ ItemClass = { Questitem = 12, Miscellaneous = 15 }, ItemQuality = { Poor = 0, Common = 1 },
  ItemMiscellaneousSubclass = { Junk = 0 }, FlightPathState = { Current = 0, Reachable = 1, Unreachable = 2 },
  TooltipDataType = { Unit = 2, Item = 0 } }, { __index = function() return MOCK end })
GetMoneyString = function(n) return n .. "c" end
-- Unit APIs some modules keep as locals: delegate to swappable test functions.
local U = {}
for _, f in ipairs({ "UnitExists", "UnitIsPlayer", "UnitName", "UnitClass", "UnitIsUnit", "UnitGUID" }) do
  _G[f] = function(...) return (U[f] or function() return nil end)(...) end
end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
ns.Bags.Each = function(fn) for _, e in ipairs(W.bags) do fn(e[1], e[2], e[3]) end end
for _, pack in ipairs({ "LibGroupInvites", "AutoAccept", "AutoGossip", "AutoDecline", "QuestAutomation", "AutoVendor",
    "ChatTweaks", "GameTweaks", "FlightTimes", "TooltipTweaks", "WindowExtras", "HideClutter" }) do
  H.loadAddon(addons, "MyForeverSuite_" .. pack)
end
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
local printed = {}
local function enable(name)
  local m = ns.modules[name]
  local db = {}
  for k, v in pairs(m.defaults) do
    if type(v) == "table" then db[k] = {} else db[k] = v end
  end
  db.enabled = true
  m.db, m.enabled = db, true
  m.Print = function(_, msg) printed[#printed + 1] = msg end
  m.handlers = {}
  m.On = function(self, event, fn) self.handlers[event] = fn end
  if m.OnEnable then m:OnEnable() end
  return m
end
ns.Call = function(fn, ...) return fn(...) end
ns.Keys.IsDown = function(key) return W.keyDown == key end
-- AutoAccept ------------------------------------------------------------------
local aa = enable("AutoAccept")
check("keywords: inv", aa.asksForInvite("inv"))
check("keywords: Invite!", aa.asksForInvite("  Invite! "))
check("keywords: not a sentence", not aa.asksForInvite("can you inv me"))
check("keywords: not secret/nil", not aa.asksForInvite(nil))
-- QuestAutomation ---------------------------------------------------------------
local qa = enable("QuestAutomation")
GetQuestMoneyToGet = function() return W.questMoney or 0 end
GetNumQuestCurrencies = function() return 0 end
GetNumQuestItems = function() return #(W.questItems or {}) end
GetQuestItemInfo = function(_, i) return "x", nil, 1, 1, true, W.questItems[i] end
check("quest items only: turn in", (function() W.questItems = { 50 } return not qa.asksForValuables() end)())
check("trade goods: keep", (function() W.questItems = { 50, 51 } return qa.asksForValuables() end)())
check("gold: keep", (function() W.questItems = {}; W.questMoney = 100 return qa.asksForValuables() end)())
W.questMoney = 0
IsQuestCompletable = function() return true end
CompleteQuest = function() called("CompleteQuest") end
W.questItems = { 50 }
W.keyDown = "shift"
qa.handlers.QUEST_PROGRESS()
check("pause key stops turn in", count("CompleteQuest") == 0)
W.keyDown = nil
qa.handlers.QUEST_PROGRESS()
check("turns in quest", count("CompleteQuest") == 1)
GetNumQuestChoices = function() return W.choices end
GetQuestReward = function(c) called("Reward", c) end
W.choices = 3; qa.handlers.QUEST_COMPLETE()
check("leaves reward choice to player", count("Reward") == 0)
W.choices = 1; qa.handlers.QUEST_COMPLETE()
check("takes the only reward", count("Reward") == 1)
U.UnitExists = function(u) return u == "questnpc" end
U.UnitIsPlayer = function() return W.sharedByPlayer end
AcceptQuest = function() called("AcceptQuest") end
QuestGetAutoAccept = function() return false end
qa.db.shared = false
W.sharedByPlayer = true; qa.handlers.QUEST_DETAIL()
check("player-shared quest left alone when Accept Shared Quests is off", count("AcceptQuest") == 0)
W.sharedByPlayer = false; qa.handlers.QUEST_DETAIL()
check("NPC quest accepted", count("AcceptQuest") == 1)
qa.db.shared = true
W.sharedByPlayer = true; qa.handlers.QUEST_DETAIL()
check("player-shared quest accepted when Accept Shared Quests is on", count("AcceptQuest") == 2)
W.sharedByPlayer = false
C_GossipInfo = {
  GetActiveQuests = function() return { { questID = 7, isComplete = false }, { questID = 8, isComplete = true } } end,
  GetAvailableQuests = function() return { { questID = 9, isTrivial = true }, { questID = 10, repeatable = true } } end,
  SelectActiveQuest = function(id) called("SelectActive", id) end,
  SelectAvailableQuest = function(id) called("SelectAvailable", id) end,
  GetOptions = function() return {} end,
}
qa.handlers.GOSSIP_SHOW()
check("gossip opens the finished quest first", W.calls[#W.calls][1] == "SelectActive" and W.calls[#W.calls][3] == nil
  and W.calls[#W.calls][2] == 8)
C_GossipInfo.GetActiveQuests = function() return {} end
qa.db.trivial = false
qa.handlers.GOSSIP_SHOW()
check("gossip skips gray quest when asked", W.calls[#W.calls][1] == "SelectAvailable" and W.calls[#W.calls][2] == 10)
-- Several repeatables at one NPC: learn what each asks for, pick only those you can hand in.
local QI = qa.internal
local bag = {}
C_Item = C_Item or {}
C_Item.GetItemCount = function(id) return bag[id] or 0 end
ns.QuestieDB = { Quest = function(id) if id == 21 then return { objectives = { { kind = "item", id = 210 } } } end end }
C_GossipInfo.GetAvailableQuests = function() return { { questID = 20, repeatable = true, title = "A" },
  { questID = 21, repeatable = true, title = "B" } } end
qa.handlers.GOSSIP_SHOW()
check("repeatables: the first, nothing known yet", W.calls[#W.calls][2] == 20)
-- its window: needs 10 of item 200, you have 3 -> learned, not handed in
GetQuestID = function() return 20 end
GetTitleText = function() return "A" end
W.questItems = { 200 }
GetQuestItemInfo = function(_, i) return "x", nil, 10, 1, true, W.questItems[i] end
IsQuestCompletable = function() return false end
bag[200] = 3
local before = count("CompleteQuest")
qa.handlers.QUEST_PROGRESS()
check("learned: 10 of item 200", qa.db.needs[20] and qa.db.needs[20][200] == 10)
check("not enough: not handed in", count("CompleteQuest") == before)
local picks = count("SelectAvailable")
qa.handlers.GOSSIP_SHOW()
check("next time: nothing picked (A lacks items, B's item from Questie isn't in your bags)", count("SelectAvailable") == picks)
bag[210] = 1
qa.handlers.GOSSIP_SHOW()
check("the second repeatable, once you have its item", W.calls[#W.calls][1] == "SelectAvailable" and W.calls[#W.calls][2] == 21)
bag[200] = 25
qa.handlers.GOSSIP_SHOW()
check("enough for the first again: it comes first", W.calls[#W.calls][2] == 20)
IsQuestCompletable = function() return true end
before = count("CompleteQuest")
W.questItems = { 51 } -- a trade good
GetQuestItemInfo = function(_, i) return "x", nil, 10, 1, true, W.questItems[i] end
qa.handlers.QUEST_PROGRESS()
check("trade goods for a repeatable: left to you by default", count("CompleteQuest") == before)
qa.db.repeatItems = true
qa.handlers.GOSSIP_SHOW()
qa.handlers.QUEST_PROGRESS()
check("Hand In Items for Repeatables: handed in", count("CompleteQuest") == before + 1)
qa.db.needs = {}
-- AutoVendor ----------------------------------------------------------------------
ns.modules.ItemLock = { enabled = true, db = { locked = { [2] = true } } }
CanMerchantRepair = function() return true end
GetRepairAllCost = function() return 5000, true end
RepairAllItems = function(guild) called("Repair", guild) end
IsInGuild = function() return false end
local av = enable("AutoVendor")
av.handlers.MERCHANT_SHOW()
check("sold only the unlocked gray", count("Use") == 1 and W.calls[#W.calls][2] == 0 and W.calls[#W.calls][3] == 1)
check("no repair before the junk is sold", count("Repair") == 0)
check("summary says 1 item for 50c", printed[#printed] and printed[#printed]:find("Sold 1 junk", 1, true) ~= nil,
  printed[#printed])
W.after()
check("repaired from own money after selling", count("Repair") == 1)
-- GameTweaks ------------------------------------------------------------------------
W.cvars = { ffxDeath = "1", ffxNether = "1", ffxGlow = "1", weatherDensity = "3", cameraDistanceMaxZoomFactor = "1.9",
  nameplateShowEnemies = "1" }
local gt = enable("GameTweaks")
check("camera zoom set", W.cvars.cameraDistanceMaxZoomFactor == "4")
gt.db.weather = true; gt.OnOptionChanged("weather")
check("weather off", W.cvars.weatherDensity == "0")
gt.db.weather = false; gt.OnOptionChanged("weather")
check("weather restored to player's value", W.cvars.weatherDensity == "3")
gt.enabled = false; gt.OnDisable()
check("camera restored on disable", W.cvars.cameraDistanceMaxZoomFactor == "1.9")
-- FlightTimes ------------------------------------------------------------------------
local ft = enable("FlightTimes")
GetTaxiMapID = function() return 1415 end
C_TaxiMap = { GetAllTaxiNodes = function() return {
  { nodeID = 2, slotIndex = 1, state = 0 }, { nodeID = 4, slotIndex = 2, state = 1 },
  { nodeID = 6, slotIndex = 3, state = 1 } } end }
GetNumRoutes = function(slot) return slot == 3 and 2 or 1 end
TaxiGetNodeSlot = function(slot, route, source)
  if slot == 2 then return source and 1 or 2 end
  if route == 1 then return source and 1 or 2 end
  return source and 2 or 3
end
ns.Taxi.ROUTES[2] = { [4] = 600, [6] = 900 }
ns.Taxi.ROUTES[4] = { [6] = 300 }
local from, to, known, estimate = ft.forSlot(3)
check("two-hop route found", from == 2 and to == 6 and known == nil and estimate == 30, tostring(estimate))
ft.onTakeTaxi(2)
W.onTaxi = true; ft.check()
check("flight started", ft.provider.Current() ~= nil and ft.provider.Current().estimate == 20)
check("saved for reload", ft.db.flight.from == 2 and ft.db.flight.to == 4)
W.now = 100 + 47; W.onTaxi = false; ft.check()
check("time learned", ft.provider.Time(2, 4) == 47 and ft.db.times["2>4"] == 47)
check("last flight", ft.provider.Last() and ft.provider.Last().seconds == 47)
check("not flying after landing", ft.provider.Current() == nil and next(ft.db.flight) == nil)
check("provider registered", ns.Providers.Get("flights") == ft.provider)
check("clock format", ft.clock(125) == "2:05")
-- TooltipTweaks ----------------------------------------------------------------------
local tt = enable("TooltipTweaks")
U.UnitExists = function(u) return u == "mouseovertarget" end
U.UnitIsUnit = function() return false end
U.UnitName = function() return "Bob" end
U.UnitIsPlayer = function() return true end
U.UnitClass = function() return "Mage", "MAGE" end
CUSTOM_CLASS_COLORS = nil
RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
local text, r = tt.targetText("mouseover")
check("target line", text == "Target: Bob" and r == 0.25, text)
-- ChatTweaks history ------------------------------------------------------------------
local frame1 = { lines = { { "hello", 1, 1, 1 }, { "world", 1, 0, 0 } }, added = {} }
function frame1:GetNumMessages() return #self.lines end
function frame1:GetMessageInfo(i) local l = self.lines[i] return l[1], l[2], l[3], l[4] end
function frame1:AddMessage(t) self.added[#self.added + 1] = t end
ChatFrame1 = frame1
local ct = ns.modules.ChatTweaks
ct.db = { history = true, historyLines = 1, saved = {} }
ct.saveHistory()
check("history keeps the last N lines", #ct.db.saved[1] == 1 and ct.db.saved[1][1][1] == "world")
ct.restoreHistory()
check("history put back with a marker", frame1.added[1] == "world" and #frame1.added == 2)
-- WindowExtras --------------------------------------------------------------------------
local we = ns.modules.WindowExtras
check("wowhead url", we.questURL(123) == "https://www.wowhead.com/forever/quest=123")
GetNumTrainerServices = function() return 3 end
GetTrainerServiceInfo = function(i) return "s", "", i == 2 and "used" or "available" end
GetTrainerServiceCost = function(i) return i * 100 end
local list, cost = we.available()
check("trainer: available services and cost", #list == 2 and cost == 400)
-- AutoGossip ---------------------------------------------------------------------------------
local ag = enable("AutoGossip")
U.UnitGUID = function() return W.npcGUID end
W.npcGUID = "Creature-0-3110-0-47-5678-0000ABCD"
check("npc key from guid", ag.npcKey(W.npcGUID) == "Creature:5678", ag.npcKey(W.npcGUID))
check("players have no npc key", ag.npcKey("Player-93-0001") == nil)
W.options = { { gossipOptionID = 11, name = "Show me where I can fly." } }
C_GossipInfo = {
  GetActiveQuests = function() return W.active or {} end,
  GetAvailableQuests = function() return W.availableQ or {} end,
  GetOptions = function() return W.options end,
  SelectOption = function(id) called("SelectOption", id) end,
}
ag.handlers.GOSSIP_SHOW()
check("picks the only option", count("SelectOption") == 1)
W.now = W.now + 0.5; ag.handlers.GOSSIP_SHOW()
check("no instant repeat (loop guard)", count("SelectOption") == 1)
W.now = W.now + 5; W.availableQ = { { questID = 1 } }; ag.handlers.GOSSIP_SHOW()
check("quests first: does nothing", count("SelectOption") == 1)
W.availableQ = nil
W.options = { { gossipOptionID = 21, name = "Train me." }, { gossipOptionID = 22, name = "Reset talents." } }
W.now = W.now + 5; ag.handlers.GOSSIP_SHOW()
check("two options: waits for player", count("SelectOption") == 1)
W.keyDown = "ctrl"; ag.onSelect(21); W.keyDown = nil
check("ctrl-click remembers", ag.db.choices["Creature:5678"] and ag.db.choices["Creature:5678"].id == 21)
W.now = W.now + 5; ag.handlers.GOSSIP_SHOW()
check("remembered option chosen", count("SelectOption") == 2 and W.calls[#W.calls][2] == 21)
W.keyDown = "shift"; W.now = W.now + 5; ag.handlers.GOSSIP_SHOW(); W.keyDown = nil
check("pause key shows the window", count("SelectOption") == 2)
ag.onConfirm(nil, 21)
check("confirm-needing option forgotten", ag.db.choices["Creature:5678"] == nil)
W.keyDown = "ctrl"; ag.onSelect(22); ag.onSelect(22); W.keyDown = nil
check("ctrl-click again forgets", ag.db.choices["Creature:5678"] == nil)
W.options = { { gossipOptionID = 21, name = "Train me.", orderIndex = 0 }, { gossipOptionID = 22, name = "Reset talents.", orderIndex = 1 } }
W.keyDown = "ctrl"; ag.onSelectByIndex(1); W.keyDown = nil
check("ctrl-click by window position remembers", ag.db.choices["Creature:5678"] and ag.db.choices["Creature:5678"].id == 22)
ag.db.choices["Creature:5678"] = nil
W.options = { { gossipOptionID = 31, name = "Make this inn your home.", icon = 132052 } }
W.now = W.now + 5; ag.handlers.GOSSIP_SHOW()
check("innkeeper bind never picked as only option", count("SelectOption") == 2)
W.keyDown = "ctrl"; ag.onSelect(31); W.keyDown = nil
check("innkeeper bind never remembered", ag.db.choices["Creature:5678"] == nil)
ag.db.choices["Creature:5678"] = { id = 31, name = "Make this inn your home." }
W.now = W.now + 5; ag.handlers.GOSSIP_SHOW()
check("old remembered bind ignored", count("SelectOption") == 2)
check("bind spotted by name alone", ag.setsHearthstone({ name = "Make this inn your home." }))
check("vendor option not a bind", not ag.setsHearthstone({ name = "Let me browse your goods.", icon = 132060 }))
-- AutoDecline shared quests --------------------------------------------------------------
local ad = ns.modules.AutoDecline
check("AutoDecline has the new options", ad.defaults.sharedQuests == false and ad.defaults.joinRequests == false)
for _, e in ipairs(H.errors) do io.write("ERR ", e, "\n") end
io.write(fails == 0 and "all passed\n" or (fails .. " failed\n"))
os.exit(fails == 0 and 0 or 1)
