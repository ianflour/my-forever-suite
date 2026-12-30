local _, ns = ...
local ipairs, pairs, pcall, type, select = ipairs, pairs, pcall, type, select
local UnitExists, UnitIsPlayer = UnitExists, UnitIsPlayer
local L = ns.L
local Keys = ns.Keys
local module = ns.NewModule("QuestAutomation", L.QUESTAUTOMATION_DESC, {
enabled = false,
accept = true,
shared = true,
turnIn = true,
gossip = true,
trivial = true,
repeatable = true,
repeatItems = false,
pause = "shift",
needs = {},
})
module.title = L.QUESTAUTOMATION_TITLE
module.category = "quests"
module.added = "1.12.0"
module.options = {
{ key = "accept", name = L.QUESTAUTOMATION_ACCEPT, description = L.QUESTAUTOMATION_ACCEPT_DESC },
{ key = "shared", name = L.QUESTAUTOMATION_SHARED, description = L.QUESTAUTOMATION_SHARED_DESC, added = "1.12.0" },
{ key = "turnIn", name = L.QUESTAUTOMATION_TURN_IN, description = L.QUESTAUTOMATION_TURN_IN_DESC },
{ key = "gossip", name = L.QUESTAUTOMATION_GOSSIP, description = L.QUESTAUTOMATION_GOSSIP_DESC },
{ key = "trivial", name = L.QUESTAUTOMATION_TRIVIAL, description = L.QUESTAUTOMATION_TRIVIAL_DESC,
requires = "gossip" },
{ key = "repeatable", name = L.QUESTAUTOMATION_REPEATABLE, description = L.QUESTAUTOMATION_REPEATABLE_DESC,
requires = "gossip" },
{ key = "repeatItems", name = L.QUESTAUTOMATION_REPEAT_ITEMS, description = L.QUESTAUTOMATION_REPEAT_ITEMS_DESC,
requires = "repeatable", added = "1.51.0" },
Keys.Option("pause", L.QUESTAUTOMATION_PAUSE, L.QUESTAUTOMATION_PAUSE_DESC),
}
module.internal = {}
local internal = module.internal
-- the repeatable just picked, and what learns its items (both set further down)
local lastPick, learn
local QUEST_ITEM = Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
local function paused()
return Keys.IsDown(module.db.pause)
end
local function sharedByPlayer()
for _, unit in ipairs({ "questnpc", "npc" }) do
if UnitExists(unit) and ns.IsTrue(UnitIsPlayer(unit)) then
return true
end
end
return false
end
-- Accepting -----------------------------------------------------------------
local function onDetail()
learn(false)
lastPick = nil
if paused() then
return
end
if sharedByPlayer() then
if not module.db.shared then
return
end
elseif not module.db.accept then
return
end
if QuestGetAutoAccept and ns.IsTrue(QuestGetAutoAccept()) then
if AcknowledgeAutoAcceptQuest then
AcknowledgeAutoAcceptQuest()
end
return
end
AcceptQuest()
end
local function onAcceptConfirm()
-- A party member started an escort or shared-start quest: "X has started Y. Do you want to join?"
if (module.db.accept or module.db.shared) and not paused() and ConfirmAcceptQuest then
ConfirmAcceptQuest()
ns.ClosePopup("QUEST_ACCEPT")
end
end
-- Turning in ----------------------------------------------------------------
-- Only hand in what is plainly quest loot: never gold, currencies or trade goods
-- (cloth, ore) that the player may want to keep.
local function asksForValuables(itemsAllowed)
if GetQuestMoneyToGet then
local money = GetQuestMoneyToGet()
if ns.IsNumber(money) and money > 0 then
return true
end
end
if GetNumQuestCurrencies then
local currencies = GetNumQuestCurrencies()
if ns.IsNumber(currencies) and currencies > 0 then
return true
end
end
local count = GetNumQuestItems and GetNumQuestItems() or 0
if not ns.IsNumber(count) then
return true
end
if itemsAllowed then
return false
end
for i = 1, count do
local itemID = select(6, GetQuestItemInfo("required", i))
if not ns.IsNumber(itemID) then
local link = GetQuestItemLink and GetQuestItemLink("required", i)
itemID = ns.IsText(link) and C_Item.GetItemInfoInstant(link) or nil
end
if not itemID then
return true
end
local classID = select(6, C_Item.GetItemInfoInstant(itemID))
if classID ~= QUEST_ITEM then
return true
end
end
return false
end
module.asksForValuables = asksForValuables
-- Repeatable quests ----------------------------------------------------------
-- What each repeatable asks for is learned from its window (item and count), so of several at
-- one NPC only those you can hand in are picked, and the same one is handed in again while you
-- have enough. Keyed by quest ID, or by title where the game gives no ID (greeting windows).
local function have(itemID)
local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(itemID)
if not ns.IsNumber(count) and _G.GetItemCount then
count = _G.GetItemCount(itemID)
end
return ns.IsNumber(count) and count or 0
end
internal.have = have
function internal.CanHandIn(questID, title)
local needs = module.db.needs
local need = questID and needs[questID] or title and needs[title]
if need then
for itemID, count in pairs(need) do
if have(itemID) < count then
return false
end
end
return true
end
-- not learned yet: the items Questie lists, at least one of each
local quest = questID and ns.QuestieDB and ns.QuestieDB.Quest and ns.QuestieDB.Quest(questID)
if quest and type(quest.objectives) == "table" then
for _, objective in ipairs(quest.objectives) do
if objective.kind == "item" and have(objective.id) < 1 then
return false
end
end
end
return true
end
local function currentIDs()
local id = _G.GetQuestID and _G.GetQuestID()
local title = _G.GetTitleText and _G.GetTitleText()
return ns.IsNumber(id) and id > 0 and id or nil, ns.IsText(title, true) and title or nil
end
-- Notes what the open repeatable asks for (nothing, for one you accept and then do).
function learn(asks)
if not lastPick then
return
end
local id, title = currentIDs()
if not (id and id == lastPick.id or title and title == lastPick.title) then
return
end
local need = {}
if asks then
for i = 1, GetNumQuestItems and GetNumQuestItems() or 0 do
local _, _, count, _, _, itemID = GetQuestItemInfo("required", i)
if not ns.IsNumber(itemID) then
local link = GetQuestItemLink and GetQuestItemLink("required", i)
itemID = ns.IsText(link) and C_Item.GetItemInfoInstant(link) or nil
end
if ns.IsNumber(itemID) and ns.IsNumber(count) then
need[itemID] = count
end
end
end
module.db.needs[id or title] = need
end
internal.learn = learn
local function onProgress()
learn(true)
local repeats = lastPick and lastPick.repeats
lastPick = nil
if not module.db.turnIn or paused() then
return
end
if ns.IsTrue(IsQuestCompletable()) and not asksForValuables(repeats and module.db.repeatItems) then
CompleteQuest()
end
end
local function onComplete()
if not module.db.turnIn or paused() then
return
end
local choices = GetNumQuestChoices()
if not ns.IsNumber(choices) or choices > 1 then
return
end
GetQuestReward(choices == 1 and 1 or nil)
end
-- Gossip and greetings ------------------------------------------------------
local function wanted(quest)
if quest.isTrivial and not module.db.trivial then
return false
end
local repeats = quest.repeatable or (quest.frequency and quest.frequency ~= 0)
if not repeats then
return true
end
return module.db.repeatable and internal.CanHandIn(quest.questID, quest.title)
end
internal.wanted = wanted
local function pick(quest)
local repeats = quest.repeatable or (quest.frequency and quest.frequency ~= 0)
lastPick = { id = quest.questID, title = quest.title, repeats = repeats and true or false }
end
local function onGossip()
local gossip = C_GossipInfo
if not gossip or paused() then
return
end
local db = module.db
if db.gossip and db.turnIn and gossip.GetActiveQuests then
for _, quest in ipairs(gossip.GetActiveQuests() or {}) do
if quest.isComplete and quest.questID then
gossip.SelectActiveQuest(quest.questID)
return
end
end
end
if db.gossip and db.accept and gossip.GetAvailableQuests then
for _, quest in ipairs(gossip.GetAvailableQuests() or {}) do
if quest.questID and wanted(quest) then
pick(quest)
gossip.SelectAvailableQuest(quest.questID)
return
end
end
end
end
local function onGreeting()
if not module.db.gossip or paused() then
return
end
if module.db.turnIn then
for i = 1, GetNumActiveQuests() or 0 do
local _, complete = GetActiveTitle(i)
if ns.IsTrue(complete) then
SelectActiveQuest(i)
return
end
end
end
if module.db.accept then
for i = 1, GetNumAvailableQuests() or 0 do
local trivial, frequency, repeatable
if GetAvailableQuestInfo then
local ok, isTrivial, freq, isRepeatable = pcall(GetAvailableQuestInfo, i)
if ok then
trivial, frequency, repeatable = isTrivial, freq, isRepeatable
end
end
local quest = { isTrivial = trivial, frequency = type(frequency) == "number" and frequency or nil,
repeatable = repeatable, title = GetAvailableTitle and GetAvailableTitle(i) or nil }
if wanted(quest) then
pick(quest)
SelectAvailableQuest(i)
return
end
end
end
end
function module:OnEnable()
self:On("QUEST_DETAIL", onDetail)
self:On("QUEST_ACCEPT_CONFIRM", onAcceptConfirm)
self:On("QUEST_PROGRESS", onProgress)
self:On("QUEST_COMPLETE", onComplete)
self:On("GOSSIP_SHOW", onGossip)
self:On("QUEST_GREETING", onGreeting)
end
