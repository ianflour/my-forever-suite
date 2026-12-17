local _, ns = ...
-- Secrets: WoW Forever's hidden quest chains and collectibles (see Data.lua), each with its
-- steps. A step shows done when you've handed in its quest or have its item; the others you tick
-- off with a click, per character. Steps with a spot set a waypoint.
local _G, ipairs, format, floor, max, min, date, time = _G, ipairs, string.format, math.floor, math.max, math.min, date, time
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local module = ns.NewModule("Secrets", L.SECRETS_DESC, {
enabled = false,
onlyMine = true,
showBeta = true,
ticked = {},
window = {},
view = "secrets",
})
module.title = L.SECRETS_TITLE
module.category = "quests"
module.added = "1.12.0"
module.perCharacter = { ticked = true }
module.options = {
{ key = "onlyMine", name = L.SECRETS_ONLY_MINE, description = L.SECRETS_ONLY_MINE_DESC, added = "1.12.0" },
{ key = "showBeta", name = L.SECRETS_SHOW_BETA, description = L.SECRETS_SHOW_BETA_DESC, added = "1.12.0" },
}
module.internal = {}
local internal = module.internal
internal.DATA = ns.SecretsData or {}
internal.EVENTS = ns.SecretsEvents or {}
-- Where a step is for this character: the Horde spot (h) where the guide gives one.
function internal.Spot(step)
if step.h and _G.UnitFactionGroup("player") == "Horde" then
return step.h[1], step.h[2], step.h[3]
end
return step[2], step[3], step[4]
end
-- Ticks of a world event count for its season only: this year's, month's or week's.
function internal.Period(secret, now)
if not secret.reset then
return ""
end
local d = date("*t", now or time())
if secret.reset == "month" then
return format(":%d-%d", d.year, d.month)
elseif secret.reset == "week" then
return ":" .. date("%Y-%W", now or time())
end
return ":" .. (d.month == 1 and d.year - 1 or d.year)
end

