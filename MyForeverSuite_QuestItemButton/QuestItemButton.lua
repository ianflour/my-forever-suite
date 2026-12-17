local _, ns = ...
local format, ipairs, pairs, next, select, wipe = string.format, ipairs, pairs, next, select, wipe
local min, sqrt, sort = math.min, math.sqrt, table.sort
local CreateFrame, UIParent = CreateFrame, UIParent
local GetBindingKey, GetBindingText = GetBindingKey, GetBindingText
local InCombatLockdown, IsShiftKeyDown, GameTooltip = InCombatLockdown, IsShiftKeyDown, GameTooltip
local C_QuestLog, C_Item, C_Container = C_QuestLog, C_Item, C_Container
local L = ns.L
local WorldMap, QuestieDB = ns.WorldMap, ns.QuestieDB
local isNumber = ns.IsNumber
local module = ns.NewModule("QuestItemButton", L.QUESTITEMBUTTON_DESC, {
enabled = false,
button = true,
selected = true,
bags = true,
near = true,
nearYards = 500,
nowhere = true,
scale = 100,
x = 0,
y = -150,
hidden = {},
})
module.perCharacter = { hidden = true }
module.title = L.QUESTITEMBUTTON_TITLE
module.category = "quests"
module.added = "1.10.0"
local BUTTON = "MyForeverSuiteQuestItemButton"
local BINDING = "CLICK " .. BUTTON .. ":LeftButton"
BINDING_HEADER_MYFOREVERSUITE = ns.title
_G["BINDING_NAME_" .. BINDING] = L.QUESTITEMBUTTON_BINDING
local QUEST_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
local DELAY = 0.5
local RECHECK = 3
local MAX_SPOTS = 400
local MAX_SOURCES = 8
local ICON_SIZE = 36
local FRAME_ATLAS = "UI-QuestTrackerButton-QuestItem-Frame"
local FRAME_SIZE = ICON_SIZE * 42 / 26
local SAMPLE_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
module.notice = {
{
text = L.QUESTITEMBUTTON_NO_KEY, description = L.QUESTITEMBUTTON_NO_KEY_DESC,
button = L.QUESTITEMBUTTON_BIND, fn = ns.Keys.OpenBindings,
shown = function() return module.db.enabled and not GetBindingKey(BINDING) end,
},
{ text = L.QUESTITEMBUTTON_COMBAT, description = L.QUESTITEMBUTTON_COMBAT_DESC },
}
module.options = {
{ key = "button", name = L.QUESTITEMBUTTON_BUTTON, description = L.QUESTITEMBUTTON_BUTTON_DESC },
{ key = "selected", name = L.QUESTITEMBUTTON_SELECTED, description = L.QUESTITEMBUTTON_SELECTED_DESC },
{ key = "bags", name = L.QUESTITEMBUTTON_BAGS, description = L.QUESTITEMBUTTON_BAGS_DESC },
{
key = "near", name = L.QUESTITEMBUTTON_NEAR, description = L.QUESTITEMBUTTON_NEAR_DESC,
slider = "nearYards",
},
{
key = "nearYards", name = L.QUESTITEMBUTTON_NEAR_YARDS,
description = L.QUESTITEMBUTTON_NEAR_YARDS_DESC, requires = "near",
min = 100, max = 2000, step = 100, format = ns.Text.Yards,
},
{
key = "nowhere", name = L.QUESTITEMBUTTON_NOWHERE, description = L.QUESTITEMBUTTON_NOWHERE_DESC,
requires = "near",
},
}
local button
local current
local currentQuest
local wanted
local wantedQuest
local candidates = {}
local quests = {}
local points = {}
local spots = {}
local elsewhere = {}
local spotsMap
local recheck = ns.Frames.Timer(module)
local function itemOf(link)
local id = C_Item.GetItemInfoInstant(link)
return isNumber(id) and id or nil
end
local function usable(itemID)
local name = C_Item.GetItemSpell(itemID)
return ns.IsText(name, true)
end
local function questOf(questID)
local quest = quests[questID]
if quest == nil then
quest = QuestieDB.IsReady() and QuestieDB.Quest(questID) or false
if quest or QuestieDB.IsReady() then
quests[questID] = quest
end
end
return quest or nil
end
local function readLog(add)
local log = {}
local count = C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or 0
local special = GetQuestLogSpecialItemInfo
for index = 1, count do
local info = C_QuestLog.GetInfo(index)
local questID = info and not info.isHeader and not info.isHidden and info.questID or nil
if questID and isNumber(questID) and questID > 0 then
log[questID] = index
if special then
local link, _, _, whenComplete = special(index)
if ns.IsText(link, true) and (whenComplete or not C_QuestLog.IsComplete(questID)) then
add(itemOf(link), questID)
end
end
end
end
return log
end
local function questieItems(log)
local found = {}
if not QuestieDB.IsReady() then
return found
end
for questID in pairs(log) do
local quest = questOf(questID)
if quest then
if quest.sourceItemID then
found[quest.sourceItemID] = found[quest.sourceItemID] or questID
end
for _, objective in ipairs(quest.objectives) do
if objective.kind == "spell" and objective.itemID then
found[objective.itemID] = found[objective.itemID] or questID
end
end
end
end
return found
end
local function relatedQuest(itemID, log)
local item = QuestieDB.IsReady() and QuestieDB.Item(itemID)
for _, questID in ipairs(item and item.relatedQuests or {}) do
if log[questID] then
return questID
end
end
return nil
end
local function readBags(log, add)
local given = questieItems(log)
local questInfo = C_Container.GetContainerItemQuestInfo
local looked = {}
ns.Bags.Each(function(bag, slot, info)
local itemID = info and info.itemID
if not (isNumber(itemID) and not looked[itemID]) then
return
end
looked[itemID] = true
if not usable(itemID) then
return
end
local quest = questInfo and questInfo(bag, slot)
local classID = select(6, C_Item.GetItemInfoInstant(itemID))
local isQuest = (quest and quest.isQuestItem == true) or classID == QUEST_CLASS
local questID = quest and isNumber(quest.questID) and log[quest.questID] and quest.questID
or given[itemID] or (isQuest and relatedQuest(itemID, log)) or nil
if questID or isQuest then
add(itemID, questID)
end
end)
end
local function collect()
wipe(candidates)
local seen = {}
local hidden = module.db.hidden
local function add(itemID, questID)
if itemID and not seen[itemID] and not hidden[itemID] then
seen[itemID] = true
candidates[#candidates + 1] = { itemID = itemID, questID = questID }
end
end
local log = readLog(add)
if module.db.bags then
readBags(log, add)
end
wipe(points)
end
local function questieSpots(questID, mapID)
local quest = questOf(questID)
if not quest then
return false, false
end
local list, known = {}, false
local function addSpawns(entity)
if not entity then
return
end
if (entity.spawns and #entity.spawns > 0) or (entity.instances and #entity.instances > 0) then
known = true
end
for _, spawn in ipairs(entity.spawns or {}) do
if #list >= MAX_SPOTS then
return
end
if spawn.uiMapID == mapID then
list[#list + 1] = spawn
end
end
end
for _, objective in ipairs(quest.objectives) do
local kind = objective.kind
if kind == "npc" then
addSpawns(QuestieDB.Npc(objective.id))
elseif kind == "object" then
addSpawns(QuestieDB.Object(objective.id))
elseif kind == "killCredit" then
for _, id in ipairs(objective.ids or {}) do
addSpawns(QuestieDB.Npc(id))
end
elseif kind == "item" then
local item = QuestieDB.Item(objective.id)
if item then
for i = 1, min(#item.npcDrops, MAX_SOURCES) do
addSpawns(QuestieDB.Npc(item.npcDrops[i]))
end
for i = 1, min(#item.objectDrops, MAX_SOURCES) do
addSpawns(QuestieDB.Object(item.objectDrops[i]))
end
end
end
end
for _, extra in ipairs(quest.extras) do
addSpawns(extra)
for i = 1, min(#extra.npcs, MAX_SOURCES) do
addSpawns(QuestieDB.Npc(extra.npcs[i]))
end
for i = 1, min(#extra.objects, MAX_SOURCES) do
addSpawns(QuestieDB.Object(extra.objects[i]))
end
end
return #list > 0 and list or false, known and #list == 0
end
local function distance(questID, here)
local get = C_QuestLog.GetDistanceSqToQuest
local offContinent = false
if get then
local squared, onContinent = get(questID)
if isNumber(squared) and squared > 0 then
if ns.IsReadable(onContinent) and onContinent == false then
offContinent = true
else
return sqrt(squared)
end
end
end
if not offContinent then
local point = points[questID]
if point == nil then
point = WorldMap.QuestPoint(questID) or false
points[questID] = point
end
local yards = point and WorldMap.FromPlayer(point)
if yards then
return yards
end
end
if not (here and here.width and QuestieDB.IsReady()) then
return nil, offContinent
end
local list = spots[questID]
if list == nil then
list, elsewhere[questID] = questieSpots(questID, here.mapID)
spots[questID] = list
end
if not list then
return nil, offContinent or elsewhere[questID] == true
end
local best
for _, spot in ipairs(list) do
local east, south = (spot.x - here.x) * here.width, (spot.y - here.y) * here.height
local squared = east * east + south * south
if not best or squared < best then
best = squared
end
end
return best and sqrt(best)
end
local function whereAmI()
local mapID, x, y = WorldMap.PlayerZonePosition()
if mapID ~= spotsMap then
spotsMap = mapID
wipe(spots)
wipe(elsewhere)
wipe(points)
end
if not mapID then
return nil
end
local width, height = WorldMap.Size(mapID)
return { mapID = mapID, x = x, y = y, width = width, height = height }
end
local function instanceQuest(questID)
local tagged = ns.Quests.IsInstance(questID)
if tagged ~= nil then
return tagged
end
local quest = questOf(questID)
return quest ~= nil and quest.raid == true
end
local function choose()
local selected = module.db.selected and ns.Quests.Selected()
local limit = module.db.near and module.db.nearYards or nil
local outside = limit and not ns.Instances.Here()
local several = #candidates > 1
local here = (several or limit) and whereAmI() or nil
local placeless = outside and here ~= nil and not module.db.nowhere
local best, bestRank, bestYards
for _, candidate in ipairs(candidates) do
local questID = candidate.questID
local rank, yards, far = 4, nil, nil
if questID then
if outside and instanceQuest(questID) then
far = true
elseif limit or (several and questID ~= selected) then
yards, far = distance(questID, here)
end
rank = questID == selected and 1 or (yards and 2 or 3)
end
local tooFar = limit and (far or (yards and yards > limit))
local unplaced = placeless and not yards and not (questID ~= nil and questID == selected)
if not tooFar and not unplaced and (not best or rank < bestRank
or (rank == bestRank and yards and bestYards and yards < bestYards)) then
best, bestRank, bestYards = candidate, rank, yards
end
end
return best
end
local function moves()
if #candidates > 1 then
return true
end
return module.db.near and candidates[1] ~= nil and candidates[1].questID ~= nil
end
local function bindingText()
local key = GetBindingKey(BINDING)
if not key then
return ""
end
local short = ns.Providers.Get("shortKeybinds") and ns.Keys.Short(key)
return short or GetBindingText(key, nil, true)
end
local editing = false
local function shownAlpha()
if editing then
return 1
end
return (module.enabled and module.db.button and current) and 1 or 0
end
local function draw()
if not button then
return
end
local itemID = current
local icon = itemID and C_Item.GetItemIconByID(itemID)
button.icon:SetTexture(icon or SAMPLE_ICON)
local count = itemID and C_Item.GetItemCount(itemID) or 0
button.Count:SetText(isNumber(count) and count > 1 and count or "")
button.icon:SetDesaturated(itemID ~= nil and isNumber(count) and count == 0)
local start, duration, enable
if itemID and C_Container.GetItemCooldown then
start, duration, enable = C_Container.GetItemCooldown(itemID)
end
local ticking = ns.IsReadable(enable) and enable ~= 0 and enable ~= false
if ticking and isNumber(start) and isNumber(duration) and duration > 0 then
button.cooldown:SetCooldown(start, duration)
else
button.cooldown:Clear()
end
button.HotKey:SetText(bindingText())
button:SetAlpha(shownAlpha())
end
local function onEnter(self)
if not current or self:GetAlpha() == 0 then
return
end
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
GameTooltip:SetItemByID(current)
local title = currentQuest and ns.Quests.Title(currentQuest)
if title then
GameTooltip:AddDoubleLine(L.QUESTITEMBUTTON_FOR, title, 1, 1, 1, 1, 1, 1)
end
local green = _G.GREEN_FONT_COLOR
GameTooltip:AddLine(L.QUESTITEMBUTTON_HINT_HIDE, green.r, green.g, green.b)
GameTooltip:Show()
end
local function onLeave()
GameTooltip:Hide()
end
local hide
local function onPostClick(_, mouseButton, down)
if not down and mouseButton == "RightButton" and IsShiftKeyDown() and current then
hide(current)
end
end
local function place()
if not button or InCombatLockdown() then
return
end
button:SetScale(module.db.scale / 100)
ns.EditMode.Place(button, module.db.x, module.db.y)
end
local function build()
button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
button:SetSize(ICON_SIZE, ICON_SIZE)
button:SetFrameStrata("MEDIUM")
button:RegisterForClicks("AnyUp", "AnyDown")
button.icon = button:CreateTexture(nil, "BORDER")
button.icon:SetAllPoints()
if ns.Frames.HasAtlas(FRAME_ATLAS) then
local frame = button:CreateTexture(nil, "ARTWORK")
frame:SetAtlas(FRAME_ATLAS)
frame:SetSize(FRAME_SIZE, FRAME_SIZE)
frame:SetPoint("CENTER")
end
button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
button.cooldown:SetAllPoints()
button.Count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
button.Count:SetPoint("BOTTOMRIGHT", -2, 2)
button.HotKey = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
button.HotKey:SetPoint("TOPRIGHT", -2, -3)
button.HotKey:SetSize(ICON_SIZE - 4, 10)
button.HotKey:SetJustifyH("RIGHT")
button.HotKey:SetWordWrap(false)
button:SetScript("OnEnter", onEnter)
button:SetScript("OnLeave", onLeave)
button:SetScript("PostClick", onPostClick)
button:SetAlpha(0)
end
local applying = false
local function apply()
if applying then
return
end
applying = true
ns.AfterCombat(function()
applying = false
if not button then
return
end
local on = module.enabled
local itemID = on and wanted or nil
if itemID ~= current then
local kind = itemID and "item" or nil
button:SetAttribute("*type1", kind)
button:SetAttribute("type2", kind)
button:SetAttribute("item", itemID and ("item:" .. itemID) or nil)
end
current, currentQuest = itemID, on and wantedQuest or nil
button:EnableMouse(shownAlpha() > 0)
button:SetShown(on)
draw()
end)
end
local function update()
if not module.enabled then
return
end
local best = choose()
wanted, wantedQuest = best and best.itemID, best and best.questID
if wanted ~= current or wantedQuest ~= currentQuest then
apply()
end
if moves() then
recheck:Start(RECHECK, update)
else
recheck:Cancel()
end
end
local function refresh()
collect()
update()
end
local queue = ns.Frames.Coalesce(refresh, DELAY, module)
local function itemText(itemID)
local link = select(2, C_Item.GetItemInfo(itemID))
return ns.IsText(link, true) and link or format(L.QUESTITEMBUTTON_ITEM, itemID)
end
hide = function(itemID)
if not module.enabled or module.db.hidden[itemID] then
return
end
module.db.hidden[itemID] = true
GameTooltip:Hide()
ns.Print(format(L.QUESTITEMBUTTON_HID, itemText(itemID)))
refresh()
end
local function itemName(itemID)
local name = C_Item.GetItemNameByID(itemID)
return ns.IsText(name, true) and name or format(L.QUESTITEMBUTTON_ITEM, itemID)
end
local function changed()
if module.enabled then
refresh()
end
end
local function unhide(itemID)
if module.db.hidden[itemID] then
module.db.hidden[itemID] = nil
ns.Print(format(L.QUESTITEMBUTTON_RESTORED_ONE, itemText(itemID)))
changed()
end
end
local function unhideAll()
local count = 0
for _ in pairs(module.db.hidden) do
count = count + 1
end
module.db.hidden = {}
ns.Print(format(ns.Text.Plural(L.QUESTITEMBUTTON_RESTORED, count), count))
changed()
end
local function hiddenMenu(_, root)
local ids = {}
for itemID in pairs(module.db.hidden) do
ids[#ids + 1] = itemID
end
local names = {}
for _, itemID in ipairs(ids) do
names[itemID] = itemName(itemID)
end
sort(ids, function(a, b)
return names[a] < names[b]
end)
root:CreateTitle(L.QUESTITEMBUTTON_RESET)
for _, itemID in ipairs(ids) do
local icon = C_Item.GetItemIconByID(itemID)
local label = icon and ("|T" .. icon .. ":0|t " .. names[itemID]) or names[itemID]
local entry = root:CreateButton(label, function()
unhide(itemID)
end)
entry:SetTooltip(function(tooltip)
tooltip:SetItemByID(itemID)
end)
end
root:CreateDivider()
root:CreateButton(L.QUESTITEMBUTTON_SHOW_ALL, unhideAll)
end
module.actions = {
{
name = L.QUESTITEMBUTTON_RESET,
button = L.QUESTITEMBUTTON_RESET_BUTTON,
description = L.QUESTITEMBUTTON_RESET_DESC,
fn = function()
if next(module.db.hidden) == nil then
ns.Print(L.QUESTITEMBUTTON_NONE_HIDDEN)
return
end
ns.Menus.Open(UIParent, hiddenMenu)
end,
},
}
local function onQuestieReady()
if module.enabled then
wipe(quests)
wipe(spots)
wipe(elsewhere)
queue()
end
end
local function onEditMode(active)
editing = active and true or false
if button and not InCombatLockdown() then
button:EnableMouse(shownAlpha() > 0)
end
draw()
end
local function wantQuestie()
if module.db.bags or module.db.near then
QuestieDB.OnReady(onQuestieReady)
else
QuestieDB.Cancel(onQuestieReady)
end
end
ns.Providers.OnChanged("shortKeybinds", function()
if module.enabled then
draw()
end
end)
function module:OnEnable()
self:On("QUEST_LOG_UPDATE", queue)
self:On("BAG_UPDATE_DELAYED", queue)
self:On("SUPER_TRACKING_CHANGED", update)
self:On("ZONE_CHANGED_NEW_AREA", queue)
self:On("PLAYER_REGEN_ENABLED", update)
self:On("BAG_UPDATE_COOLDOWN", draw)
self:On("UPDATE_BINDINGS", draw)
wantQuestie()
ns.AfterCombat(function()
if not module.enabled then
return
end
if not button then
build()
end
place()
ns.EditMode.RegisterModule(module, button, L.QUESTITEMBUTTON_TITLE, place, onEditMode)
end)
apply()
queue()
end
function module:OnDisable()
QuestieDB.Cancel(onQuestieReady)
wipe(candidates)
wipe(quests)
wipe(points)
wipe(spots)
wipe(elsewhere)
spotsMap, wanted, wantedQuest, editing = nil, nil, nil, false
if button then
button:SetAlpha(0)
end
ns.AfterCombat(function()
if button and not module.enabled then
ns.EditMode.Unregister(button)
end
end)
apply()
end
function module:OnOptionChanged(key)
if key == "bags" then
wantQuestie()
queue()
elseif key == "near" then
wantQuestie()
update()
elseif key == "selected" or key == "nearYards" or key == "nowhere" then
update()
else
apply()
end
end
