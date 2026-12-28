local _, ns = ...
local tonumber, format, floor, min = tonumber, string.format, math.floor, math.min
local sqrt, atan2, ipairs, type = math.sqrt, math.atan2, ipairs, type
local tconcat = table.concat
local CreateFrame, UIParent, WorldFrame, C_Map, C_QuestLog = CreateFrame, UIParent, WorldFrame, C_Map, C_QuestLog
local GetPlayerFacing, GetTime, UnitIsGhost = GetPlayerFacing, GetTime, UnitIsGhost
local C_Timer, C_Navigation, C_SuperTrack = C_Timer, C_Navigation, C_SuperTrack
local L = ns.L
local WorldMap = ns.WorldMap
local module = ns.NewModule("Waypoints", L.WAYPOINTS_DESC, {
enabled = false,
way = true,
arrow = true,
quest = true,
questName = true,
corpse = true,
clearOnArrival = true,
eta = false,
style = "arrow",
markerScale = 100,
scale = 100,
x = 0,
y = 296,
dismiss = false,
dismissFor = 5,
dismissTooltip = true,
hideGame = true,
hidden = {},
})
module.perCharacter = { hidden = true }
module.title = L.WAYPOINTS_TITLE
module.presets = { developer = { options = { eta = true } } }
module.category = "map"
module.added = "0.8.0"
ns.Migrate(1, function(db)
local saved = db.modules and db.modules.Waypoints
if saved and saved.y == 530 and (saved.x or 0) == 0 then
saved.y = nil
end
end)
local function canMarker()
return C_Navigation and C_Navigation.GetFrame and C_Navigation.GetDistance
and C_Navigation.WasClampedToScreen and C_Navigation.HasValidScreenPosition and true or false
end
local function worldStyle()
return module.db.arrow and module.db.style == "world" and canMarker()
end
local function bothStyle()
return module.db.arrow and module.db.style == "both" and canMarker()
end
local function markerStyle()
return worldStyle() or bothStyle()
end
local function isHidden()
local hidden = module.db and module.db.hidden
return type(hidden) == "table" and hidden.on == true
end
local STYLES = { "arrow", "world", "both" }
module.options = {
{ key = "way", name = L.WAYPOINTS_WAY, description = L.WAYPOINTS_WAY_DESC },
{ key = "arrow", name = L.WAYPOINTS_ARROW, description = L.WAYPOINTS_ARROW_DESC },
{ key = "style", name = L.WAYPOINTS_STYLE, description = L.WAYPOINTS_STYLE_DESC,
requires = "arrow", added = "1.10.0", available = canMarker, needs = L.SETTINGS_NEEDS_CLIENT,
choices = {
{ "arrow", L.WAYPOINTS_STYLE_ARROW },
{ "world", L.WAYPOINTS_STYLE_WORLD },
{ "both", L.WAYPOINTS_STYLE_BOTH },
} },
{ key = "markerScale", name = L.WAYPOINTS_MARKER_SIZE, description = L.WAYPOINTS_MARKER_SIZE_DESC,
requires = "arrow", added = "1.10.0", min = 50, max = 200, step = 10, format = "%d%%",
shown = function(db) return db.style ~= "arrow" end },
{ key = "quest", name = L.WAYPOINTS_QUEST, description = L.WAYPOINTS_QUEST_DESC,
requires = "arrow", added = "0.9.0" },
{ key = "questName", name = L.WAYPOINTS_QUEST_NAME, description = L.WAYPOINTS_QUEST_NAME_DESC,
requires = "quest", added = "0.9.0" },
{ key = "corpse", name = L.WAYPOINTS_CORPSE, description = L.WAYPOINTS_CORPSE_DESC,
requires = "arrow", added = "0.9.0" },
{ key = "clearOnArrival", name = L.WAYPOINTS_CLEAR_ON_ARRIVAL,
description = L.WAYPOINTS_CLEAR_ON_ARRIVAL_DESC, requires = "arrow", added = "0.9.0",
changed = "1.1.0" },
{ key = "eta", name = L.WAYPOINTS_ETA, description = L.WAYPOINTS_ETA_DESC,
requires = "arrow", added = "1.9.0" },
{ key = "dismiss", name = L.WAYPOINTS_DISMISS, description = L.WAYPOINTS_DISMISS_DESC,
requires = "arrow", added = "1.10.0", slider = "dismissFor" },
{ key = "dismissFor", name = L.WAYPOINTS_DISMISS_FOR, description = L.WAYPOINTS_DISMISS_FOR_DESC,
requires = "dismiss", added = "1.10.0", min = 1, max = 30, step = 1,
format = ns.Text.Minutes },
{ key = "dismissTooltip", name = L.WAYPOINTS_DISMISS_TOOLTIP,
description = L.WAYPOINTS_DISMISS_TOOLTIP_DESC, requires = "dismiss", added = "1.10.0" },
{ key = "hideGame", name = L.WAYPOINTS_HIDE_GAME, description = L.WAYPOINTS_HIDE_GAME_DESC,
requires = "arrow", added = "1.10.0" },
}
local markerMissing = false
module.notice = {
text = L.WAYPOINTS_MARKER_MISSING,
description = L.WAYPOINTS_MARKER_MISSING_DESC,
shown = function()
return markerMissing and module.enabled and worldStyle()
end,
}
local function mapName(mapID)
return WorldMap.MapName(mapID, "#" .. mapID)
end
local function words(text)
local list, ends = {}, {}
for word, last in text:gsub(",", " "):gmatch("(%S+)()") do
list[#list + 1] = word
ends[#ends + 1] = last
end
return list, ends
end
local CLEAR = { clear = true, reset = true, off = true, remove = true }
local function share()
if not C_Map.GetUserWaypointHyperlink then
ns.Print(L.WAYPOINTS_SHARE_UNAVAILABLE)
return
end
local link = not (C_Map.HasUserWaypoint and not C_Map.HasUserWaypoint())
and C_Map.GetUserWaypointHyperlink()
if not link or link == "" then
ns.Print(L.WAYPOINTS_SHARE_NONE)
return
end
C_Timer.After(0, function()
local util = ChatFrameUtil
local insert = util and util.InsertLink or ChatEdit_InsertLink
if insert and insert(link) then
return
end
local open = util and util.OpenChat or ChatFrame_OpenChat
if open then
open(link)
else
ns.Print(L.WAYPOINTS_SHARE_UNAVAILABLE)
end
end)
end
local function way(message)
if not (module.enabled and module.db.way) then
return
end
if not WorldMap.CanWaypoint() then
ns.Print(L.WAYPOINTS_UNAVAILABLE)
return
end
message = message or ""
local list, ends = words(message)
if #list == 1 and CLEAR[list[1]:lower()] then
C_Map.ClearUserWaypoint()
ns.Print(L.WAYPOINTS_CLEARED)
return
end
if #list == 1 and list[1]:lower() == "share" then
share()
return
end
local at
for i = 1, #list - 1 do
if tonumber(list[i]) and tonumber(list[i + 1]) then
at = i
break
end
end
if not at then
ns.Print(L.WAYPOINTS_USAGE)
return
end
local x, y = tonumber(list[at]), tonumber(list[at + 1])
if x < 0 or x > 100 or y < 0 or y > 100 then
ns.Print(L.WAYPOINTS_RANGE)
return
end
local mapID
if at > 1 then
local name = tconcat(list, " ", 1, at - 1)
mapID = WorldMap.FindMap(name)
if not mapID then
ns.Print(format(L.WAYPOINTS_NO_ZONE, name))
return
end
else
mapID = C_Map.GetBestMapForUnit("player")
if not mapID then
ns.Print(L.WAYPOINTS_NO_MAP)
return
end
end
local text = message:sub(ends[at + 1]):match("^[%s,]*(.-)%s*$")
if not WorldMap.SetWaypoint(mapID, x / 100, y / 100, text) then
ns.Print(format(L.WAYPOINTS_NOT_HERE, mapName(mapID)))
return
end
if text ~= "" then
ns.Print(format(L.WAYPOINTS_SET_NOTE, text, mapName(mapID), x, y))
else
ns.Print(format(L.WAYPOINTS_SET, mapName(mapID), x, y))
end
end
local WAY_KEY, WAY_SLASH = "MYFOREVERSUITE_WAY", "/way"
local function syncWay()
if module.enabled and module.db.way then
ns.Slash.Add(WAY_KEY, WAY_SLASH, way,
{ usage = "[zone] x y [note]", description = L.WAYPOINTS_WAY_HELP, owner = "Waypoints" })
else
ns.Slash.Remove(WAY_KEY, WAY_SLASH)
end
end
local ARRIVED = 10
local QUEST_INTERVAL = 1
local function selectedQuest()
return module.db.quest and ns.Quests.Selected() or nil
end
local function followCorpse()
return module.db.corpse and UnitIsGhost("player") and true or false
end
local cachedQuest, cachedPoint, cachedTitle, checkedAt = nil, nil, nil, 0
local cachedCorpse, corpseCheckedAt = nil, nil
local cachedWaypoint, cachedNote, waypointRead = nil, nil, false
local function readPin()
if not waypointRead then
waypointRead = true
cachedWaypoint = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
cachedNote = WorldMap.WaypointNote(cachedWaypoint)
end
return cachedWaypoint, cachedNote
end
local function destination()
if followCorpse() then
local now = GetTime()
if not corpseCheckedAt or now - corpseCheckedAt >= QUEST_INTERVAL then
cachedCorpse, corpseCheckedAt = WorldMap.CorpsePoint(), now
end
if cachedCorpse then
return cachedCorpse, L.WAYPOINTS_CORPSE_LABEL, "corpse"
end
end
local questID = selectedQuest()
if questID then
local now = GetTime()
if questID ~= cachedQuest or now - checkedAt >= QUEST_INTERVAL then
local point = WorldMap.QuestPoint(questID)
if not (point and cachedPoint and questID == cachedQuest
and point.uiMapID == cachedPoint.uiMapID
and point.position.x == cachedPoint.position.x
and point.position.y == cachedPoint.position.y) then
cachedPoint = point
end
cachedQuest, checkedAt = questID, now
cachedTitle = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
end
if cachedPoint then
return cachedPoint, module.db.questName and cachedTitle or nil, "quest"
end
end
local pin, note = readPin()
return pin, note, pin and "pin" or nil
end
local toward = WorldMap.FromPlayer
local ARROW_ATLAS = "Navigation-Tracked-Arrow"
local ARROW_TEXTURE = "Interface\\Minimap\\MiniMap-QuestArrow"
local SIZE = 48
local INTERVAL = 0
local frame, watcher
local dismissedUntil = 0
local dismissTimer = ns.Frames.Timer(module)
local function dismissed()
return GetTime() < dismissedUntil
end
local function hidesGame()
return module.enabled and module.db.arrow and module.db.hideGame
and (isHidden() or dismissed()) or false
end
local onArrowClick, onArrowEnter
local distanceText = ns.Text.Yards
local function newFrame()
local f = CreateFrame("Frame", nil, UIParent)
f:SetSize(SIZE, SIZE)
f:SetScript("OnMouseUp", function(self, button) onArrowClick(self, button) end)
f:SetScript("OnEnter", function(self) onArrowEnter(self) end)
f:SetScript("OnLeave", function() GameTooltip:Hide() end)
f.arrow = f:CreateTexture(nil, "ARTWORK")
f.arrow:SetPoint("CENTER")
if ns.Frames.HasAtlas(ARROW_ATLAS) then
f.arrow:SetAtlas(ARROW_ATLAS)
else
f.arrow:SetTexture(ARROW_TEXTURE)
end
f.arrow:SetSize(SIZE * 0.6, SIZE * 0.6)
f.distance = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
f.distance:SetPoint("TOP", f, "BOTTOM", 0, 4)
f.quest = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.quest:SetPoint("TOP", f.distance, "BOTTOM", 0, -2)
-- long quest titles wrap onto a second line and then end in "..."
f.quest:SetWidth(220)
f.quest:SetMaxLines(2)
f:Hide()
return f
end
local function place()
frame:SetScale(module.db.scale / 100)
ns.EditMode.Place(frame, module.db.x, module.db.y)
end
local arrival = ns.Arrival.New()
local function distanceLine(yards, seconds)
if seconds then
return format(L.WAYPOINTS_ETA_FORMAT, distanceText(yards), ns.Text.Clock(seconds))
end
return distanceText(yards)
end
local shownYards, shownSeconds, shownTitle
local headedToPin = false
local function checkArrival(yards)
if yards >= ARRIVED then
headedToPin = true
elseif headedToPin and module.db.clearOnArrival then
headedToPin = false
C_Map.ClearUserWaypoint()
end
end
local MARKER_SIZE = 100
local ELLIPSE_X, ELLIPSE_Y = 500, 200
local CHANGE_HIDE = 0.2
local TRACKING = Enum and Enum.SuperTrackingType or {}
local NAV_STATE = Enum and Enum.NavigationState or {}
local ICONS = {}
if TRACKING.Quest then ICONS[TRACKING.Quest] = "Navigation-Tracked-Icon" end
if TRACKING.UserWaypoint then ICONS[TRACKING.UserWaypoint] = "Waypoint-MapPin-Tracked" end
if TRACKING.Content then ICONS[TRACKING.Content] = "Waypoint-MapPin-Tracked" end
if TRACKING.Corpse then ICONS[TRACKING.Corpse] = "Navigation-Tombstone-Icon" end
local DEFAULT_ICON = "Navigation-Tracked-Icon"
local KIND_NAMES = {}
if TRACKING.Quest then KIND_NAMES[TRACKING.Quest] = "quest" end
if TRACKING.UserWaypoint then KIND_NAMES[TRACKING.UserWaypoint] = "pin" end
if TRACKING.Corpse then KIND_NAMES[TRACKING.Corpse] = "corpse" end
local STATE_ALPHA = {}
if NAV_STATE.Occluded then STATE_ALPHA[NAV_STATE.Occluded] = 0.6 end
if NAV_STATE.InRange then STATE_ALPHA[NAV_STATE.InRange] = 1 end
if NAV_STATE.Disabled then STATE_ALPHA[NAV_STATE.Disabled] = 0 end
local BLIZZARD_PARTS = { "Icon", "Arrow", "DistanceText", "IconBorder" }
local blizzardHidden = false
local marker
local markerAlpha, fadedAt, hiddenUntil = 0, nil, 0
local function newMarker()
local f = CreateFrame("Frame", nil, UIParent)
f:SetFrameStrata("BACKGROUND")
f:SetSize(MARKER_SIZE, MARKER_SIZE)
f.icon = f:CreateTexture(nil, "ARTWORK")
f.icon:SetPoint("CENTER")
f.arrow = f:CreateTexture(nil, "ARTWORK")
f.arrow:SetAtlas(ARROW_ATLAS, true)
f.arrow:Hide()
f.distance = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
f.distance:SetPoint("TOP", f.icon, "BOTTOM", 0, -8)
f.note = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.note:SetPoint("TOP", f.distance, "BOTTOM", 0, -2)
f.note:SetWidth(220)
f.note:SetMaxLines(2)
f.kind = false
f.yards, f.seconds, f.title = nil, nil, nil
f:SetAlpha(0)
f:Hide()
return f
end
local function hideBlizzardMarker(hide)
if hide == blizzardHidden then
return
end
local blizzard = _G.SuperTrackedFrame
if type(blizzard) ~= "table" then
return
end
blizzardHidden = hide
for _, key in ipairs(BLIZZARD_PARTS) do
local region = blizzard[key]
if type(region) == "table" and region.SetAlpha then
region:SetAlpha(hide and 0 or 1)
end
end
end
local function hideMarker()
if marker then
marker:Hide()
marker.nav, marker.clamped = nil, nil
end
markerAlpha, fadedAt = 0, nil
end
local function trackedKind()
local kind = C_SuperTrack and C_SuperTrack.GetHighestPrioritySuperTrackingType
and C_SuperTrack.GetHighestPrioritySuperTrackingType()
return ns.IsNumber(kind) and kind or nil
end
local function screenCenter()
local x, y = WorldFrame:GetCenter()
local scale = UIParent:GetEffectiveScale()
if not (ns.IsNumber(x) and ns.IsNumber(y) and ns.IsNumber(scale) and scale > 0) then
return nil
end
return x / scale, y / scale
end
local function placeClamped(nav)
local navX, navY = nav:GetCenter()
local centerX, centerY = screenCenter()
if not (centerX and ns.IsNumber(navX) and ns.IsNumber(navY)) then
return false
end
local dx, dy = navX - centerX, navY - centerY
local across = sqrt(ELLIPSE_X * ELLIPSE_X * dy * dy + ELLIPSE_Y * ELLIPSE_Y * dx * dx)
if across == 0 then
return false
end
local ratio = ELLIPSE_X * ELLIPSE_Y / across
local x, y = dx * ratio, dy * ratio
local scale = marker:GetScale()
marker:ClearAllPoints()
marker:SetPoint("CENTER", WorldFrame, "CENTER", x / scale, y / scale)
local length = sqrt(x * x + y * y)
local width, height = marker.icon:GetSize()
local radius = (width > height and width or height)
marker.arrow:ClearAllPoints()
marker.arrow:SetPoint("CENTER", marker, "CENTER", x / length * radius, y / length * radius)
marker.arrow:SetRotation(atan2(-x, y))
return true
end
local function updateMarker(arrowShows)
local nav = C_Navigation.GetFrame()
local yards = C_Navigation.GetDistance()
if not nav or not ns.IsNumber(yards) then
return false
end
local state = C_Navigation.GetTargetState and C_Navigation.GetTargetState()
local target = ns.IsNumber(state) and STATE_ALPHA[state] or 1
if target <= 0 or not ns.IsTrue(C_Navigation.HasValidScreenPosition()) then
return false
end
local kind = trackedKind()
if arrowShows and arrowShows ~= (kind ~= nil and KIND_NAMES[kind] or nil) then
return false
end
if kind ~= nil and kind == TRACKING.UserWaypoint then
checkArrival(yards)
end
if yards < ARRIVED then
hideMarker()
return true
end
if kind ~= marker.kind then
marker.kind = kind
marker.icon:SetAtlas(kind and ICONS[kind] or DEFAULT_ICON, true)
end
local clamped = ns.IsTrue(C_Navigation.WasClampedToScreen())
if clamped then
if not placeClamped(nav) then
return false
end
elseif marker.nav ~= nav or marker.clamped ~= false then
marker:ClearAllPoints()
marker:SetPoint("CENTER", nav, "CENTER")
end
marker.nav, marker.clamped = nav, clamped
marker.arrow:SetShown(clamped)
local lines = not clamped and not arrowShows
marker.distance:SetShown(lines)
marker.note:SetShown(lines)
if lines then
local seconds
if module.db.eta then
arrival:Add(GetTime(), yards)
seconds = arrival:Countdown(GetTime())
end
local rounded = floor(yards + 0.5)
if rounded ~= marker.yards or seconds ~= marker.seconds then
marker.yards, marker.seconds = rounded, seconds
marker.distance:SetText(distanceLine(yards, seconds))
end
local _, note = readPin()
local title = kind == TRACKING.UserWaypoint and note or ""
if title ~= marker.title then
marker.title = title
marker.note:SetText(title)
end
end
if clamped then
target = 1
end
local now = GetTime()
if now < hiddenUntil then
target = 0
end
markerAlpha = target
fadedAt = now
marker:SetAlpha(markerAlpha)
marker:Show()
hideBlizzardMarker(true)
return true
end
local function updateArrow()
if ns.EditMode.IsActive() then
return nil
end
local point, title, kind = destination()
local yards, angle = toward(point)
if kind == "pin" and yards then
checkArrival(yards)
end
local facing = GetPlayerFacing and GetPlayerFacing()
if not yards or yards < ARRIVED or not (facing and ns.IsReadable(facing)) then
frame:Hide()
return nil
end
frame.arrow:SetRotation(angle - facing)
local rounded = floor(yards + 0.5)
local seconds
if module.db.eta then
local now = GetTime()
arrival:Add(now, yards)
seconds = arrival:Countdown(now)
end
if rounded ~= shownYards or seconds ~= shownSeconds then
shownYards, shownSeconds = rounded, seconds
frame.distance:SetText(distanceLine(yards, seconds))
end
title = title or ""
if title ~= shownTitle then
shownTitle = title
frame.quest:SetText(title)
end
frame:Show()
return kind
end
local function setMissing(missing)
if missing == markerMissing then
return
end
markerMissing = missing
ns.RefreshSetting(module.name)
end
local function update()
if marker and bothStyle() then
if not updateMarker(updateArrow()) then
hideMarker()
hideBlizzardMarker(false)
end
setMissing(false)
return
end
if marker and worldStyle() then
if updateMarker() then
setMissing(false)
if not ns.EditMode.IsActive() then
frame:Hide()
end
return
end
hideMarker()
hideBlizzardMarker(false)
setMissing(true)
end
updateArrow()
end
local function arrowWanted()
if not (module.enabled and module.db.arrow) then
return false
end
local pin = C_Map.HasUserWaypoint and C_Map.HasUserWaypoint()
if followCorpse() or selectedQuest() ~= nil or pin then
return true
end
if markerStyle() then
local tracking = C_SuperTrack and C_SuperTrack.IsSuperTrackingAnything
and ns.IsTrueOrSecret(C_SuperTrack.IsSuperTrackingAnything())
return tracking or UnitIsGhost("player") or false
end
return false
end
local function refresh()
if not frame then
return
end
cachedQuest = nil
corpseCheckedAt = nil
waypointRead = false
shownYards, shownSeconds, shownTitle = nil, nil, nil
arrival:Reset()
if marker and markerStyle() then
marker.yards, marker.seconds, marker.title = nil, nil, nil
hiddenUntil = GetTime() + CHANGE_HIDE
markerAlpha = 0
marker:SetAlpha(0)
else
hideMarker()
end
if arrowWanted() and not dismissed() and not isHidden() then
watcher:Show()
update()
else
watcher:Hide()
hideMarker()
hideBlizzardMarker(hidesGame())
setMissing(false)
if not ns.EditMode.IsActive() then
frame:Hide()
end
end
end
local function pinKey()
local pin = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
local at = pin and pin.position
if not (at and ns.IsNumber(pin.uiMapID) and ns.IsNumber(at.x) and ns.IsNumber(at.y)) then
return nil
end
return format("%d:%.4f:%.4f", pin.uiMapID, at.x, at.y)
end
local knownPin
local LOADING = 5
local enteredAt = -LOADING
local function trackNewPin()
local key = pinKey()
local new = key ~= nil and key ~= knownPin and GetTime() - enteredAt >= LOADING
knownPin = key
if not (new and markerStyle() and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint
and C_Map.HasUserWaypoint) then
return new
end
C_Timer.After(0, function()
if not (module.enabled and markerStyle() and ns.IsTrue(C_Map.HasUserWaypoint()))
or UnitIsGhost("player") then
return
end
C_SuperTrack.SetSuperTrackedUserWaypoint(true)
local questFirst = TRACKING.Quest ~= nil and trackedKind() == TRACKING.Quest
local arrowsQuest = bothStyle() and selectedQuest() ~= nil
if (questFirst or arrowsQuest) and C_SuperTrack.SetSuperTrackedQuestID then
C_SuperTrack.SetSuperTrackedQuestID(0)
end
end)
return new
end
local function forgetDismissed()
dismissedUntil = 0
dismissTimer:Cancel()
end
local function dismissOn()
return module.enabled and module.db.arrow and module.db.dismiss or false
end
local function syncMouse()
if not frame then
return
end
ns.AfterCombat(function()
local on = dismissOn()
frame:EnableMouse(on)
if on and frame.SetPassThroughButtons then
frame:SetPassThroughButtons("LeftButton")
end
end)
end
function onArrowEnter(self)
if ns.EditMode.IsActive() or not (dismissOn() and module.db.dismissTooltip) then
return
end
local minutes = module.db.dismissFor
GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
GameTooltip_SetTitle(GameTooltip, L.WAYPOINTS_TITLE)
GameTooltip:AddLine(format(ns.Text.Plural(L.WAYPOINTS_DISMISS_HINT, minutes), minutes),
GREEN_FONT_COLOR:GetRGB())
GameTooltip:Show()
end
function onArrowClick(self, button)
if button ~= "RightButton" or ns.EditMode.IsActive() or not dismissOn() then
return
end
local seconds = module.db.dismissFor * 60
dismissedUntil = GetTime() + seconds
dismissTimer:Start(seconds + 0.1, refresh)
if GameTooltip:IsOwned(self) then
GameTooltip:Hide()
end
refresh()
end
local function waypointChanged()
headedToPin = false
if trackNewPin() then
forgetDismissed()
end
refresh()
end
local function sample(active)
shownYards, shownSeconds, shownTitle = nil, nil, nil
if active then
frame.arrow:SetRotation(0)
frame.distance:SetText(distanceLine(120, module.db.eta and 45 or nil))
frame.quest:SetText(module.db.quest and module.db.questName and L.WAYPOINTS_QUEST_NAME_SAMPLE
or "")
frame:Show()
else
frame:Hide()
refresh()
end
end
module:OnWhile("arrow", {
USER_WAYPOINT_UPDATED = waypointChanged,
PLAYER_ENTERING_WORLD = function()
knownPin, enteredAt = pinKey(), GetTime()
refresh()
end,
})
module:OnWhile(function(db)
return db.arrow and (db.quest or db.style ~= "arrow")
end, { SUPER_TRACKING_CHANGED = refresh })
module:OnWhile(function(db)
return db.arrow and (db.corpse or db.style ~= "arrow")
end, { PLAYER_ALIVE = refresh, PLAYER_UNGHOST = refresh })
local function syncArrow()
if module.enabled and module.db.arrow then
if not frame then
frame = newFrame()
watcher = ns.Frames.Watcher(module, INTERVAL, update)
end
if markerStyle() then
marker = marker or newMarker()
marker:SetScale(module.db.markerScale / 100)
end
knownPin = pinKey()
place()
ns.EditMode.RegisterModule(module, frame, L.WAYPOINTS_ARROW, place, sample)
else
forgetDismissed()
if frame then
ns.EditMode.Unregister(frame)
end
end
if not markerStyle() or not (module.enabled and module.db.arrow) then
hideMarker()
hideBlizzardMarker(false)
end
if not worldStyle() or not module.enabled then
setMissing(false)
end
syncMouse()
refresh()
end
local STYLE_LOOK = {
arrow = { L.WAYPOINTS_STYLE_ARROW, L.WAYPOINTS_STYLE_TO_ARROW, ARROW_ATLAS,
L.WAYPOINTS_STYLE_CLICK_ARROW },
world = { L.WAYPOINTS_STYLE_WORLD, L.WAYPOINTS_STYLE_TO_WORLD, "Navigation-Tracked-Icon",
L.WAYPOINTS_STYLE_CLICK_WORLD },
both = { L.WAYPOINTS_STYLE_BOTH, L.WAYPOINTS_STYLE_TO_BOTH, "Waypoint-MapPin-Tracked",
L.WAYPOINTS_STYLE_CLICK_BOTH },
}
local function currentStyle()
local style = module.db and module.db.style
return STYLE_LOOK[style] and style or "arrow"
end
local function nextStyle()
local style = currentStyle()
for i, name in ipairs(STYLES) do
if name == style then
return STYLES[i % #STYLES + 1]
end
end
return STYLES[1]
end
local setHidden
local showToggle = ns.GameToggles.New({
key = "waypoints",
text = L.WAYPOINTS_HIDE,
game = false,
inCombat = true,
IsOn = function()
return not isHidden()
end,
Switch = function()
setHidden(not isHidden())
end,
Available = function()
return module.enabled and module.db.arrow or false
end,
Icon = function()
return STYLE_LOOK[currentStyle()][3]
end,
button = "MyForeverSuiteWaypointsButton",
binding = L.WAYPOINTS_HIDE_BINDING,
})
local styleToggle = ns.GameToggles.New({
key = "waypointStyle",
text = L.WAYPOINTS_STYLE,
game = false,
inCombat = true,
IsOn = function()
return currentStyle() ~= "arrow"
end,
Switch = function()
ns.SetOption(module.name, "style", nextStyle())
end,
Available = function()
return module.enabled and module.db.arrow and canMarker() or false
end,
})
showToggle.right = styleToggle
function setHidden(hidden)
local saved = module.db and module.db.hidden
if type(saved) ~= "table" or hidden == isHidden() then
return
end
saved.on = hidden or nil
if not hidden then
forgetDismissed()
end
refresh()
showToggle:Changed()
end
function showToggle.Tooltip(tooltip)
GameTooltip_SetTitle(tooltip, L.WAYPOINTS_TITLE)
if not showToggle:Usable() then
tooltip:AddLine(L.WAYPOINTS_STYLE_UNUSABLE, GRAY_FONT_COLOR:GetRGB())
return
end
tooltip:AddLine(STYLE_LOOK[currentStyle()][1], HIGHLIGHT_FONT_COLOR:GetRGB())
if isHidden() then
tooltip:AddLine(L.WAYPOINTS_HIDDEN, GRAY_FONT_COLOR:GetRGB())
end
local showHint, styleHint
if showToggle:IsClick("LeftButton") then
showHint = isHidden() and L.WAYPOINTS_HINT_SHOW or L.WAYPOINTS_HINT_HIDE
styleHint = STYLE_LOOK[nextStyle()][2]
else
showHint = isHidden() and L.WAYPOINTS_HINT_SHOW_RIGHT or L.WAYPOINTS_HINT_HIDE_RIGHT
styleHint = STYLE_LOOK[nextStyle()][4]
end
if not styleToggle:Usable() then
styleHint = nil
end
local first, second = showHint, styleHint
if styleHint and not showToggle:IsClick("LeftButton") then
first, second = styleHint, showHint
end
tooltip:AddLine(first, GREEN_FONT_COLOR:GetRGB())
if second then
tooltip:AddLine(second, GREEN_FONT_COLOR:GetRGB())
end
end
local provider = {
Target = function()
if not module.db.arrow then
return nil
end
local point, _, kind = destination()
if not (point and point.uiMapID and point.position) then
return nil
end
local yards = toward(point)
return { mapID = point.uiMapID, x = point.position.x, y = point.position.y, kind = kind,
title = kind == "quest" and cachedTitle or nil, yards = yards }
end,
}
function module:OnEnable()
ns.Providers.Set("waypoints", provider)
syncWay()
syncArrow()
end
function module:OnDisable()
ns.Providers.Set("waypoints", nil)
syncWay()
syncArrow()
end
function module:OnOptionChanged(option)
if option == "way" then
syncWay()
elseif option == "arrow" or option == "quest" or option == "corpse" or option == "style"
or option == "markerScale" then
syncArrow()
elseif option == "hideGame" then
refresh()
elseif option == "dismiss" then
if not module.db.dismiss then
forgetDismissed()
end
syncMouse()
refresh()
elseif option == "eta" and frame then
if ns.EditMode.IsActive() then
sample(true)
else
refresh()
end
end
end