local function flagged(questID)
local check = _G.C_QuestLog.IsQuestFlaggedCompleted
return questID and check and ns.IsTrue(check(questID)) or false
end
local function have(itemID)
local count = itemID and _G.C_Item and _G.C_Item.GetItemCount and _G.C_Item.GetItemCount(itemID, true)
return ns.IsNumber(count) and count > 0 or false
end
-- A reward you own: in your bags or bank, or learned as a toy or mount.
local function owned(itemID)
if not itemID then
return false
end
if have(itemID) or _G.PlayerHasToy and ns.IsTrue(_G.PlayerHasToy(itemID)) then
return true
end
local journal = _G.C_MountJournal
local mountID = journal and journal.GetMountFromItem and journal.GetMountFromItem(itemID)
if ns.IsNumber(mountID) and journal.GetMountInfoByID then
return ns.IsTrue((select(11, journal.GetMountInfoByID(mountID))))
end
return false
end
internal.Have = have
internal.Owned = owned
local function inLog(questID)
local log = _G.C_QuestLog
local index = questID and log and log.GetLogIndexForQuestID and log.GetLogIndexForQuestID(questID)
return ns.IsNumber(index) and index > 0 or false
end
internal.InLog = inLog
-- Who gives a step's quest, or takes it in while it's in your log, from QuestieDB:
-- { quest, name, where, target = { map, x, y, name } (0-1), turnIn }, or nil.
local placeCache = {}
function internal.ResetPlaces()
placeCache = {}
end
local function entity(kind, list)
local DB = ns.QuestieDB
for _, entityID in ipairs(list or {}) do
local e = kind == "npc" and DB.Npc(entityID) or DB.Object(entityID)
if e and e.name then
local spot = e.spawns and e.spawns[1]
local zone = spot and ns.WorldMap.MapName(spot.uiMapID)
return e.name, spot and format("%s %.1f, %.1f", zone or "?", spot.x * 100, spot.y * 100) or nil,
spot and { spot.uiMapID, spot.x, spot.y, e.name } or nil
end
end
end
function internal.QuestPlace(questID)
local DB = ns.QuestieDB
if not (questID and DB and DB.IsReady and DB.IsReady()) then
return nil
end
local turnIn = inLog(questID)
local key = questID .. (turnIn and ":in" or ":out")
if placeCache[key] ~= nil then
return placeCache[key] or nil
end
local quest = DB.Quest(questID)
local out = false
if quest then
local name, where, target
if turnIn then
name, where, target = entity("npc", quest.finishers.npcs)
if not name then
name, where, target = entity("object", quest.finishers.objects)
end
else
name, where, target = entity("npc", quest.starters.npcs)
if not name then
name, where, target = entity("object", quest.starters.objects)
end
if not name and quest.starters.items[1] then
local item = _G.C_Item and _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(quest.starters.items[1])
name = format(L.SECRETS_FROM_ITEM, ns.IsText(item) and item or ("#" .. quest.starters.items[1]))
end
end
out = { quest = quest.name, name = name, where = where, target = target, turnIn = turnIn }
end
placeCache[key] = out
return out or nil
end
local maps = {}
-- A zone name to its map, looked up under Azeroth once.
function internal.Map(zone)
if not zone then
return nil
end
if maps[zone] == nil then
maps[zone] = ns.WorldMap.FindMap(zone) or false
if not maps[zone] and _G.C_Map.GetMapChildrenInfo then
for _, info in ipairs(_G.C_Map.GetMapChildrenInfo(947, nil, true) or {}) do
if info.name == zone then
maps[zone] = info.mapID
break
end
end
end
end
return maps[zone] or nil
end
local function ticks(secret)
local key = secret.key .. internal.Period(secret)
local all = module.db.ticked
all[key] = all[key] or {}
return all[key]
end
-- How far a step is: "auto" (the game says so: its quest handed in, its item in your bags or bank,
-- the secret's reward owned, or a later step of the chain done), "ticked" (you said so),
-- "active" (its quest is in your log) or false.
local function ownEvidence(step)
return flagged(step.quest) or have(step.item)
end
function internal.StepDone(secret, i)
local step = secret.steps[i]
if ownEvidence(step) then
return "auto"
end
if secret.status ~= "event" then
if owned(secret.reward) then
return "auto"
end
for later = i + 1, #secret.steps do
if ownEvidence(secret.steps[later]) then
return "auto"
end
end
end
if ticks(secret)[i] then
return "ticked"
end
return inLog(step.quest) and "active" or false
end
function internal.Toggle(secret, i)
local t = ticks(secret)
t[i] = not t[i] or nil
end
-- Done steps, all steps, and whether the whole secret is done (its reward, or every step).
function internal.Progress(secret)
local done = 0
for i in ipairs(secret.steps) do
local state = internal.StepDone(secret, i)
if state == "auto" or state == "ticked" then
done = done + 1
end
end
return done, #secret.steps, owned(secret.reward) or done == #secret.steps
end
-- Whether a secret is for this character: faction and class.
function internal.ForMe(secret)
if secret.faction and secret.faction ~= _G.UnitFactionGroup("player") then
return false
end
if secret.class and secret.class ~= select(2, _G.UnitClass("player")) then
return false
end
return true
end
function internal.List()
if module.db.view == "events" then
return internal.EVENTS
end
local out = {}
for _, secret in ipairs(internal.DATA) do
if (not module.db.onlyMine or internal.ForMe(secret)) and (module.db.showBeta or secret.status ~= "beta") then
out[#out + 1] = secret
end
end
return out
end
function internal.Waypoint(step, title)
local zone, x, y = internal.Spot(step)
local map = internal.Map(zone)
if map and x then
ns.WorldMap.SetWaypoint(map, x / 100, y / 100, title)
return true
end
local place = internal.QuestPlace(step.quest)
local at = place and place.target
if at then
ns.WorldMap.SetWaypoint(at[1], at[2], at[3], at[4])
return true
end
return false
end

-- The window: secrets on the left, the chosen one's steps on the right, both scrolling. A step row
-- shows its first sentence and the hard facts (where, who gives or takes the quest); the whole text
-- is in its tooltip.
local window, selected
local navRows, stepRows = {}, {}
local NAV = 22
local redraw
-- A step's first sentence, without the parts in brackets, at most about 100 letters.
function internal.Short(text)
local rest = (text or ""):gsub("%s*%b()", "")
local s = ""
-- Whole sentences (or parts up to a ";") until there's enough to act on.
while rest ~= "" and #s < 40 do
local stop = rest:find("[%.!?] ") or rest:find("; ")
local part = stop and rest:sub(1, stop) or rest
rest = stop and rest:sub(stop + 2) or ""
s = s == "" and part or (s .. " " .. part)
end
s = s:gsub(";$", ""):gsub("%s+$", "")
if #s > 105 then
-- Cut at the last comma or colon that keeps most of it, else at a word.
local cut = s:sub(1, 100)
local at = cut:match(".*()[,:]")
s = (at and at > 50 and cut:sub(1, at - 1) or cut:gsub("%s+%S*$", "")) .. "..."
end
return s
end
-- The facts under a step: its spot, and who gives the quest or takes it in.
function internal.Facts(step, state)
local facts = {}
local zone, x, y = internal.Spot(step)
if x then
facts[#facts + 1] = format("%s%.1f, %.1f", zone and (zone .. " ") or "", x, y)
elseif zone then
facts[#facts + 1] = zone
end
local done = state == "auto" or state == "ticked"
local place = not done and internal.QuestPlace(step.quest)
if place and place.name then
local who = format(place.turnIn and L.SECRETS_ROW_TURN_IN or L.SECRETS_ROW_GIVER, place.name)
if place.where and place.where ~= facts[1] then
who = who .. " (" .. place.where .. ")"
end
facts[#facts + 1] = (state == "active" and "|cffffd100" or "|cff80c0ff") .. who .. "|r"
end
return table.concat(facts, "  ·  ")
end
local function button(parent)
local r = CreateFrame("Button", nil, parent)
r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
r.text:SetJustifyH("LEFT")
local hover = r:CreateTexture(nil, "HIGHLIGHT")
hover:SetAllPoints()
hover:SetColorTexture(1, 1, 1, 0.08)
r.selected = r:CreateTexture(nil, "BACKGROUND")
r.selected:SetAllPoints()
r.selected:SetColorTexture(1, 0.82, 0, 0.15)
r.selected:Hide()
return r
end
local function navRow(i)
if navRows[i] then
return navRows[i]
end
local r = button(window.navChild)
r:SetHeight(NAV)
r:SetPoint("TOPLEFT", 0, -(i - 1) * NAV)
r:SetPoint("TOPRIGHT", 0, -(i - 1) * NAV)
r.text:SetPoint("LEFT", 6, 0)
r.text:SetPoint("RIGHT", -40, 0)
r.text:SetWordWrap(false)
r.count = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
r.count:SetPoint("RIGHT", -4, 0)
r:SetScript("OnClick", function(self)
selected = self.secret
window.scroll:SetVerticalScroll(0)
redraw()
end)
navRows[i] = r
return r
end
local function stepRow(i)
if stepRows[i] then
return stepRows[i]
end
local r = button(window.child)
r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
r.mark = r:CreateTexture(nil, "OVERLAY")
r.mark:SetSize(16, 16)
r.mark:SetPoint("TOPLEFT", 4, -3)
r.text:SetFontObject("GameFontHighlight")
r.text:SetPoint("TOPLEFT", 26, -4)
r.text:SetPoint("RIGHT", -6, 0)
r.text:SetJustifyV("TOP")
r.text:SetWordWrap(true)
r.facts = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
r.facts:SetPoint("TOPLEFT", r.text, "BOTTOMLEFT", 0, -3)
r.facts:SetPoint("RIGHT", -6, 0)
r.facts:SetJustifyH("LEFT")
r.facts:SetWordWrap(true)
r:SetScript("OnClick", function(self, which)
if not self.secret then
return
end
if which == "RightButton" or IsShiftKeyDown() or not internal.Waypoint(self.step, self.secret.name) then
if internal.StepDone(self.secret, self.index) ~= "auto" then
internal.Toggle(self.secret, self.index)
redraw()
end
end
end)
r:SetScript("OnEnter", function(self)
if not self.step then
return
end
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(format(L.SECRETS_STEP, self.index), 1, 1, 1)
GameTooltip:AddLine(self.step[1], 1, 0.82, 0, true)
local zone, x, y = internal.Spot(self.step)
if x then
GameTooltip:AddLine(format("%s %.1f, %.1f", zone or "?", x, y), 1, 1, 1)
end
local place = internal.QuestPlace(self.step.quest)
if place then
GameTooltip:AddLine(format(L.SECRETS_QUEST, place.quest or ("#" .. self.step.quest)), 1, 1, 1, true)
if place.name then
GameTooltip:AddLine(format(place.turnIn and L.SECRETS_TURN_IN or L.SECRETS_GIVER, place.name)
.. (place.where and (" (" .. place.where .. ")") or ""), 0.8, 0.8, 0.8, true)
end
end
local done = internal.StepDone(self.secret, self.index)
if done == "active" then
GameTooltip:AddLine(L.SECRETS_IN_LOG, 1, 0.82, 0, true)
end
if done == "auto" then
GameTooltip:AddLine(L.SECRETS_AUTO, 0.25, 1, 0.25, true)
else
if internal.Map(zone) and x or place and place.target then
GameTooltip:AddLine(L.SECRETS_CLICK_WAYPOINT, 0.25, 1, 0.25)
end
GameTooltip:AddLine(done and L.SECRETS_CLICK_UNTICK or L.SECRETS_CLICK_TICK, 0.25, 1, 0.25)
end
GameTooltip:Show()
end)
r:SetScript("OnLeave", function() GameTooltip:Hide() end)
stepRows[i] = r
return r
end
local STATUS_COLOR = { solved = "|cff40ff40", partial = "|cffffd100", beta = "|cffff8040", event = "|cff66bbff" }
function redraw()
if not (window and window:IsShown()) then
return
end
local list = internal.List()
local found = false
for _, s in ipairs(list) do
found = found or s == selected
end
if not found then
selected = list[1]
end
for i = 1, max(#list, #navRows) do
local secret = list[i]
local r = (secret or navRows[i]) and navRow(i)
if secret then
local done, total, all = internal.Progress(secret)
r.secret = secret
r.text:SetText(secret.name)
r.text:SetTextColor(all and 0.25 or 1, all and 1 or 1, all and 0.25 or 1)
r.count:SetText(all and "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t" or format("%d/%d", done, total))
r.selected:SetShown(secret == selected)
r:Show()
elseif r then
r:Hide()
end
end
window.navChild:SetHeight(max(1, #list * NAV))
local s = selected
window.switch:SetText(module.db.view == "events" and L.SECRETS_VIEW_SECRETS or L.SECRETS_VIEW_EVENTS)
local width = window.scroll:GetWidth() or 0
if width < 100 then
width = 480
C_Timer.After(0, redraw)
end
window.child:SetWidth(width)
window.head:SetWidth(width - 16)
window.about:SetWidth(width - 16)
window.reward:SetWidth(width - 16)
if not s then
window.head:SetText("")
window.about:SetText(L.SECRETS_NONE)
window.reward:SetText("")
for _, r in ipairs(stepRows) do
r:Hide()
end
window.child:SetHeight(60)
return
end
window.head:SetText(s.name)
local tags = { STATUS_COLOR[s.status] .. L["SECRETS_STATUS_" .. s.status:upper()] .. "|r" }
if s.level then
tags[#tags + 1] = format(L.SECRETS_LEVEL, s.level)
end
if s.faction then
tags[#tags + 1] = s.faction == "Horde" and _G.FACTION_HORDE or _G.FACTION_ALLIANCE
end
if s.class then
tags[#tags + 1] = (_G.LOCALIZED_CLASS_NAMES_MALE or {})[s.class] or s.class
end
if s.when then
tags[#tags + 1] = s.when
end
window.about:SetText(table.concat(tags, "  ·  ") .. "\n" .. s.desc .. (s.note and ("\n|cff999999" .. s.note .. "|r") or ""))
if s.reward then
local name = _G.C_Item.GetItemNameByID and _G.C_Item.GetItemNameByID(s.reward)
window.reward:SetText(format(L.SECRETS_REWARD, name or ("#" .. s.reward))
.. (owned(s.reward) and " |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t" or ""))
else
window.reward:SetText("")
end
local y = 10 + (window.head:GetStringHeight() or 16) + 6 + (window.about:GetStringHeight() or 30) + 6
+ (s.reward and (window.reward:GetStringHeight() or 12) or 0) + 12
for i = 1, max(#s.steps, #stepRows) do
local step = s.steps[i]
local r = (step or stepRows[i]) and stepRow(i)
if step then
r.secret, r.step, r.index = s, step, i
local state = internal.StepDone(s, i)
local done = state == "auto" or state == "ticked"
r.mark:SetTexture(done and "Interface\\RaidFrame\\ReadyCheck-Ready"
or state == "active" and "Interface\\RaidFrame\\ReadyCheck-Waiting" or "Interface\\Buttons\\UI-CheckBox-Up")
r.text:SetWidth(width - 32)
r.facts:SetWidth(width - 32)
r.text:SetText(format("%d. %s", i, internal.Short(step[1])))
local shade = done and 0.55 or 1
r.text:SetTextColor(shade, shade, shade)
local facts = internal.Facts(step, state)
r.facts:SetText(facts)
r.facts:SetShown(facts ~= "")
r:ClearAllPoints()
r:SetPoint("TOPLEFT", window.child, "TOPLEFT", 0, -y)
r:SetPoint("RIGHT", window.child, "RIGHT", 0, 0)
local height = 8 + (r.text:GetStringHeight() or 14) + (facts ~= "" and (3 + (r.facts:GetStringHeight() or 12)) or 0)
height = max(24, height)
r:SetHeight(height)
y = y + height + 2
r:Show()
elseif r then
r.secret, r.step = nil, nil
r:Hide()
end
end
window.child:SetHeight(y + 6)
end
internal.Redraw = function() redraw() end
local function scrollArea(parent, inset)
local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", inset, "TOPLEFT", 4, -4)
scroll:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -26, 4)
local child = CreateFrame("Frame", nil, scroll)
child:SetSize(1, 1)
scroll:SetScrollChild(child)
return scroll, child
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteSecrets", L.SECRETS_TITLE, {
width = 760, height = 560, resize = { 600, 420, 1200, 1100 },
layout = function() return module.db.window end,
})
local left = ns.Frames.Inset(window)
left:SetPoint("TOPLEFT", 10, -62)
left:SetPoint("BOTTOMLEFT", 10, 30)
left:SetWidth(230)
window.navScroll, window.navChild = scrollArea(window, left)
window.navScroll:SetScript("OnSizeChanged", function(_, w)
window.navChild:SetWidth(w)
end)
local right = ns.Frames.Inset(window)
right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
right:SetPoint("BOTTOMRIGHT", -10, 30)
window.scroll, window.child = scrollArea(window, right)
local child = window.child
window.head = child:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
window.head:SetPoint("TOPLEFT", 8, -10)
window.head:SetPoint("RIGHT", -8, 0)
window.head:SetJustifyH("LEFT")
window.about = child:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
window.about:SetPoint("TOPLEFT", window.head, "BOTTOMLEFT", 0, -6)
window.about:SetPoint("RIGHT", -8, 0)
window.about:SetJustifyH("LEFT")
window.about:SetSpacing(2)
window.reward = child:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
window.reward:SetPoint("TOPLEFT", window.about, "BOTTOMLEFT", 0, -6)
window.reward:SetPoint("RIGHT", -8, 0)
window.reward:SetJustifyH("LEFT")
window.source = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
window.source:SetPoint("BOTTOMLEFT", 16, 10)
window.source:SetPoint("RIGHT", -24, 0)
window.source:SetJustifyH("LEFT")
window.source:SetWordWrap(false)
window.source:SetText(L.SECRETS_SOURCE)
window.switch = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
window.switch:SetSize(150, 22)
window.switch:SetPoint("TOPRIGHT", -12, -32)
window.switch:SetScript("OnClick", function()
module.db.view = module.db.view == "events" and "secrets" or "events"
selected = nil
window.scroll:SetVerticalScroll(0)
redraw()
end)
window:SetScript("OnShow", redraw)
window.scroll:SetScript("OnSizeChanged", function()
if window:IsShown() then
redraw()
end
end)
window:Hide()
end
function module.Toggle(view)
if not window then
makeWindow()
end
if view and view ~= module.db.view then
module.db.view = view
selected = nil
window:Show()
redraw()
return
end
window:SetShown(not window:IsShown())
end
local refreshSoon = ns.Frames.Coalesce(function() redraw() end, 0.5, module)
module.actions = {
{ name = L.SECRETS_OPEN, button = L.SECRETS_OPEN_BUTTON, description = L.SECRETS_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.SECRETS_MACRO_WHAT, "Secrets - MFS", "INV_Misc_QuestionMark", "/secrets"),
}
function module:OnEnable()
self:On("QUEST_TURNED_IN", refreshSoon)
self:On("QUEST_ACCEPTED", function() internal.ResetPlaces() refreshSoon() end)
self:On("QUEST_REMOVED", function() internal.ResetPlaces() refreshSoon() end)
self:On("NEW_TOY_ADDED", refreshSoon)
if ns.QuestieDB and ns.QuestieDB.OnReady then
ns.QuestieDB.OnReady(function() internal.ResetPlaces() refreshSoon() end)
end
self:On("BAG_UPDATE_DELAYED", refreshSoon)
self:On("GET_ITEM_INFO_RECEIVED", refreshSoon)
ns.Slash.Add("MFSSECRETS", "/secrets", function(msg)
module.Toggle((msg or ""):lower():find("event", 1, true) and "events" or "secrets")
end, L.SECRETS_SLASH_HELP)
ns.Slash.Add("MFSEVENTS", "/events", function() module.Toggle("events") end, L.SECRETS_EVENTS_SLASH_HELP)
-- In case the game or another addon already has /events.
ns.Slash.Add("MFSWORLDEVENTS", "/worldevents", function() module.Toggle("events") end, L.SECRETS_EVENTS_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSSECRETS", "/secrets")
ns.Slash.Remove("MFSEVENTS", "/events")
ns.Slash.Remove("MFSWORLDEVENTS", "/worldevents")
if window then
window:Hide()
end
end
function module:OnOptionChanged()
redraw()
end
