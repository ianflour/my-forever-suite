local _, ns = ...
-- Item buttons beside the quest list: for every quest in the list with an item you use for it
-- (the quest log's own quest item, an item a quest objective has you use, or a usable quest item
-- in your bags for that quest), a button to use it, next to the quest's title, on the side of the
-- list that faces the middle of the screen.
-- These are secure buttons: the game only lets addons make, move, show or hide them out of
-- combat. In combat they stay where they are and still work; they line up again after combat.
local pairs, ipairs, type, max = pairs, ipairs, type, math.max
local CreateFrame, UIParent, GameTooltip, InCombatLockdown = CreateFrame, UIParent, GameTooltip, InCombatLockdown
local C_QuestLog, C_Item, C_Container = C_QuestLog, C_Item, C_Container
local L = ns.L
local module = ns.modules.QuestTracker
local internal = module.internal
local list = internal.list
local SIZE = 22
local GAP = 2
local FRAME_ATLAS = "UI-HUD-ActionBar-IconFrame"
local isNumber = ns.IsNumber
local buttons = {}
local shown = 0
local pending = false

-- ---------------------------------------------------------------- which item for which quest
local bagQuests
local function usable(itemID)
local spell = C_Item.GetItemSpell and C_Item.GetItemSpell(itemID)
return ns.IsText(spell, true)
end
local function have(itemID)
local count = C_Item.GetItemCount and C_Item.GetItemCount(itemID)
return isNumber(count) and count > 0
end
-- usable items in your bags that the game ties to a quest: [questID] = itemID
local function readBags()
local found = {}
local questInfo = C_Container and C_Container.GetContainerItemQuestInfo
if not questInfo then
return found
end
ns.Bags.Each(function(bag, slot, info)
local itemID = info and info.itemID
if not isNumber(itemID) then
return
end
local quest = questInfo(bag, slot)
local questID = quest and quest.questID
if isNumber(questID) and questID > 0 and not found[questID] and usable(itemID) then
found[questID] = itemID
end
end)
return found
end
local function objectiveItem(questID)
local DB = ns.QuestieDB
if not (DB and DB.IsReady()) then
return nil
end
local quest = DB.Quest(questID)
if not quest then
return nil
end
for _, objective in ipairs(quest.objectives or {}) do
local itemID = objective.kind == "spell" and objective.itemID
if itemID and have(itemID) and usable(itemID) then
return itemID
end
end
local source = quest.sourceItemID
if source and have(source) and usable(source) then
return source
end
return nil
end
local function itemFor(questID)
local index = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(questID)
local special = _G.GetQuestLogSpecialItemInfo
if index and special then
local link, _, _, whenComplete = special(index)
if ns.IsText(link, true) and (whenComplete or not C_QuestLog.IsComplete(questID)) then
local itemID = C_Item.GetItemInfoInstant(link)
if isNumber(itemID) then
return itemID
end
end
end
if C_QuestLog.IsComplete(questID) then
return nil
end
bagQuests = bagQuests or readBags()
return bagQuests[questID] or objectiveItem(questID)
end

