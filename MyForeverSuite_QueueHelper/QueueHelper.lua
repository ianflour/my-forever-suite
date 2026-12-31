local _, ns = ...
local _G, ipairs, next, type, format, floor, max, time = _G, ipairs, next, type, string.format, math.floor, math.max, time
local ceil = math.ceil
local CreateFrame, UIParent, InCombatLockdown = CreateFrame, UIParent, InCombatLockdown
local L = ns.L
-- Battleground queues: how long you've waited, what the game expects and what your own last
-- waits for that battleground took; when one is ready, a sound (even with game sounds off) and
-- the game's icon flashing in the taskbar, then a countdown until the invite runs out, with a
-- second sound shortly before it does. Entering is left to you: the game doesn't let addons
-- press Enter Battle.
local module = ns.NewModule("QueueHelper", L.QUEUEHELPER_DESC, {
enabled = false,
sound = true,
flash = true,
warn = 20,
show = true,
waits = {},
x = 0,
y = 260,
scale = 100,
})
module.title = L.QUEUEHELPER_TITLE
module.category = "units"
module.added = "1.29.0"
module.options = {
{ key = "show", name = L.QUEUEHELPER_SHOW, description = L.QUEUEHELPER_SHOW_DESC },
{ key = "sound", name = L.QUEUEHELPER_SOUND, description = L.QUEUEHELPER_SOUND_DESC },
{ key = "flash", name = L.QUEUEHELPER_FLASH, description = L.QUEUEHELPER_FLASH_DESC },
{ key = "warn", name = L.QUEUEHELPER_WARN, description = L.QUEUEHELPER_WARN_DESC, min = 0, max = 60, step = 5,
format = "%d s" },
}
module.internal = {}
local internal = module.internal
-- How many of your own waits per battleground are remembered.
local KEEP = 10
local READY_SOUND = 8459 -- the game's "through the queue" sound
local WARN_SOUND = 8960 -- a raid warning

