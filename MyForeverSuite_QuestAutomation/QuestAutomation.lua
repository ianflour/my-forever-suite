local _, ns = ...
local ipairs, pcall, type = ipairs, pcall, type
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
pause = "shift",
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
Keys.Option("pause", L.QUESTAUTOMATION_PAUSE, L.QUESTAUTOMATION_PAUSE_DESC),
}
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
local function asksForValuables()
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
local function onProgress()
if not module.db.turnIn or paused() then
return
end
if ns.IsTrue(IsQuestCompletable()) and not asksForValuables() then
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
return not repeats or module.db.repeatable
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
if wanted({ isTrivial = trivial, frequency = type(frequency) == "number" and frequency or nil,
repeatable = repeatable }) then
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
