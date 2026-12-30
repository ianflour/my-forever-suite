local _, ns = ...
local pairs, ipairs, next, type, min, max, floor = pairs, ipairs, next, type, math.min, math.max, math.floor
local setmetatable, sort, select, huge, wipe = setmetatable, table.sort, select, math.huge, wipe
local InCombatLockdown, C_Timer, C_QuestLog, C_Map = InCombatLockdown, C_Timer, C_QuestLog, C_Map
local C_CVar, GameTooltip, GetQuestLink, EventRegistry = C_CVar, GameTooltip, GetQuestLink, EventRegistry
local GetRealZoneText, GetTime = GetRealZoneText, GetTime
local GetQuestUiMapID, Enum = GetQuestUiMapID, Enum
local L = ns.L
local Quests = ns.Quests
local module = ns.NewModule("QuestTracker", L.QUESTTRACKER_DESC, {
enabled = false,
font = "default",
textScale = 100,
outline = "default",
smooth = false,
background = true,
opacity = 40,
border = false,
padding = 10,
sort = "off",
zone = false,
completed = false,
dim = false,
dimOpacity = 40,
progress = false,
difficulty = false,
tooltip = false,
login = "off",
buttonOnly = false,
count = false,
zones = false,
npcNames = false,
interactKey = false,
waypointStyle = false,
npcNamesSwap = false,
interactKeySwap = false,
waypointStyleSwap = false,
list = true,
listShows = "watched",
hideBlizzard = true,
listWidth = 250,
listHeight = 450,
listScale = 100,
itemButtons = true,
hidden = {},
done = {},
state = {},
folded = {},
})
module.title = L.QUESTTRACKER_TITLE
-- Saved without a default: kept when settings are loaded.
module.keep = { "listRight", "listTop" }
module.category = "quests"
module.presets = { developer = { options = {
sort = "low", completed = true, count = true, dimOpacity = 80, progress = true, tooltip = true, zones = true,
} } }
module.perCharacter = { hidden = true, done = true, state = true, folded = true }
module.internal = {}
local internal = module.internal
module.notice = ns.Gamepad.LimitedNotice()
ns.Migrate(1, function(db)
local saved = db.modules and db.modules.QuestTracker
if saved and saved.opacity == 30 then
saved.opacity = nil
end
end)
ns.Migrate(9, function(db)
for _, root in ipairs(ns.Store.Roots(db)) do
local saved = type(root.settings) == "table" and root.settings.QuestTracker
if type(saved) == "table" then
if saved.collapse == true and saved.login == nil then
saved.login = "collapse"
end
saved.collapse = nil
end
end
end)
local QUESTS, TEXT, BOX = L.QUESTTRACKER_SECTION_QUESTS, L.QUESTTRACKER_SECTION_TEXT,
L.QUESTTRACKER_SECTION_BOX
local HEADER, OBJECTIVES = L.QUESTTRACKER_SECTION_HEADER, L.QUESTTRACKER_SECTION_OBJECTIVES
local LIST = L.QUESTTRACKER_SECTION_LIST
local DIFFICULTY_CVAR = "showQuestDifficultyColor"
module.options = {
{
key = "list",
name = L.QUESTTRACKER_LIST,
description = L.QUESTTRACKER_LIST_DESC,
section = LIST,
added = "1.12.0",
},
{
key = "listShows",
name = L.QUESTTRACKER_LIST_SHOWS,
description = L.QUESTTRACKER_LIST_SHOWS_DESC,
section = LIST,
requires = "list",
added = "1.12.0",
choices = {
{ "watched", L.QUESTTRACKER_LIST_SHOWS_WATCHED },
{ "all", L.QUESTTRACKER_LIST_SHOWS_ALL },
},
},
{
key = "hideBlizzard",
name = L.QUESTTRACKER_HIDE_BLIZZARD,
description = L.QUESTTRACKER_HIDE_BLIZZARD_DESC,
section = LIST,
requires = "list",
added = "1.12.0",
},
{
key = "itemButtons",
name = L.QUESTTRACKER_ITEMS,
description = L.QUESTTRACKER_ITEMS_DESC,
section = LIST,
requires = "list",
added = "1.15.0",
},
{
key = "listWidth",
name = L.QUESTTRACKER_LIST_WIDTH,
description = L.QUESTTRACKER_LIST_WIDTH_DESC,
section = LIST,
requires = "list",
added = "1.12.0",
min = 180, max = 420, step = 10, format = L.ICONMARK_PIXELS,
},
{
key = "listHeight",
name = L.QUESTTRACKER_LIST_HEIGHT,
description = L.QUESTTRACKER_LIST_HEIGHT_DESC,
section = LIST,
requires = "list",
added = "1.12.0",
min = 150, max = 900, step = 25, format = L.ICONMARK_PIXELS,
},
{
key = "sort",
name = L.QUESTTRACKER_SORT,
description = L.QUESTTRACKER_SORT_DESC,
section = QUESTS,
added = "0.8.2",
changed = "1.9.0",
choices = {
{ "off", L.QUESTTRACKER_SORT_OFF },
{ "low", L.QUESTTRACKER_SORT_LOW },
{ "high", L.QUESTTRACKER_SORT_HIGH },
{ "zone", L.QUESTTRACKER_SORT_ZONE },
},
},
{
key = "zone",
name = L.QUESTTRACKER_ZONE,
description = L.QUESTTRACKER_ZONE_DESC,
section = QUESTS,
added = "0.9.0",
},
{
key = "completed",
name = L.QUESTTRACKER_COMPLETED,
description = L.QUESTTRACKER_COMPLETED_DESC,
section = QUESTS,
added = "1.9.0",
},
{
key = "difficulty",
name = L.QUESTTRACKER_DIFFICULTY,
description = L.QUESTTRACKER_DIFFICULTY_DESC,
section = QUESTS,
cvar = DIFFICULTY_CVAR,
available = function() return C_CVar.GetCVar(DIFFICULTY_CVAR) ~= nil end,
needs = L.SETTINGS_NEEDS_CLIENT,
added = "1.9.0",
},
{
key = "tooltip",
name = L.QUESTTRACKER_TOOLTIP,
description = L.QUESTTRACKER_TOOLTIP_DESC,
section = QUESTS,
added = "1.9.0",
},
{
key = "login",
name = L.QUESTTRACKER_LOGIN,
description = L.QUESTTRACKER_LOGIN_DESC,
section = QUESTS,
added = "1.8.0",
changed = "1.10.0",
choices = {
{ "off", L.QUESTTRACKER_LOGIN_OFF },
{ "collapse", L.QUESTTRACKER_LOGIN_COLLAPSE },
{ "remember", L.QUESTTRACKER_LOGIN_REMEMBER },
},
},
{
key = "buttonOnly",
name = L.QUESTTRACKER_BUTTON_ONLY,
description = L.QUESTTRACKER_BUTTON_ONLY_DESC,
section = QUESTS,
added = "1.10.0",
},
{
key = "progress",
name = L.QUESTTRACKER_PROGRESS,
description = L.QUESTTRACKER_PROGRESS_DESC,
section = OBJECTIVES,
added = "1.9.0",
},
{
key = "dim",
name = L.QUESTTRACKER_DIM,
description = L.QUESTTRACKER_DIM_DESC,
section = OBJECTIVES,
slider = "dimOpacity",
added = "1.9.0",
},
{
key = "dimOpacity",
name = L.QUESTTRACKER_DIM_OPACITY,
description = L.QUESTTRACKER_DIM_OPACITY_DESC,
section = OBJECTIVES,
requires = "dim",
added = "1.9.0",
min = 10, max = 80, step = 5, format = "%d%%",
},
{
key = "count",
name = L.QUESTTRACKER_COUNT,
description = L.QUESTTRACKER_COUNT_DESC,
section = HEADER,
added = "1.9.0",
},
{
key = "zones",
name = L.QUESTTRACKER_ZONES,
description = L.QUESTTRACKER_ZONES_DESC,
section = HEADER,
added = "1.9.0",
changed = "1.10.0",
},
{
key = "npcNames",
name = L.QUESTTRACKER_NPCNAMES,
description = L.QUESTTRACKER_NPCNAMES_DESC,
section = HEADER,
added = "1.10.0",
},
{
key = "npcNamesSwap",
name = L.QUESTTRACKER_SWAP_CLICKS,
description = L.QUESTTRACKER_SWAP_ONE_DESC,
section = HEADER,
requires = "npcNames",
added = "1.10.0",
},
{
key = "interactKey",
name = L.QUESTTRACKER_INTERACT,
description = L.QUESTTRACKER_INTERACT_DESC,
section = HEADER,
added = "1.10.0",
},
{
key = "interactKeySwap",
name = L.QUESTTRACKER_SWAP_CLICKS,
description = L.QUESTTRACKER_SWAP_ONE_DESC,
section = HEADER,
requires = "interactKey",
added = "1.10.0",
},
{
key = "waypointStyle",
name = L.QUESTTRACKER_WAYPOINTS,
description = L.QUESTTRACKER_WAYPOINTS_DESC,
section = HEADER,
added = "1.10.0",
available = function()
local toggle = ns.GameToggles.Get("waypoints")
return toggle ~= nil and toggle:Usable()
end,
needs = L.SETTINGS_NEEDS_MODULE:format(L.WAYPOINTS_TITLE),
},
{
key = "waypointStyleSwap",
name = L.QUESTTRACKER_SWAP_CLICKS,
description = L.QUESTTRACKER_SWAP_WAYPOINTS_DESC,
section = HEADER,
requires = "waypointStyle",
added = "1.10.0",
available = function()
local toggle = ns.GameToggles.Get("waypoints")
return toggle ~= nil and toggle:Usable()
end,
needs = L.SETTINGS_NEEDS_MODULE:format(L.WAYPOINTS_TITLE),
},
{
key = "font",
name = L.QUESTTRACKER_FONT,
description = L.QUESTTRACKER_FONT_DESC,
section = TEXT,
choices = ns.Fonts.ChoicesAfter({ "default", L.QUESTTRACKER_DEFAULT }),
},
{
key = "textScale",
name = L.QUESTTRACKER_TEXT_SIZE,
description = L.QUESTTRACKER_TEXT_SIZE_DESC,
section = TEXT,
added = "1.12.0",
min = 60, max = 150, step = 5, format = "%d%%",
},
ns.Fonts.OutlineOption("outline", TEXT),
ns.Fonts.SmoothOption("smooth", TEXT, { added = "1.10.0" }),
{
key = "background",
name = L.QUESTTRACKER_BACKGROUND,
description = L.QUESTTRACKER_BACKGROUND_DESC,
section = BOX,
slider = "opacity",
},
{
key = "opacity",
name = L.QUESTTRACKER_OPACITY,
description = L.QUESTTRACKER_OPACITY_DESC,
section = BOX,
requires = "background",
min = 10, max = 100, step = 5, format = "%d%%",
},
{
key = "border",
name = L.QUESTTRACKER_BORDER,
description = L.QUESTTRACKER_BORDER_DESC,
section = BOX,
requires = "background",
},
{
key = "padding",
name = L.QUESTTRACKER_PADDING,
description = L.QUESTTRACKER_PADDING_DESC,
section = BOX,
requires = "background",
min = 0, max = 24, step = 2, format = L.ICONMARK_PIXELS,
},
}
local KNOWN_FONTS = { "ObjectiveTrackerHeaderFont", "ObjectiveTrackerLineFont", "ObjectiveTrackerFont12",
"ObjectiveTrackerFont14", "ObjectiveTrackerFont16", "ObjectiveTrackerFont18", "ObjectiveTrackerFont20" }
local original = setmetatable({}, { __mode = "k" })
local box
local faded = false
local function tracker()
return ObjectiveTrackerFrame
end
local function applyFont(font)
local saved = original[font]
if not saved then
local file, size, flags = font:GetFont()
if not file then
return
end
saved = { file, size, flags }
original[font] = saved
end
local db = module.db
local file = saved[1]
if db.font ~= "default" and ns.Fonts.CanChange() then
file = db.font
end
local flags = ns.Fonts.Flags(saved[3], db.outline, db.smooth)
local _, size = font:GetFont()
local scale = db.textScale or 100
if scale ~= 100 then
-- Text size: the font's own size scaled; Edit Mode's text size still sets that base.
if size and size ~= saved.scaled then
saved[2] = size
end
size = floor(saved[2] * scale / 100 + 0.5)
saved.scaled = size
elseif saved.scaled then
size = (size == saved.scaled) and saved[2] or size
saved.scaled = nil
end
font:SetFont(file, size or saved[2], flags)
end
local function isTrackerFont(font)
if type(font) ~= "table" or not font.GetName then
return false
end
local name = font:GetName()
return type(name) == "string" and name:find("^ObjectiveTracker") ~= nil
end
local function findFonts(frame, depth)
for _, region in ipairs({ frame:GetRegions() }) do
if region.GetFontObject then
local font = region:GetFontObject()
if font and not original[font] and isTrackerFont(font) then
applyFont(font)
end
end
end
if depth > 0 then
for _, child in ipairs({ frame:GetChildren() }) do
findFonts(child, depth - 1)
end
end
end
local function styled()
local db = module.db
return db.font ~= "default" or db.outline ~= ns.Fonts.KEEP or db.smooth or (db.textScale or 100) ~= 100
end
local function applyFonts()
for _, name in ipairs(KNOWN_FONTS) do
local font = _G[name]
if isTrackerFont(font) then
applyFont(font)
end
end
for font in pairs(original) do
applyFont(font)
end
end
local function restoreFonts()
for font, saved in pairs(original) do
local _, size = font:GetFont()
if saved.scaled and size == saved.scaled then
size = saved[2]
end
font:SetFont(saved[1], size or saved[2], saved[3])
original[font] = nil
end
end
local function newBox()
local frame = tracker()
local b = ns.Frames.TooltipBox(frame)
b:SetFrameLevel(max(0, frame:GetFrameLevel() - 1))
b:Hide()
return b
end
local function setColors()
local alpha = module.db.opacity / 100
local borderAlpha = module.db.border and 1 or 0
local r, g, b = 1, 1, 1
if TOOLTIP_DEFAULT_COLOR then
r, g, b = TOOLTIP_DEFAULT_COLOR:GetRGB()
end
local slice = box.NineSlice
if slice and slice.SetCenterColor then
slice:SetCenterColor(0, 0, 0, alpha)
slice:SetBorderColor(r, g, b, borderAlpha)
elseif box.SetBackdropColor then
box:SetBackdropColor(0, 0, 0, alpha)
box:SetBackdropBorderColor(r, g, b, borderAlpha)
end
end
local function isDrawn(region)
if not (region.IsVisible and region:IsVisible()) or region:GetAlpha() <= 0 then
return false
end
if region.GetDrawLayer and region:GetDrawLayer() == "HIGHLIGHT" then
return false
end
if region.GetText then
local text = region:GetText()
return text ~= nil and text ~= ""
end
return true
end
local fitBox
local SETTLE = 0.2
local Profiler = ns.Profiler
local PART_FONTS = Profiler.Part(module, L.QUESTTRACKER_PART_FONTS)
local PART_FIT = Profiler.Part(module, L.QUESTTRACKER_PART_FIT)
local PART_SORT = Profiler.Part(module, L.QUESTTRACKER_PART_SORT)
local fitSoon = ns.Frames.Coalesce(function() Profiler.Call(PART_FIT, fitBox) end)
local fitSettled = ns.Frames.Coalesce(function() Profiler.Call(PART_FIT, fitBox) end, SETTLE)
local OVERHANG = 6
local function requestFit()
if not module.enabled then
return
end
fitSoon()
fitSettled()
end
local function watch(frame)
module:HookScript(frame, "OnShow", requestFit)
module:HookScript(frame, "OnHide", requestFit)
module:HookScript(frame, "OnSizeChanged", requestFit)
end
local buffers = {}
local function pack(key, ...)
local list = buffers[key]
if not list then
list = {}
buffers[key] = list
end
local n = select("#", ...)
for i = 1, n do
list[i] = select(i, ...)
end
for i = n + 1, #list do
list[i] = nil
end
return list, n
end
local function measure(frame, bounds, depth)
watch(frame)
if not frame:IsVisible() or frame:GetEffectiveAlpha() <= 0 then
return
end
local regions, count = pack(depth * 2, frame:GetRegions())
for i = 1, count do
local region = regions[i]
if isDrawn(region) then
local _, bottom, width, height = region:GetRect()
if bottom and width > 1 and height > 1 then
bounds.bottom = min(bounds.bottom or bottom, bottom)
end
end
end
if depth > 0 then
local children, total = pack(depth * 2 + 1, frame:GetChildren())
for i = 1, total do
measure(children[i], bounds, depth - 1)
end
end
end
function fitBox()
local frame = tracker()
if not (module.enabled and module.db.background) or not frame:IsVisible() or internal.buttonOnly() then
if box then
box:Hide()
end
return
end
box = box or newBox()
local bounds = {}
for _, child in ipairs({ frame:GetChildren() }) do
if child ~= box and child ~= frame.NineSlice and child ~= frame.Selection then
measure(child, bounds, 5)
end
end
local _, frameBottom, _, frameHeight = frame:GetRect()
if not (bounds.bottom and frameBottom) then
box:Hide()
return
end
local frameTop = frameBottom + frameHeight
local pad = module.db.padding
box:ClearAllPoints()
box:SetPoint("TOPLEFT", frame, "TOPLEFT", -OVERHANG - pad, pad)
box:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", pad, bounds.bottom - frameTop - pad)
setColors()
box:Show()
end
local dimmed = setmetatable({}, { __mode = "k" })
local colored = setmetatable({}, { __mode = "k" })
local seen = {}
local function finishedLine(line, objective)
if objective then
return ns.IsTrue(objective.finished)
end
local states = ObjectiveTrackerAnimLineState
local state = line.state
return states ~= nil and state ~= nil and (state == states.Completing or state == states.Completed
or state == states.Fading)
end
local function restoreColor(text)
local style = text.colorStyle
if type(style) == "table" and style.r then
text:SetTextColor(style.r, style.g, style.b)
end
end
local function undim()
for text in pairs(dimmed) do
text:SetAlpha(1)
dimmed[text] = nil
end
end
local function uncolor()
for text in pairs(colored) do
restoreColor(text)
colored[text] = nil
end
end
local PROGRESS_START = { r = 0.8, g = 0.8, b = 0.8 }
local PROGRESS_HALF = NORMAL_FONT_COLOR or { r = 1, g = 0.82, b = 0 }
local PROGRESS_DONE = GREEN_FONT_COLOR or { r = 0.1, g = 1, b = 0.1 }
local function progressColor(objective)
local have, need = objective.numFulfilled, objective.numRequired
if not (ns.IsNumber(have) and ns.IsNumber(need)) or need <= 1 or have <= 0 then
return nil
end
local part = min(have / need, 1) * 2
local from, to = PROGRESS_START, PROGRESS_HALF
if part > 1 then
from, to, part = PROGRESS_HALF, PROGRESS_DONE, part - 1
end
return from.r + (to.r - from.r) * part, from.g + (to.g - from.g) * part, from.b + (to.b - from.b) * part
end
internal.progressColor = progressColor
local QUEST_TRACKERS = { "QuestObjectiveTracker", "CampaignQuestObjectiveTracker" }
local function styleBlock(block, section)
local lines = block.usedLines
if type(lines) ~= "table" then
return
end
local db = module.db
local alpha = db.dim and db.dimOpacity / 100 or nil
local color = db.progress and not block.isHighlighted
local questID = block.id
local objectives = type(questID) == "number" and C_QuestLog.GetQuestObjectives
and C_QuestLog.GetQuestObjectives(questID) or nil
for _, line in pairs(lines) do
local text = line.Text
if text and text.SetAlpha then
seen[text] = true
local key = line.objectiveKey
local objective = objectives and type(key) == "number" and objectives[key] or nil
if type(objective) ~= "table" then
objective = nil
end
local finished = finishedLine(line, objective)
if alpha and finished then
text:SetAlpha(alpha)
dimmed[text] = section
elseif dimmed[text] then
text:SetAlpha(1)
dimmed[text] = nil
end
local r, g, b
if color and objective and not finished then
r, g, b = progressColor(objective)
end
if r then
text:SetTextColor(r, g, b)
colored[text] = section
elseif colored[text] then
colored[text] = nil
if not block.isHighlighted then
restoreColor(text)
end
end
end
end
end
local function clearSeen()
for text in pairs(seen) do
seen[text] = nil
end
end
local function onBlockLeave(button)
local block = button:GetParent()
if module.db.progress and block and type(block.parentModule) == "table" then
styleBlock(block, block.parentModule)
clearSeen()
end
end
local function styleSection(section)
if not section.EnumerateActiveBlocks then
return
end
local watchLeave = module.db.progress
section:EnumerateActiveBlocks(function(block)
styleBlock(block, section)
if watchLeave then
module:HookScript(block.HeaderButton, "OnLeave", onBlockLeave)
end
end)
for text, owner in pairs(dimmed) do
if owner == section and not seen[text] then
text:SetAlpha(1)
dimmed[text] = nil
end
end
for text, owner in pairs(colored) do
if owner == section and not seen[text] then
restoreColor(text)
colored[text] = nil
end
end
clearSeen()
end
local function stylesLines()
return module.db.dim or module.db.progress
end
local function styleLines()
if not module.db.dim and next(dimmed) ~= nil then
undim()
end
if not module.db.progress and next(colored) ~= nil then
uncolor()
end
if not stylesLines() then
return
end
for _, name in ipairs(QUEST_TRACKERS) do
local section = _G[name]
if type(section) == "table" then
styleSection(section)
end
end
end
local styleSoon = ns.Frames.Coalesce(styleLines, nil, module)
local styleSettled = ns.Frames.Coalesce(styleLines, SETTLE, module)
local function requestStyle()
styleSoon()
styleSettled()
end
module:OnWhile(function(db) return db.dim or db.progress end, {
QUEST_LOG_UPDATE = requestStyle,
QUEST_WATCH_LIST_CHANGED = requestStyle,
})
local function onSectionUpdate(section)
if stylesLines() then
styleSection(section)
requestStyle()
end
end
local function onUpdate()
if styled() then
Profiler.Call(PART_FONTS, findFonts, tracker(), 4)
end
styleLines()
Profiler.Call(PART_FIT, fitBox)
fitSettled()
end
local function setFaded(on)
on = false
if on == faded then
return
end
faded = on
tracker():SetAlpha(on and module.db.fadeOpacity / 100 or 1)
end
local HOLD = 1
local held, heldUntil
-- Changing watches or the followed quest from addon code while the world map is open (its quest pins
-- get acquired under taint: ADDON_ACTION_BLOCKED SetPassThroughButtons) or in combat (the tracker's
-- aura code then reads secrets) taints Blizzard's code: wait for both to end.
local function blizzardBusy()
if InCombatLockdown() then
return true
end
local map = _G.WorldMapFrame
return map ~= nil and map:IsShown() and true or false
end
internal.blizzardBusy = blizzardBusy
local function followingNothing()
if C_SuperTrack.IsSuperTrackingAnything then
return not ns.IsTrueOrSecret(C_SuperTrack.IsSuperTrackingAnything())
end
return Quests.Selected() == nil
end
local function restoreHeld()
if not held then
return
end
if GetTime() > heldUntil or not C_QuestLog.GetLogIndexForQuestID(held) then
held = nil
return
end
if blizzardBusy() then
return
end
if followingNothing() then
C_SuperTrack.SetSuperTrackedQuestID(held)
end
end
local restoreHeldSoon = ns.Frames.Coalesce(restoreHeld, nil, module)
local function keepFollowed(questID)
if not (questID and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID) then
return
end
held, heldUntil = questID, GetTime() + HOLD
restoreHeldSoon()
end
internal.keepFollowed = keepFollowed
local function onSuperTrackingChanged()
if held and followingNothing() then
restoreHeldSoon()
end
end
local function onQuestTurnedIn(_, questID)
if questID == held then
held = nil
end
end
local SORT_DELAY = 0.2
local LEAVING_WAIT = 3
local leavingSince
local sortAfterCombat = false
local sortGaveUp = false
local addsToTop = true
local addEndKnown = false
local function watchesMatch(ids)
if C_QuestLog.GetNumQuestWatches() ~= #ids then
return false
end
for i = 1, #ids do
if C_QuestLog.GetQuestIDForQuestWatchIndex(i) ~= ids[i] then
return false
end
end
return true
end
local function watchedQuests()
local watched = {}
for i = 1, C_QuestLog.GetNumQuestWatches() do
local questID = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
if questID then
watched[questID] = true
end
end
return watched
end
internal.watchedQuests = watchedQuests
local function blocksLeaving()
local watched, found
local function check(block)
if block.cached and watched[block.id] then
found = true
end
end
for _, name in ipairs(QUEST_TRACKERS) do
local section = _G[name]
local count = type(section) == "table" and section.numCachedBlocks
if type(count) == "number" and count > 0 then
if not section.EnumerateActiveBlocks then
return true
end
watched = watched or watchedQuests()
section:EnumerateActiveBlocks(check)
if found then
return true
end
end
end
return false
end
local requestSort
local questHeaders
local function sortWatches()
local order = module.db.sort
if not module.enabled or order == "off" or sortGaveUp then
return
end
-- The suite's list sorts by itself. Reordering the watches (and re-focusing the quest after) from
-- addon code taints the world map's quest pins, which then fail in combat: skip it then.
if internal.list and internal.list.On() then
return
end
if InCombatLockdown() then
sortAfterCombat = true
leavingSince = nil
return
end
if blizzardBusy() then
requestSort()
return
end
if blocksLeaving() then
local now = GetTime()
leavingSince = leavingSince or now
if now - leavingSince < LEAVING_WAIT then
requestSort()
else
leavingSince = nil
end
return
end
leavingSince = nil
local headers, zoneOrder, here
if order == "zone" then
headers, zoneOrder = questHeaders()
here = GetRealZoneText()
here = type(here) == "string" and here:lower() or nil
end
local watched = {}
for i = 1, C_QuestLog.GetNumQuestWatches() do
local questID = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
local level = Quests.Level(questID)
if not level then
return
end
local group = 0
if headers then
local header = headers[questID]
if not header then
group = huge
elseif header:lower() ~= here then
group = zoneOrder[header] or huge
end
end
watched[i] = { id = questID, level = level, index = i, group = group }
end
local sorted = {}
for i, quest in ipairs(watched) do
sorted[i] = quest
end
local highFirst = order == "high"
sort(sorted, function(a, b)
if a.group ~= b.group then
return a.group < b.group
end
if a.level ~= b.level then
if highFirst then
return a.level > b.level
end
return a.level < b.level
end
return a.index < b.index
end)
local from, to, step
if addsToTop then
for i = #sorted, 1, -1 do
if sorted[i] ~= watched[i] then
from, to, step = i, 1, -1
break
end
end
else
for i = 1, #sorted do
if sorted[i] ~= watched[i] then
from, to, step = i, #sorted, 1
break
end
end
end
if not from then
return
end
local ids = {}
for i, quest in ipairs(sorted) do
ids[i] = quest.id
end
local super = ns.Quests.Selected()
for i = from, to, step do
C_QuestLog.RemoveQuestWatch(ids[i])
end
for i = from, to, step do
C_QuestLog.AddQuestWatch(ids[i])
end
keepFollowed(super)
C_Timer.After(0, function()
if watchesMatch(ids) then
addEndKnown = true
elseif not addEndKnown then
addEndKnown = true
addsToTop = not addsToTop
requestSort()
else
sortGaveUp = true
end
end)
end
requestSort = ns.Frames.Coalesce(function() Profiler.Call(PART_SORT, sortWatches) end, SORT_DELAY)
local function onCombatEnd()
if sortAfterCombat then
sortAfterCombat = false
requestSort()
end
end
module:OnWhile("sort", {
QUEST_WATCH_LIST_CHANGED = requestSort,
QUEST_LOG_UPDATE = requestSort,
ZONE_CHANGED_NEW_AREA = requestSort,
PLAYER_REGEN_ENABLED = onCombatEnd,
})
local function setSorting(on)
if on then
sortGaveUp = false
requestSort()
else
sortAfterCombat = false
end
end
local TURNED_IN_HOLD = 10
local turnedIn = {}
local function untrackTurnedIn()
if next(turnedIn) == nil or InCombatLockdown() then
return
end
local now = GetTime()
local watched = watchedQuests()
for questID, at in pairs(turnedIn) do
if not watched[questID] or now - at > TURNED_IN_HOLD then
turnedIn[questID] = nil
else
C_QuestLog.RemoveQuestWatch(questID)
end
end
end
local untrackTurnedInSoon = ns.Frames.Coalesce(untrackTurnedIn, nil, module)
local function onTurnedIn(_, questID)
if type(questID) == "number" then
turnedIn[questID] = GetTime()
untrackTurnedInSoon()
end
end
local function onAccepted(_, questID)
if type(questID) == "number" then
turnedIn[questID] = nil
end
end
local function onTurnedInChange()
if next(turnedIn) ~= nil then
untrackTurnedInSoon()
end
end
local AZEROTH = ns.WorldMap.AZEROTH
local mapNames
local filteredZone
local zoneAfterCombat = false
local function hiddenQuests(create)
local hidden = module.db.hidden
if next(hidden) == nil and not create then
return nil
end
return hidden
end
local function isPlace(header)
if not mapNames then
mapNames = {}
if C_Map and C_Map.GetMapChildrenInfo then
for _, info in ipairs(C_Map.GetMapChildrenInfo(AZEROTH, nil, true) or {}) do
if type(info.name) == "string" then
mapNames[info.name:lower()] = true
end
end
end
end
return next(mapNames) == nil or mapNames[header:lower()] or ns.Instances.ByName(header) ~= nil
end
local ZONE_MAP = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
local function findZone(mapID)
local info = mapID and mapID ~= 0 and C_Map.GetMapInfo(mapID)
while info and info.mapType and info.mapType > ZONE_MAP do
local parent = info.parentMapID and info.parentMapID ~= 0 and C_Map.GetMapInfo(info.parentMapID)
if not (parent and parent.mapType and parent.mapType >= ZONE_MAP) then
return info.mapID
end
info = parent
end
return info and info.mapType == ZONE_MAP and info.mapID or nil
end
-- A map's zone, kept: maps don't move, and every C_Map.GetMapInfo call makes a new table (a quest's
-- sources can have hundreds of spawns).
local zoneOf = {}
local function zoneMap(mapID)
if type(mapID) ~= "number" then
return findZone(mapID)
end
local zone = zoneOf[mapID]
if zone == nil then
zone = findZone(mapID) or false
zoneOf[mapID] = zone
end
return zone or nil
end
-- The zones a quest takes you to, from QuestieDB: its own zone, and where its work is (what to
-- kill, use or loot, and extra objective spots) or, once complete, who takes it in. Nil when
-- QuestieDB doesn't know the quest.
local MAX_SOURCES = 30
local function questZones(questID, complete)
local QuestieDB = ns.QuestieDB
if not QuestieDB.IsReady() then
return nil
end
local quest = QuestieDB.Quest(questID)
if not quest then
return nil
end
local zones, seen = {}, {}
local function addMap(mapID)
if not mapID or seen[mapID] then
return
end
seen[mapID] = true
local zone = zoneMap(mapID)
if zone then
zones[zone] = true
end
end
local function addSpawns(entity)
if entity then
addMap(entity.uiMapID)
for _, spawn in ipairs(entity.spawns or {}) do
addMap(spawn.uiMapID)
end
end
end
addMap(quest.uiMapID)
if complete then
for _, npc in ipairs(quest.finishers.npcs) do
addSpawns(QuestieDB.Npc(npc))
end
for _, object in ipairs(quest.finishers.objects) do
addSpawns(QuestieDB.Object(object))
end
else
for _, objective in ipairs(quest.objectives) do
if objective.kind == "npc" then
addSpawns(QuestieDB.Npc(objective.id))
elseif objective.kind == "object" then
addSpawns(QuestieDB.Object(objective.id))
elseif objective.kind == "killCredit" then
for _, npc in ipairs(objective.ids or {}) do
addSpawns(QuestieDB.Npc(npc))
end
elseif objective.kind == "item" then
local item = QuestieDB.Item(objective.id)
for i = 1, min(#(item and item.npcDrops or {}), MAX_SOURCES) do
addSpawns(QuestieDB.Npc(item.npcDrops[i]))
end
for i = 1, min(#(item and item.objectDrops or {}), MAX_SOURCES) do
addSpawns(QuestieDB.Object(item.objectDrops[i]))
end
end
end
for _, extra in ipairs(quest.extras) do
for _, spawn in ipairs(extra.spawns or {}) do
addMap(spawn.uiMapID)
end
end
end
return next(zones) and zones or nil
end
internal.questZones = questZones
function questHeaders()
local headers, order, header, count = {}, {}, nil, 0
for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
local info = C_QuestLog.GetInfo(i)
if info and info.isHeader then
header = info.title
if type(header) == "string" and not order[header] then
count = count + 1
order[header] = count
end
elseif info and info.questID and type(header) == "string" then
headers[info.questID] = header
end
end
return headers, order
end
local function questComplete(questID)
return C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID) and true or false
end
local function onWatchListChanged()
local hidden = hiddenQuests()
if not hidden then
return
end
local watched = watchedQuests()
for questID in pairs(hidden) do
if watched[questID] then
hidden[questID] = nil
end
end
end
local function filterZone()
if not (module.enabled and module.db.zone) then
return
end
local zone = GetRealZoneText()
if type(zone) ~= "string" or zone == "" or zone == filteredZone then
return
end
if InCombatLockdown() then
zoneAfterCombat = true
return
end
if (C_QuestLog.GetNumQuestLogEntries()) == 0 then
return
end
filteredZone = zone
zone = zone:lower()
local headers = questHeaders()
local super = ns.Quests.Selected()
local here = C_Map and C_Map.GetBestMapForUnit and zoneMap(C_Map.GetBestMapForUnit("player"))
local known = {}
local function belongs(questID)
if questID == super then
return true
end
-- QuestieDB knows where the quest's work is: that decides.
if here then
local zones = known[questID]
if zones == nil then
zones = questZones(questID, questComplete(questID)) or false
known[questID] = zones
end
if zones then
return zones[here] and true or false
end
end
local header = headers[questID]
if not header or header:lower() == zone then
return true
end
local there = here and GetQuestUiMapID and zoneMap(GetQuestUiMapID(questID, true))
if isPlace(header) then
if there and there == here then
return true
end
return C_QuestLog.IsOnMap and (C_QuestLog.IsOnMap(questID)) and true or false
end
return not there or there == here
end
local leaving = {}
for questID in pairs(watchedQuests()) do
if not belongs(questID) then
leaving[#leaving + 1] = questID
end
end
local hidden = hiddenQuests(#leaving > 0)
for _, questID in ipairs(leaving) do
C_QuestLog.RemoveQuestWatch(questID)
hidden[questID] = true
end
if not hidden then
return
end
local holdDone = module.db.completed
for questID in pairs(hidden) do
if not C_QuestLog.GetLogIndexForQuestID(questID) then
hidden[questID] = nil
elseif holdDone and questComplete(questID) then
elseif belongs(questID) then
C_QuestLog.AddQuestWatch(questID)
end
end
onWatchListChanged()
end
local function onZoneCombatEnd()
if zoneAfterCombat then
zoneAfterCombat = false
filterZone()
end
end
local function restoreHidden()
ns.AfterCombat(function()
local hidden = hiddenQuests()
if not hidden then
return
end
for questID in pairs(hidden) do
C_QuestLog.AddQuestWatch(questID)
end
module.db.hidden = {}
end)
end
module:OnWhile("zone", {
-- A quest picked up here may take you elsewhere: sort it at once.
QUEST_ACCEPTED = function()
filteredZone = nil
filterZone()
end,
ZONE_CHANGED_NEW_AREA = filterZone,
PLAYER_ENTERING_WORLD = filterZone,
QUEST_LOG_UPDATE = filterZone,
QUEST_WATCH_LIST_CHANGED = onWatchListChanged,
PLAYER_REGEN_ENABLED = onZoneCombatEnd,
})
local function setZoneFilter(on)
filteredZone = nil
zoneAfterCombat = false
if on then
filterZone()
else
restoreHidden()
end
end
local DONE_DELAY = 0.5
local doneAfterCombat = false
local function giveBack(questID, toZone)
if toZone then
module.db.hidden[questID] = true
return true
end
C_QuestLog.AddQuestWatch(questID)
return false
end
local function refilterZone()
filteredZone = nil
filterZone()
end
local function hideCompleted()
if not (module.enabled and module.db.completed) then
return
end
if InCombatLockdown() then
doneAfterCombat = true
return
end
if (C_QuestLog.GetNumQuestLogEntries()) == 0 or not C_QuestLog.IsComplete then
return
end
local done, hidden = module.db.done, module.db.hidden
local toZone = module.db.zone and true or false
local refilter = false
for questID, untracked in pairs(done) do
if not C_QuestLog.GetLogIndexForQuestID(questID) then
done[questID] = nil
elseif not questComplete(questID) then
done[questID] = nil
if untracked and giveBack(questID, toZone) then
refilter = true
end
end
end
for questID in pairs(hidden) do
if questComplete(questID) then
hidden[questID] = nil
if done[questID] == nil then
done[questID] = true
end
end
end
local super = ns.Quests.Selected()
local removed = false
for questID in pairs(watchedQuests()) do
if done[questID] == nil and questComplete(questID) then
C_QuestLog.RemoveQuestWatch(questID)
done[questID] = true
removed = true
end
end
if removed then
keepFollowed(super)
end
if refilter then
refilterZone()
end
end
local requestDone = ns.Frames.Coalesce(hideCompleted, DONE_DELAY, module)
local function onDoneWatchListChanged()
local done = module.db.done
if next(done) ~= nil then
local watched = watchedQuests()
for questID, untracked in pairs(done) do
if untracked and watched[questID] then
done[questID] = false
end
end
end
requestDone()
end
local function onDoneCombatEnd()
if doneAfterCombat then
doneAfterCombat = false
requestDone()
end
end
local function restoreDone(toZone)
ns.AfterCombat(function()
local done = module.db.done
if next(done) == nil then
return
end
module.db.done = {}
local refilter = false
for questID, untracked in pairs(done) do
if untracked and giveBack(questID, toZone) then
refilter = true
end
end
if refilter then
refilterZone()
end
end)
end
module:OnWhile("completed", {
QUEST_LOG_UPDATE = requestDone,
QUEST_WATCH_LIST_CHANGED = onDoneWatchListChanged,
PLAYER_REGEN_ENABLED = onDoneCombatEnd,
})
local function setDoneFilter(on)
doneAfterCombat = false
if on then
requestDone()
else
restoreDone(module.db.zone and true or false)
end
end
-- No collapsing of the game's own tracker at login: SetCollapsed from addon code taints its
-- collapsed flag for the whole session, and every tracker update in combat is then blocked.
-- The list (QuestList.lua) applies At Login to itself.
local faint = setmetatable({}, { __mode = "k" })
local buttonOnly = false
function internal.buttonOnly()
return buttonOnly
end
local function updateButtonOnly()
local frame = tracker()
local header = frame.Header
local on = module.enabled and module.db.buttonOnly and not ns.Gamepad.On() and frame.IsCollapsed
and frame:IsCollapsed() and type(header) == "table" or false
buttonOnly = on and true or false
if type(header) ~= "table" then
return
end
for _, region in ipairs({ header.Text, header.Background }) do
if type(region) == "table" and region.SetAlpha then
if buttonOnly then
faint[region] = true
region:SetAlpha(0)
elseif faint[region] then
faint[region] = nil
region:SetAlpha(1)
end
end
end
requestFit()
end
local function setButtonOnly()
local frame = tracker()
if module.enabled and module.db.buttonOnly and frame.SetCollapsed then
module:Hook(frame, "SetCollapsed", updateButtonOnly)
end
updateButtonOnly()
end
local TOOLTIP_GAP = 30
local tooltipHeard = false
local function onBlockEnter(_, block, questID, inGroup)
if not (module.enabled and module.db.tooltip) or inGroup or type(block) ~= "table" then
return
end
local link = type(questID) == "number" and GetQuestLink and GetQuestLink(questID)
if not ns.IsText(link, true) then
return
end
GameTooltip:SetOwner(block, "ANCHOR_NONE")
GameTooltip:ClearAllPoints()
GameTooltip:SetPoint("TOPRIGHT", block, "TOPLEFT", -TOOLTIP_GAP, 0)
GameTooltip:SetHyperlink(link)
GameTooltip:Show()
end
local function setTooltip()
if module.db.tooltip and not tooltipHeard and EventRegistry and EventRegistry.RegisterCallback then
tooltipHeard = true
EventRegistry:RegisterCallback("OnQuestBlockHeader.OnEnter", onBlockEnter, module)
end
end
function module:IsAvailable()
return ObjectiveTrackerFrame ~= nil
end
local updateLater = ns.Frames.Coalesce(onUpdate, nil, module)
function module:OnEnable()
local frame = tracker()
if styled() then
applyFonts()
end
if frame.Update then
self:Hook(frame, "Update", onUpdate)
else
self:On("QUEST_LOG_UPDATE", updateLater)
self:On("QUEST_WATCH_LIST_CHANGED", updateLater)
end
for _, name in ipairs(QUEST_TRACKERS) do
self:Hook(_G[name], "Update", onSectionUpdate)
end
self:HookScript(frame, "OnSizeChanged", requestFit)
self:HookScript(frame, "OnShow", requestFit)
self:On("PLAYER_REGEN_DISABLED", function() setFaded(true) end)
self:On("PLAYER_REGEN_ENABLED", function() setFaded(false) end)
self:On("SUPER_TRACKING_CHANGED", onSuperTrackingChanged)
self:On("QUEST_TURNED_IN", onQuestTurnedIn)
self:On("QUEST_TURNED_IN", onTurnedIn)
self:On("QUEST_ACCEPTED", onAccepted)
self:On("QUEST_LOG_UPDATE", onTurnedInChange)
self:On("QUEST_WATCH_LIST_CHANGED", onTurnedInChange)
self:On("PLAYER_REGEN_ENABLED", onTurnedInChange)
setFaded(InCombatLockdown())
setSorting(self.db.sort ~= "off")
setZoneFilter(self.db.zone)
setDoneFilter(self.db.completed)
internal.updateHeader()
setTooltip()
setButtonOnly()
onUpdate()
if internal.list then
internal.list.Update()
end
end
function module:OnDisable()
if internal.list then
internal.list.Stop()
end
if internal.ItemButtonsOff then
internal.ItemButtonsOff()
end
internal.updateHeader()
updateButtonOnly()
wipe(turnedIn)
restoreFonts()
undim()
uncolor()
restoreHidden()
restoreDone(false)
if box then
box:Hide()
end
if faded then
faded = false
tracker():SetAlpha(1)
end
end
function module:OnOptionChanged(key)
if not self.enabled then
return
end
if not internal.list then
-- the list's file loads only after a game restart
elseif key == "list" or key == "hideBlizzard" then
internal.list.Update()
else
if key == "font" or key == "outline" or key == "smooth" or key == "textScale" then
internal.list.StyleFonts()
end
internal.list.Refresh()
end
if key == "count" or key == "zones" or key == "npcNames" or key == "interactKey"
or key == "waypointStyle" or key == "npcNamesSwap" or key == "interactKeySwap"
or key == "waypointStyleSwap" then
internal.updateHeader()
elseif key == "tooltip" then
setTooltip()
elseif key == "login" then
elseif key == "buttonOnly" then
setButtonOnly()
elseif key == "font" or key == "outline" or key == "smooth" or key == "textScale" then
if styled() then
applyFonts()
else
restoreFonts()
end
fitBox()
elseif key == "fade" then
setFaded(InCombatLockdown())
elseif key == "fadeOpacity" then
if faded then
tracker():SetAlpha(self.db.fadeOpacity / 100)
end
elseif key == "sort" then
setSorting(self.db.sort ~= "off")
elseif key == "zone" then
setZoneFilter(self.db.zone)
elseif key == "completed" then
setDoneFilter(self.db.completed)
elseif key == "dim" or key == "dimOpacity" or key == "progress" then
styleLines()
else
fitBox()
end
end