local function clock(seconds)
seconds = max(0, floor(seconds + 0.5))
if seconds >= 3600 then
return format("%d:%02d:%02d", floor(seconds / 3600), floor(seconds / 60) % 60, seconds % 60)
end
return format("%d:%02d", floor(seconds / 60), seconds % 60)
end
internal.clock = clock
-- Your usual wait for a battleground: the median of your last waits there.
function internal.Usual(name)
local list = module.db.waits[name]
if type(list) ~= "table" or #list == 0 then
return nil
end
local sorted = {}
for i, v in ipairs(list) do
sorted[i] = v
end
table.sort(sorted)
local mid = floor((#sorted + 1) / 2)
if #sorted % 2 == 0 then
return (sorted[mid] + sorted[mid + 1]) / 2
end
return sorted[mid]
end
function internal.Remember(name, seconds)
if not (ns.IsText(name, true) and ns.IsNumber(seconds) and seconds > 0) then
return
end
local list = module.db.waits[name] or {}
module.db.waits[name] = list
list[#list + 1] = floor(seconds + 0.5)
while #list > KEEP do
table.remove(list, 1)
end
end

-- Queues by slot: { name, status, since, readyAt, warned }.
local queues = {}
internal.queues = queues
local function sound(id)
if module.db.sound and _G.PlaySound then
pcall(_G.PlaySound, id, "Master")
end
end
local function ready(q)
sound(READY_SOUND)
if module.db.flash and _G.FlashClientIcon then
pcall(_G.FlashClientIcon)
end
end
-- Reads every queue slot and reacts to changes.
function internal.Scan()
local count = _G.GetMaxBattlefieldID and _G.GetMaxBattlefieldID() or 3
if not ns.IsNumber(count) then
count = 3
end
local t = time()
for i = 1, count do
local ok, status, name = pcall(_G.GetBattlefieldStatus, i)
if not ok or not ns.IsText(status) then
status = "none"
end
local q = queues[i]
if status == "queued" then
if not q or q.status ~= "queued" or q.name ~= name then
local okW, waited = pcall(_G.GetBattlefieldTimeWaited, i)
waited = okW and ns.IsNumber(waited) and waited / 1000 or 0
q = { name = name, status = "queued", since = t - waited }
queues[i] = q
end
elseif status == "confirm" then
if not q or q.status ~= "confirm" then
local was = q
q = { name = name, status = "confirm", readyAt = t }
queues[i] = q
if was and was.status == "queued" and was.name == name and was.since then
internal.Remember(name, t - was.since)
end
ready(q)
end
else
queues[i] = nil
end
end
end
-- The lines to show.
function internal.Lines()
local out, t = {}, time()
local count = _G.GetMaxBattlefieldID and _G.GetMaxBattlefieldID() or 3
if not ns.IsNumber(count) then
count = 3
end
for i = 1, count do
local q = queues[i]
if q and q.status == "queued" then
local parts = { format(L.QUEUEHELPER_WAITED, clock(t - q.since)) }
local okE, estimate = pcall(_G.GetBattlefieldEstimatedWaitTime, i)
if okE and ns.IsNumber(estimate) and estimate > 0 then
parts[#parts + 1] = format(L.QUEUEHELPER_ESTIMATE, clock(estimate / 1000))
end
local usual = internal.Usual(q.name)
if usual then
parts[#parts + 1] = format(L.QUEUEHELPER_USUAL, clock(usual))
end
out[#out + 1] = format("|cffffd200%s|r  %s", q.name or "?", table.concat(parts, " · "))
elseif q and q.status == "confirm" then
local okX, left = pcall(_G.GetBattlefieldPortExpiration, i)
left = okX and ns.IsNumber(left) and left or nil
-- Seconds; some clients give milliseconds.
if left and left > 300 then
left = left / 1000
end
if left and left > 0 then
local warn = module.db.warn or 0
if warn > 0 and left <= warn and not q.warned then
q.warned = true
sound(WARN_SOUND)
end
local color = left <= max(warn, 10) and "|cffff4040" or "|cff40ff40"
out[#out + 1] = format(L.QUEUEHELPER_READY, q.name or "?", color, clock(left))
else
out[#out + 1] = format(L.QUEUEHELPER_READY_NOW, q.name or "?")
end
end
end
return out
end

local frame, lines = nil, {}
local function draw()
if not frame then
return
end
local out = module.db.show and internal.Lines() or {}
local width = 0
for i, text in ipairs(out) do
local line = lines[i]
if not line then
line = frame.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
line:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 16)
line:SetJustifyH("LEFT")
lines[i] = line
end
line:SetText(text)
line:Show()
width = max(width, line:GetStringWidth() or 0)
end
for i = #out + 1, #lines do
lines[i]:Hide()
end
-- The box follows the longest line, so it never cuts text off or leaves empty space.
frame:SetSize(max(120, ceil(width) + 14), max(24, 12 + #out * 16))
frame.box:SetShown(#out > 0)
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
frame = CreateFrame("Frame", "MyForeverSuiteQueueHelper", UIParent)
frame:SetSize(360, 24)
frame:SetFrameStrata("MEDIUM")
frame.box = ns.Frames.StyledBox(frame)
frame.box:SetAllPoints()
ns.Frames.StyleBox(frame.box, true, 70)
-- inside the box, so the box's background never draws over it when the game re-levels the frame
frame.content = CreateFrame("Frame", nil, frame.box)
frame.content:SetFrameLevel(frame.box:GetFrameLevel() + 10)
frame.content:SetAllPoints(frame)
end
-- The clock only ticks while a queue is up; UPDATE_BATTLEFIELD_STATUS starts and stops it.
local tick = ns.Frames.Throttled(0.25, draw)
local function setTicking()
if frame then
frame:SetScript("OnUpdate", next(queues) ~= nil and tick or nil)
end
end
internal.setTicking = setTicking
local function onStatus()
internal.Scan()
setTicking()
draw()
end
function module:OnEnable()
self:On("UPDATE_BATTLEFIELD_STATUS", onStatus)
self:On("PLAYER_ENTERING_WORLD", onStatus)
ns.AfterCombat(function()
if not module.enabled then
return
end
if not frame then
build()
end
layout()
frame:Show()
ns.EditMode.RegisterModule(module, frame, L.QUEUEHELPER_TITLE, layout)
onStatus()
end)
end
function module:OnDisable()
ns.AfterCombat(function()
if frame and not module.enabled then
frame:SetScript("OnUpdate", nil)
frame:Hide()
ns.EditMode.Unregister(frame)
end
end)
end
function module:OnOptionChanged()
draw()
end