-- ---------------------------------------------------------------- the buttons
local function drawOne(button)
local itemID = button.itemID
if not itemID then
return
end
button.icon:SetTexture(C_Item.GetItemIconByID(itemID))
local count = C_Item.GetItemCount(itemID)
button.Count:SetText(isNumber(count) and count > 1 and count or "")
local start, duration, enable
if C_Container.GetItemCooldown then
start, duration, enable = C_Container.GetItemCooldown(itemID)
end
local ticking = ns.IsReadable(enable) and enable ~= 0 and enable ~= false
if ticking and isNumber(start) and isNumber(duration) and duration > 0 then
button.cooldown:SetCooldown(start, duration)
else
button.cooldown:Clear()
end
end
local function onEnter(self)
if not self.itemID then
return
end
GameTooltip:SetOwner(self, self.side == "left" and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
GameTooltip:SetItemByID(self.itemID)
local title = self.questID and ns.Quests.Title(self.questID)
if title then
GameTooltip:AddDoubleLine(L.QUESTTRACKER_ITEM_FOR, title, 1, 1, 1, 1, 1, 1)
end
GameTooltip:Show()
end
local function onLeave()
GameTooltip:Hide()
end
local function newButton(i)
local button = CreateFrame("Button", "MyForeverSuiteQuestListItem" .. i, UIParent, "SecureActionButtonTemplate")
button:SetSize(SIZE, SIZE)
button:SetFrameStrata("MEDIUM")
button:RegisterForClicks("AnyUp", "AnyDown")
button.icon = button:CreateTexture(nil, "BORDER")
button.icon:SetAllPoints()
if ns.Frames.HasAtlas(FRAME_ATLAS) then
local border = button:CreateTexture(nil, "ARTWORK")
border:SetAtlas(FRAME_ATLAS)
border:SetSize(SIZE + 8, SIZE + 8)
border:SetPoint("CENTER")
end
button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
button.cooldown:SetAllPoints()
button.Count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
button.Count:SetPoint("BOTTOMRIGHT", -1, 1)
button:SetScript("OnEnter", onEnter)
button:SetScript("OnLeave", onLeave)
button:Hide()
return button
end
local function hideFrom(i)
for n = i, #buttons do
local button = buttons[n]
button:Hide()
button.questID = nil
end
end
local function wanted()
return module.enabled and module.db.itemButtons and list.On() or false
end
-- Lines the buttons up with the quests the list shows now. Out of combat only.
local function sync()
if InCombatLockdown() then
pending = true
return
end
pending = false
local frame = list.Frame()
local view = list.View and list.View()
if not (wanted() and frame and frame:IsVisible() and view and view:IsVisible()) then
hideFrom(1)
shown = 0
return
end
local ui = UIParent:GetEffectiveScale()
local scale = frame:GetEffectiveScale() / ui
local left, right = frame:GetLeft(), frame:GetRight()
local viewTop, viewBottom = view:GetTop(), view:GetBottom()
if not (left and right and viewTop and viewBottom) then
return
end
-- the side that faces the middle of the screen
local side = (left + right) / 2 * scale > UIParent:GetWidth() / 2 and "left" or "right"
local rows, used = list.Rows()
local count, lastTop = 0, nil
local column = 0
for i = 1, used do
local row = rows[i]
local quest = row.kind == "quest" and row.data
local top = quest and row:GetTop()
-- only quests whose title row is in view
if top and top <= viewTop + 0.5 and top - row:GetHeight() >= viewBottom - 0.5 then
local itemID = itemFor(quest.id)
if itemID then
count = count + 1
local button = buttons[count] or newButton(count)
buttons[count] = button
if button.itemID ~= itemID then
button:SetAttribute("type", "item")
button:SetAttribute("item", "item:" .. itemID)
button.itemID = itemID
end
button.questID, button.side = quest.id, side
local y = top * scale
-- a quest right under another (folded): its button goes one column further out
if lastTop and lastTop - y < SIZE + GAP then
column = column + 1
else
column = 0
end
lastTop = y
local x = side == "left" and left * scale - GAP - column * (SIZE + GAP)
or right * scale + GAP + column * (SIZE + GAP)
button:ClearAllPoints()
button:SetPoint(side == "left" and "TOPRIGHT" or "TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
button:Show()
drawOne(button)
end
end
end
hideFrom(count + 1)
shown = count
bagQuests = nil
end
internal.SyncItemButtons = sync
local syncSoon = ns.Frames.Coalesce(sync, nil, module)
internal.SyncItemButtonsSoon = syncSoon
function internal.ItemButtonsChanged()
bagQuests = nil
syncSoon()
end
local function redraw()
for i = 1, shown do
drawOne(buttons[i])
end
end
module:OnWhile("itemButtons", {
BAG_UPDATE_DELAYED = internal.ItemButtonsChanged,
BAG_UPDATE_COOLDOWN = redraw,
PLAYER_REGEN_ENABLED = function()
if pending then
sync()
end
end,
})
function internal.ItemButtonsOff()
if InCombatLockdown() then
pending = true
return
end
hideFrom(1)
shown = 0
end
