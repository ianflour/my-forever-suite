local _, ns = ...
local type, ipairs, tonumber, format = type, ipairs, tonumber, string.format
local C_QuestLog, Constants, C_CVar = C_QuestLog, Constants, C_CVar
local CreateFrame, GameTooltip, InCombatLockdown = CreateFrame, GameTooltip, InCombatLockdown
local L = ns.L
local CVars = ns.CVars
local module = ns.modules.QuestTracker
local internal = module.internal
local function header()
local section = QuestObjectiveTracker
local frame = type(section) == "table" and section.Header
return type(frame) == "table" and frame.CreateFontString and frame or nil
end
local function cvarOn(name)
local value = CVars.Own(name)
return value ~= nil and value ~= "0"
end
local NAME_CVARS = {
"UnitNameFriendlySpecialNPCName", "UnitNameNPC", "UnitNameHostleNPC", "UnitNameInteractiveNPC",
"ShowQuestUnitCircles",
}
local QUEST_NPCS = { "1", "0", "0", "0", "0" }
local ALL_NPCS = { "0", "1", "0", "0", "1" }
local CHOICE_TEXT = {
quest = L.QUESTTRACKER_NPCNAMES_QUEST,
hostile = L.QUESTTRACKER_NPCNAMES_HOSTILE,
interactive = L.QUESTTRACKER_NPCNAMES_INTERACTIVE,
all = L.QUESTTRACKER_NPCNAMES_ALL,
none = L.QUESTTRACKER_NPCNAMES_NONE,
}
local function namesChoice()
if cvarOn("UnitNameNPC") then
return "all"
end
local special, hostile = cvarOn("UnitNameFriendlySpecialNPCName"), cvarOn("UnitNameHostleNPC")
if special and hostile and cvarOn("UnitNameInteractiveNPC") then
return "interactive"
elseif special and hostile then
return "hostile"
elseif special then
return "quest"
end
return "none"
end
local function addCombatLine(tooltip, toggle)
if InCombatLockdown() or toggle:Waiting() then
tooltip:AddLine(L.QUESTTRACKER_NPCNAMES_COMBAT, GRAY_FONT_COLOR:GetRGB())
end
end
local function setTitle(tooltip, toggle, title)
local key = toggle:Key()
if key then
title = format(L.QUESTTRACKER_TOGGLE_TITLE_KEY, title, NORMAL_FONT_COLOR_CODE .. key .. FONT_COLOR_CODE_CLOSE)
end
GameTooltip_SetTitle(tooltip, title)
end
local names = ns.GameToggles.New({
key = "npcNames",
text = format(L.QUESTTRACKER_TOGGLE_LABEL, L.QUESTTRACKER_NPCNAMES_TITLE, L.QUESTTRACKER_NPCNAMES_QUEST),
IsOn = function()
return namesChoice() == "quest"
end,
Switch = function()
local values = namesChoice() == "quest" and ALL_NPCS or QUEST_NPCS
for i, name in ipairs(NAME_CVARS) do
CVars.Choose(name, values[i])
end
end,
Available = function()
return C_CVar.GetCVar("UnitNameFriendlySpecialNPCName") ~= nil
end,
button = "MyForeverSuiteNPCNamesButton",
binding = L.QUESTTRACKER_NPCNAMES_BINDING,
})
function names.Tooltip(tooltip)
setTitle(tooltip, names, L.QUESTTRACKER_NPCNAMES_TITLE)
local choice = namesChoice()
tooltip:AddLine(CHOICE_TEXT[choice], HIGHLIGHT_FONT_COLOR:GetRGB())
local hint
if names:IsClick("LeftButton") then
hint = choice == "quest" and L.QUESTTRACKER_NPCNAMES_TO_ALL or L.QUESTTRACKER_NPCNAMES_TO_QUEST
else
hint = choice == "quest" and L.QUESTTRACKER_NPCNAMES_TO_ALL_RIGHT
or L.QUESTTRACKER_NPCNAMES_TO_QUEST_RIGHT
end
tooltip:AddLine(hint, GREEN_FONT_COLOR:GetRGB())
addCombatLine(tooltip, names)
end
local INTERACT = "softTargetInteract"
local INTERACT_ON, INTERACT_OFF = "3", "1"
local interact = ns.GameToggles.New({
key = "interactKey",
text = L.QUESTTRACKER_INTERACT_TITLE,
IsOn = function()
return tonumber(CVars.Own(INTERACT) or "") == tonumber(INTERACT_ON)
end,
Available = function()
return C_CVar.GetCVar(INTERACT) ~= nil and not ns.Gamepad.On()
end,
button = "MyForeverSuiteInteractKeyButton",
binding = L.QUESTTRACKER_INTERACT_BINDING,
})
function interact.Switch()
CVars.Choose(INTERACT, interact.IsOn() and INTERACT_OFF or INTERACT_ON)
end
function interact.Tooltip(tooltip)
setTitle(tooltip, interact, L.QUESTTRACKER_INTERACT_TITLE)
local on = interact.IsOn()
tooltip:AddLine(on and L.QUESTTRACKER_INTERACT_ON or L.QUESTTRACKER_INTERACT_OFF, HIGHLIGHT_FONT_COLOR:GetRGB())
local hint
if interact:IsClick("LeftButton") then
hint = on and L.QUESTTRACKER_INTERACT_TO_OFF or L.QUESTTRACKER_INTERACT_TO_ON
else
hint = on and L.QUESTTRACKER_INTERACT_TO_OFF_RIGHT or L.QUESTTRACKER_INTERACT_TO_ON_RIGHT
end
tooltip:AddLine(hint, GREEN_FONT_COLOR:GetRGB())
addCombatLine(tooltip, interact)
end
local BUTTON_SIZE = 16
local BUTTON_GAP = 2
local BUTTONS = {
{ option = "npcNames", swap = "npcNamesSwap", toggle = names, atlas = "questnormal" },
{ option = "interactKey", swap = "interactKeySwap", toggle = interact, atlas = "cursor_interact_32" },
{ option = "waypointStyle", swap = "waypointStyleSwap", key = "waypoints" },
}
local function toggleOf(entry)
if not entry.toggle and entry.key then
entry.toggle = ns.GameToggles.Get(entry.key)
end
return entry.toggle
end
local leftmost
local function rightmost(frame)
return leftmost or frame.MinimizeButton
end
local function updateLook(entry)
local toggle = entry.icon and toggleOf(entry)
if not toggle then
return
end
if toggle.Icon then
entry.icon:SetAtlas(toggle.Icon())
entry.icon:SetDesaturated(not toggle:Usable() or not toggle.IsOn())
else
entry.icon:SetDesaturated(not toggle.IsOn())
end
end
local function updateLooks()
for _, entry in ipairs(BUTTONS) do
updateLook(entry)
end
end
local function onEnter(self, entry)
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
entry.toggle.Tooltip(GameTooltip)
GameTooltip:Show()
end
local function onLeave()
GameTooltip:Hide()
end
local function onClick(self, entry, mouseButton)
local toggle = entry.toggle:ClickedBy(mouseButton)
if toggle then
toggle:Click()
end
updateLook(entry)
if GameTooltip:IsOwned(self) then
onEnter(self, entry)
end
end
local function makeButton(entry, frame)
local button = CreateFrame("Button", nil, frame)
button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
local icon = button:CreateTexture(nil, "ARTWORK")
if entry.atlas then
icon:SetAtlas(entry.atlas)
end
icon:SetAllPoints()
button:SetHighlightAtlas("ui-questtrackerbutton-yellow-highlight", "ADD")
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:SetScript("OnClick", function(self, mouseButton) onClick(self, entry, mouseButton) end)
button:SetScript("OnEnter", function(self) onEnter(self, entry) end)
button:SetScript("OnLeave", onLeave)
entry.button, entry.icon = button, icon
end
local function updateButtons()
local frame = header()
local gamepad = ns.Gamepad.On()
local anchor = frame and frame.MinimizeButton
leftmost = nil
for _, entry in ipairs(BUTTONS) do
local shows = module.enabled and frame and module.db[entry.option] and toggleOf(entry)
if entry.toggle then
entry.toggle:SwapClicks(shows and module.db[entry.swap] or false)
end
if shows then
if not entry.button then
makeButton(entry, frame)
end
updateLook(entry)
local button = entry.button
button:ClearAllPoints()
if anchor then
button:SetPoint("RIGHT", anchor, "LEFT", -BUTTON_GAP, 0)
else
button:SetPoint("RIGHT", frame, "RIGHT", -BUTTON_GAP, 0)
end
button:SetShown(not gamepad)
if not gamepad then
anchor, leftmost = button, button
end
elseif entry.button then
entry.button:Hide()
end
end
end
module:OnWhile(function(db)
return db.npcNames or db.interactKey
end, { CVAR_UPDATE = updateLooks })
module:OnWhile("waypointStyle", { PLAYER_ENTERING_WORLD = updateLooks })
ns.OnModuleChanged(function()
if module.enabled and module.db.waypointStyle then
updateLooks()
end
end)
ns.GameToggles.OnChanged(function()
if module.enabled and module.db.waypointStyle then
updateLooks()
end
end)
local COUNT_GAP = 6
local count
local function questLimit()
local consts = Constants and rawget(Constants, "QuestLogConsts")
local limit = consts and consts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT
if type(limit) ~= "number" and C_QuestLog.GetMaxNumQuestsCanAccept then
limit = C_QuestLog.GetMaxNumQuestsCanAccept()
end
return type(limit) == "number" and limit > 0 and limit or nil
end
local function updateCount()
local frame = header()
if not (module.enabled and module.db.count and frame) then
if count then
count:Hide()
end
return
end
local _, quests = C_QuestLog.GetNumQuestLogEntries()
local limit = questLimit()
if type(quests) ~= "number" or not limit then
if count then
count:Hide()
end
return
end
if not count then
count = frame:CreateFontString(nil, "ARTWORK", "ObjectiveTrackerHeaderFont")
count:SetJustifyH("RIGHT")
end
local beside = rightmost(frame)
count:ClearAllPoints()
if beside then
count:SetPoint("RIGHT", beside, "LEFT", -COUNT_GAP, 0)
else
count:SetPoint("RIGHT", frame, "RIGHT", -COUNT_GAP, 0)
end
count:SetFormattedText("%d/%d", quests, limit)
if quests >= limit and RED_FONT_COLOR then
count:SetTextColor(RED_FONT_COLOR:GetRGB())
elseif frame.Text and frame.Text.GetTextColor then
count:SetTextColor(frame.Text:GetTextColor())
end
count:Show()
end
local requestCount = ns.Frames.Coalesce(updateCount, nil, module)
module:OnWhile("count", { QUEST_LOG_UPDATE = requestCount })
local zoneButton
local function logZones()
local list, byTitle, zone = {}, {}, nil
for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
local info = C_QuestLog.GetInfo(i)
if info and info.isHeader then
zone = nil
if ns.IsText(info.title, true) then
zone = byTitle[info.title]
if not zone then
zone = { title = info.title, quests = {} }
byTitle[info.title] = zone
end
end
elseif info and zone and info.questID and not (info.isHidden or info.isTask or info.isBounty) then
if #zone.quests == 0 then
list[#list + 1] = zone
end
zone.quests[#zone.quests + 1] = info.questID
end
end
return list
end
local function allTracked(zone)
local watched = internal.watchedQuests()
for _, questID in ipairs(zone.quests) do
if not watched[questID] then
return false
end
end
return true
end
local function watchLimit()
local consts = Constants and Constants.QuestWatchConsts
local limit = consts and consts.MAX_QUEST_WATCHES
return type(limit) == "number" and limit or nil
end
local function setTracked(quests, track)
ns.AfterCombat(function()
if not module.enabled then
return
end
local watched = internal.watchedQuests()
if track then
local limit = watchLimit()
for _, questID in ipairs(quests) do
if not watched[questID] then
if limit and C_QuestLog.GetNumQuestWatches() >= limit then
ns.Print(L.QUESTTRACKER_ZONES_FULL:format(limit))
break
end
C_QuestLog.AddQuestWatch(questID)
end
end
return
end
local super = ns.Quests.Selected()
for _, questID in ipairs(quests) do
if watched[questID] then
C_QuestLog.RemoveQuestWatch(questID)
end
end
internal.keepFollowed(super)
end)
end
local function optionCheckbox(root, key, text)
root:CreateCheckbox(text, function()
return module.db[key] and true or false
end, function()
if module.enabled then
ns.SetOption(module.name, key, not module.db[key])
end
end)
end
local function zoneMenu(_, root)
optionCheckbox(root, "zone", L.QUESTTRACKER_ZONE)
optionCheckbox(root, "completed", L.QUESTTRACKER_COMPLETED)
root:CreateDivider()
root:CreateTitle(L.QUESTTRACKER_ZONES_TITLE)
local zones = logZones()
local all = {}
for _, zone in ipairs(zones) do
for _, questID in ipairs(zone.quests) do
all[#all + 1] = questID
end
root:CreateCheckbox(L.QUESTTRACKER_ZONES_ENTRY:format(zone.title, #zone.quests), function()
return allTracked(zone)
end, function()
setTracked(zone.quests, not allTracked(zone))
end)
end
if #zones == 0 then
root:CreateButton(L.QUESTTRACKER_ZONES_NONE):SetEnabled(false)
return
end
root:CreateDivider()
root:CreateButton(L.QUESTTRACKER_ZONES_ALL, function() setTracked(all, true) end)
root:CreateButton(L.QUESTTRACKER_ZONES_CLEAR, function() setTracked(all, false) end)
end
local function onZoneEnter(self)
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
GameTooltip_SetTitle(GameTooltip, L.QUESTTRACKER_ZONES_TITLE)
GameTooltip:AddLine(L.QUESTTRACKER_ZONES_HINT, GREEN_FONT_COLOR:GetRGB())
GameTooltip:Show()
end
local function onZoneLeave()
GameTooltip:Hide()
end
local function onZoneClick(self)
if module.enabled and module.db.zones and not ns.Gamepad.On() then
GameTooltip:Hide()
ns.Menus.Open(self, zoneMenu)
end
end
local function updateZoneButton()
local frame = header()
if not (module.enabled and module.db.zones and frame) or ns.Gamepad.On() then
if zoneButton then
zoneButton:Hide()
end
return
end
if not zoneButton then
zoneButton = CreateFrame("Button", nil, frame)
zoneButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
zoneButton:SetScript("OnClick", onZoneClick)
zoneButton:SetScript("OnEnter", onZoneEnter)
zoneButton:SetScript("OnLeave", onZoneLeave)
end
local beside = rightmost(frame)
zoneButton:ClearAllPoints()
zoneButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
if beside then
zoneButton:SetPoint("BOTTOMRIGHT", beside, "BOTTOMLEFT", 0, 0)
else
zoneButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
end
zoneButton:Show()
end
function internal.updateHeader()
updateButtons()
updateCount()
updateZoneButton()
end
