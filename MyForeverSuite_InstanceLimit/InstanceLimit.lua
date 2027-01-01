local _, ns = ...
-- Instance Limit: the dungeons and raids you've entered against WoW Forever's limit of 5 a hour,
-- for all your characters together (the limit is per account). Like Nova Instance Tracker: a run's
-- hour counts from when you leave it (from when you entered while you're still inside), and going
-- back into the same copy of a dungeon doesn't count again. Which copy you're in is read from the
-- GUIDs of the creatures you target, mouse over or see nameplates of.
local _G, ipairs, type, format, floor, max, min, tonumber, time = _G, ipairs, type, string.format, math.floor,
math.max, math.min, tonumber, time
local ceil = math.ceil
local CreateFrame, UIParent, InCombatLockdown = CreateFrame, UIParent, InCombatLockdown
local L = ns.L
local module = ns.NewModule("InstanceLimit", L.INSTANCELIMIT_DESC, {
enabled = false,
panel = true,
hideEmpty = true,
list = true,
announce = true,
runs = {},
x = 0,
y = 200,
scale = 100,
})
module.title = L.INSTANCELIMIT_TITLE
module.category = "items"
module.added = "1.50.0"
module.options = {
{ key = "panel", name = L.INSTANCELIMIT_PANEL, description = L.INSTANCELIMIT_PANEL_DESC, added = "1.53.0" },
{ key = "hideEmpty", name = L.INSTANCELIMIT_HIDE_EMPTY, description = L.INSTANCELIMIT_HIDE_EMPTY_DESC },
{ key = "list", name = L.INSTANCELIMIT_LIST, description = L.INSTANCELIMIT_LIST_DESC },
{ key = "announce", name = L.INSTANCELIMIT_ANNOUNCE, description = L.INSTANCELIMIT_ANNOUNCE_DESC },
}
module.internal = {}
local internal = module.internal
-- WoW Forever: 5 instances an hour per account (hotfix of 20 November 2026; it was 10).
local PER_HOUR, HOUR = 5, 3600
internal.PER_HOUR = PER_HOUR

local function now()
local get = _G.GetServerTime
return get and get() or time()
end
internal.now = now
local function me()
local name = _G.UnitName("player")
return ns.IsText(name, true) and name or "?"
end
internal.me = me

-- Runs: { t = entered, left = left (nil while inside), name, char, copy = the dungeon copy's id,
-- reset = true once the game said it was reset }. "current" is the run you're in.
local current, visit
local function runs()
return module.db.runs
end
-- When a run's hour started counting: when you left it, else when you entered.
local function since(run)
return run.left or run.t
end
-- Forget runs that no longer count.
local function prune(t)
local list = runs()
for i = #list, 1, -1 do
local run = list[i]
if run ~= current and t - since(run) >= HOUR then
table.remove(list, i)
end
end
end
-- How many count now, when the next one frees up, and the runs that count (newest first).
function internal.Count(t)
t = t or now()
prune(t)
local list, out, nextFree = runs(), {}, nil
for i = #list, 1, -1 do
local run = list[i]
out[#out + 1] = run
if run ~= current then
local free = since(run) + HOUR
nextFree = nextFree and min(nextFree, free) or free
end
end
return #out, nextFree and max(0, nextFree - t) or nil, out
end
local function lastOf(char, name)
local list = runs()
for i = #list, 1, -1 do
local run = list[i]
if run.char == char and (not name or run.name == name) then
return run, i
end
end
end

-- You're in a dungeon or raid: the same one as your last run there (until it's reset, or it's been
-- empty an hour) goes on, else it's a new one. The creatures' GUIDs confirm it later.
function internal.Entered(name, t, char)
t, char = t or now(), char or me()
local last = lastOf(char, name)
local new
if last and not last.reset and t - since(last) < HOUR then
visit = { reused = true, left = last.left }
last.left = nil
current = last
else
current = { t = t, name = name, char = char }
visit = {}
local list = runs()
list[#list + 1] = current
new = true
end
if new and module.db.announce then
local count, wait = internal.Count(t)
if count >= PER_HOUR - 1 then
ns.Print(format(L.INSTANCELIMIT_NEAR, count, PER_HOUR)
.. (count >= PER_HOUR and wait and " " .. format(L.INSTANCELIMIT_NEXT, internal.clock(wait)) or ""))
end
end
return new or false
end
function internal.Left(t)
if current then
current.left = t or now()
end
current, visit = nil, nil
end
-- A creature in here belongs to dungeon copy "copy".
function internal.Copy(copy, t)
if not current or not visit or visit.copy == copy then
return
end
-- Two sightings in a row agree before anything changes (a stray pet can carry another zone's id).
if visit.seen ~= copy then
visit.seen = copy
return
end
visit.copy = copy
t = t or now()
if not current.copy then
-- A new run in the same copy as an earlier one is that one going on (a reset the addon
-- thought it saw didn't happen, or the hour guess was wrong).
local list = runs()
for i = #list, 1, -1 do
local run = list[i]
if run ~= current and run.copy == copy then
for j = #list, 1, -1 do
if list[j] == current then
table.remove(list, j)
end
end
run.left, run.reset = nil, nil
current = run
return "merged"
end
end
current.copy = copy
return "set"
end
if current.copy ~= copy then
-- A different copy: the run we thought was going on had ended; this is a new one.
if visit.reused then
current.left = visit.left or t
end
local run = { t = t, name = current.name, char = current.char, copy = copy }
local list = runs()
list[#list + 1] = run
current = run
visit.reused = nil
return "new"
end
end
-- Reads the dungeon copy from a creature's GUID: Creature-0-server-map-copy-npc-spawn.
function internal.FromGuid(guid, map)
if not ns.IsText(guid, true) then
return
end
local parts = {}
for part in guid:gmatch("[^-]+") do
parts[#parts + 1] = part
end
local kind, guidMap, copy = parts[1], parts[4], parts[5]
if kind ~= "Creature" and kind ~= "Vehicle" then
return
end
copy, guidMap = tonumber(copy), tonumber(guidMap)
if copy and copy > 0 and (not map or guidMap == map) then
return copy
end
end
local function look(unit)
if not current or not visit or visit.copy or type(unit) ~= "string" then
return
end
if _G.UnitPlayerControlled and ns.IsTrueOrSecret(_G.UnitPlayerControlled(unit)) then
return
end
local map = select(8, _G.GetInstanceInfo())
local copy = internal.FromGuid(_G.UnitGUID(unit), ns.IsNumber(map) and map or nil)
if copy then
internal.Copy(copy)
end
end
function internal.WasReset(name, char)
local run = lastOf(char or me(), name)
if run and run ~= current then
run.reset = true
end
end

-- Time as m:ss (h:mm:ss over an hour).
function internal.clock(seconds)
seconds = max(0, floor(seconds + 0.5))
if seconds >= HOUR then
return format("%d:%02d:%02d", floor(seconds / HOUR), floor(seconds / 60) % 60, seconds % 60)
end
return format("%d:%02d", floor(seconds / 60), seconds % 60)
end
-- The panel's lines: the count, then the runs that count with when each frees up.
function internal.Lines(t)
t = t or now()
local count, wait, list = internal.Count(t)
if count == 0 and module.db.hideEmpty then
return {}
end
local color = count >= PER_HOUR and "|cffff4040" or count == PER_HOUR - 1 and "|cffffd200" or "|cff40ff40"
local out = { format(L.INSTANCELIMIT_COUNT, color, count, PER_HOUR)
.. (wait and "  |cff9d9d9d" .. format(L.INSTANCELIMIT_NEXT, internal.clock(wait)) .. "|r" or "") }
if module.db.list then
local chars = {}
for _, run in ipairs(list) do
chars[run.char or "?"] = true
end
local several = next(chars) and next(chars, next(chars)) ~= nil
for _, run in ipairs(list) do
local right = run == current and "|cff40ff40" .. L.INSTANCELIMIT_INSIDE .. "|r"
or internal.clock(since(run) + HOUR - t)
out[#out + 1] = "|cffffd200" .. (run.name or "?") .. "|r"
.. (several and "  |cff9d9d9d" .. (run.char or "?") .. "|r" or "") .. "  " .. right
end
end
return out
end

local frame, lines = nil, {}
local function draw()
if not frame then
return
end
local out = internal.Lines()
local width = 0
for i, text in ipairs(out) do
local line = lines[i]
if not line then
line = frame.content:CreateFontString(nil, "OVERLAY", i == 1 and "GameFontHighlight" or "GameFontHighlightSmall")
line:SetPoint("TOPLEFT", 6, i == 1 and -6 or -8 - (i - 1) * 14)
line:SetJustifyH("LEFT")
line:SetWordWrap(false)
lines[i] = line
end
line:SetText(text)
line:Show()
width = max(width, line:GetStringWidth() or 0)
end
for i = #out + 1, #lines do
lines[i]:Hide()
end
-- room on the right for the close button
frame:SetSize(max(110, ceil(width) + 30), max(24, 14 + (#out > 0 and 16 + (#out - 1) * 14 or 0)))
local shown = #out > 0 and module.db.panel and true or false
frame.box:SetShown(shown)
frame.content:SetShown(shown)
end
internal.draw = draw
local function layout()
if not frame or InCombatLockdown() then
return
end
frame:SetScale(module.db.scale / 100)
ns.EditMode.Place(frame, module.db.x, module.db.y)
end
local function build()
frame = CreateFrame("Frame", "MyForeverSuiteInstanceLimit", UIParent)
frame:SetSize(160, 24)
frame:SetFrameStrata("MEDIUM")
frame.box = ns.Frames.StyledBox(frame)
frame.box:SetAllPoints()
ns.Frames.StyleBox(frame.box, true, 70)
frame.content = CreateFrame("Frame", nil, frame.box)
frame.content:SetFrameLevel(frame.box:GetFrameLevel() + 10)
frame.content:SetAllPoints(frame)
-- Closing turns the panel off (the chat warning goes on); the "Show Panel" option brings it back.
frame.close = CreateFrame("Button", nil, frame.content, "UIPanelCloseButton")
frame.close:SetSize(20, 20)
frame.close:SetPoint("TOPRIGHT", 1, 1)
frame.close:SetScript("OnClick", function()
ns.SetOption("InstanceLimit", "panel", false)
module:Print(L.INSTANCELIMIT_CLOSED)
draw()
end)
-- The countdowns tick once a second; nothing runs while no instance counts.
frame:SetScript("OnUpdate", ns.Frames.Throttled(1, function()
if #runs() > 0 then
draw()
end
end))
end

local function zoneChanged()
local inside, kind = _G.IsInInstance()
if ns.IsTrue(inside) and (kind == "party" or kind == "raid") then
local name = _G.GetInstanceInfo()
if ns.IsText(name, true) and not (current and current.name == name) then
if current then
internal.Left()
end
internal.Entered(name)
end
elseif current then
internal.Left()
end
draw()
end
local resetPattern
local function onSystem(_, text)
if not ns.IsText(text, true) or type(_G.INSTANCE_RESET_SUCCESS) ~= "string" then
return
end
resetPattern = resetPattern or ("^" .. ns.Text.FormatPattern(_G.INSTANCE_RESET_SUCCESS, true) .. "$")
local name = text:match(resetPattern)
if name then
internal.WasReset(name)
draw()
end
end
function module:OnEnable()
self:On("PLAYER_ENTERING_WORLD", zoneChanged)
self:On("ZONE_CHANGED_NEW_AREA", zoneChanged)
self:On("CHAT_MSG_SYSTEM", onSystem)
self:On("PLAYER_TARGET_CHANGED", function() look("target") end)
self:On("UPDATE_MOUSEOVER_UNIT", function() look("mouseover") end)
self:On("NAME_PLATE_UNIT_ADDED", function(_, unit) look(unit) end)
-- Logging out inside: the hour starts now (coming back to the same copy picks it up again).
self:On("PLAYER_LOGOUT", function() internal.Left() end)
ns.AfterCombat(function()
if not module.enabled then
return
end
if not frame then
build()
end
layout()
frame:Show()
ns.EditMode.RegisterModule(module, frame, L.INSTANCELIMIT_TITLE, layout)
zoneChanged()
end)
end
function module:OnDisable()
ns.AfterCombat(function()
if frame and not module.enabled then
frame:Hide()
ns.EditMode.Unregister(frame)
end
end)
end
function module:OnOptionChanged()
draw()
end
