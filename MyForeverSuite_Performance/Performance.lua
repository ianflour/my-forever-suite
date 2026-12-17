local _, ns = ...
local format, floor, sort, max, concat, ipairs = string.format, math.floor, table.sort, math.max, table.concat, ipairs
local CreateFrame, UIParent, GetTime = CreateFrame, UIParent, GetTime
local GetFramerate, GetNetStats = GetFramerate, GetNetStats
local L = ns.L
-- A small movable box with your framerate and latency. The latency shown is the median of
-- your home and world latency readings over the last minute (or the time you choose), so a
-- single spike doesn't make it jump.
local module = ns.NewModule("Performance", L.PERFORMANCE_DESC, {
enabled = false,
fps = true,
latency = true,
window = 60,
colors = true,
box = true,
x = 0,
y = -300,
scale = 100,
})
module.title = L.PERFORMANCE_TITLE
module.category = "interface"
module.added = "1.12.0"
module.options = {
{ key = "fps", name = L.PERFORMANCE_FPS, description = L.PERFORMANCE_FPS_DESC },
{ key = "latency", name = L.PERFORMANCE_LATENCY, description = L.PERFORMANCE_LATENCY_DESC },
{
key = "window", name = L.PERFORMANCE_WINDOW, description = L.PERFORMANCE_WINDOW_DESC, requires = "latency",
min = 30, max = 300, step = 30, format = function(value) return ns.Text.Seconds(value) end,
},
{ key = "colors", name = L.PERFORMANCE_COLORS, description = L.PERFORMANCE_COLORS_DESC },
{ key = "box", name = L.PERFORMANCE_BOX, description = L.PERFORMANCE_BOX_DESC },
}
local SAMPLE_EVERY = 5
local samples = {} -- { time, home, world }
local lastSample
local function number(value)
return ns.IsNumber(value) and value or nil
end
-- The median of a list of numbers (the mean of the middle two for an even count).
local function median(list)
local n = #list
if n == 0 then
return nil
end
local sorted = {}
for i = 1, n do
sorted[i] = list[i]
end
sort(sorted)
local mid = floor(n / 2)
if n % 2 == 1 then
return sorted[mid + 1]
end
return (sorted[mid] + sorted[mid + 1]) / 2
end
module.Median = median
local function netStats()
if not GetNetStats then
return
end
local down, up, home, world = GetNetStats()
return number(down), number(up), number(home), number(world)
end
-- The suite itself: modules loaded now, the ones waiting for their place (a merchant, a
-- battleground...), and the memory of what's loaded (not counted in combat: it takes a moment).
function module.SuiteLines(tooltip)
local P = ns.Packs
local loaded, total = P.Loaded()
local names = {}
for name in pairs(P.Waiting()) do
local m = ns.modules[name]
names[#names + 1] = m and m.title or name
end
table.sort(names)
tooltip:AddLine(" ")
tooltip:AddDoubleLine(L.PERFORMANCE_TIP_SUITE, format(L.PERFORMANCE_TIP_LOADED, loaded, total), 1, 0.82, 0, 1, 1, 1)
if #names > 0 then
tooltip:AddLine(format(L.PERFORMANCE_TIP_WAITING, table.concat(names, ", ")), 0.6, 0.6, 0.6, true)
end
local C = _G.C_AddOns
local update = _G.UpdateAddOnMemoryUsage
local usage = (C and C.GetAddOnMemoryUsage) or _G.GetAddOnMemoryUsage
if update and usage and C and C.GetNumAddOns and not InCombatLockdown() then
update()
local kb = 0
for i = 1, C.GetNumAddOns() do
local name = C.GetAddOnInfo(i)
if type(name) == "string" and name:find("^MyForeverSuite") and C.IsAddOnLoaded(i) then
local n = usage(i)
kb = kb + (ns.IsNumber(n) and n or 0)
end
end
tooltip:AddDoubleLine(L.PERFORMANCE_TIP_MEMORY, format("%.1f MB", kb / 1024), 1, 1, 1, 1, 1, 1)
end
end
-- Keeps the readings of the last `window` seconds. A zero reading (no data yet) is skipped.
local function prune(now)
local oldest = now - module.db.window
local keep = 1
for i = 1, #samples do
if samples[i][1] >= oldest then
samples[keep] = samples[i]
keep = keep + 1
end
end
for i = #samples, keep, -1 do
samples[i] = nil
end
end
local function addSample(now, home, world)
samples[#samples + 1] = { now, home, world }
prune(now)
end
module.AddSample = addSample
-- The median of every home and world reading kept, and the newest of each.
local function latency()
local values, home, world = {}, nil, nil
for _, sample in ipairs(samples) do
if sample[2] and sample[2] > 0 then
values[#values + 1] = sample[2]
home = sample[2]
end
if sample[3] and sample[3] > 0 then
values[#values + 1] = sample[3]
world = sample[3]
end
end
return median(values), home, world
end
module.Latency = latency
function module.Reset()
for i = #samples, 1, -1 do
samples[i] = nil
end
lastSample = nil
end
local GREEN, YELLOW, RED = "|cff40ff40", "|cffffd200", "|cffff4040"
local function fpsColor(fps)
return fps >= 60 and GREEN or fps >= 30 and YELLOW or RED
end
local function msColor(ms)
return ms < 100 and GREEN or ms < 250 and YELLOW or RED
end
local function paint(color, text)
return module.db.colors and color .. text .. "|r" or text
end
-- The line shown, from a framerate and a latency (either may be nil).
local function line(fps, ms)
local parts = {}
if module.db.fps and fps then
local shown = floor(fps + 0.5)
parts[#parts + 1] = paint(fpsColor(shown), format(L.PERFORMANCE_FPS_TEXT, shown))
end
if module.db.latency then
parts[#parts + 1] = ms and paint(msColor(floor(ms + 0.5)), format(L.PERFORMANCE_MS_TEXT, floor(ms + 0.5)))
or format(L.PERFORMANCE_MS_TEXT, "-")
end
return concat(parts, "  ")
end
module.Line = line
local frame
local sampling = false
local function resize()
local scale = module.db.scale / 100
local text = frame.text:GetStringWidth()
local width = max(type(text) == "number" and text or 0, 20) + 16
frame.inner:SetScale(scale)
frame:SetSize(width * scale, 22 * scale)
end
local function update()
if not frame then
return
end
local now = GetTime()
if not lastSample or now - lastSample >= SAMPLE_EVERY then
lastSample = now
local _, _, home, world = netStats()
if home or world then
addSample(now, home, world)
end
end
local fps = sampling and 60 or number(GetFramerate and GetFramerate())
local ms = sampling and 42 or (latency())
frame.text:SetText(line(fps, ms))
frame.box:SetShown(module.db.box or ns.EditMode.IsActive())
resize()
end
local function tooltip(self)
GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
GameTooltip:SetText(L.PERFORMANCE_TITLE)
local fps = number(GetFramerate and GetFramerate())
if fps then
GameTooltip:AddDoubleLine(L.PERFORMANCE_TIP_FPS, format("%.1f", fps), 1, 1, 1, 1, 1, 1)
end
local mid, home, world = latency()
local down, up = netStats()
local function ms(value)
return value and format(L.PERFORMANCE_MS_TEXT, floor(value + 0.5)) or "-"
end
GameTooltip:AddDoubleLine(format(L.PERFORMANCE_TIP_MEDIAN, ns.Text.Seconds(module.db.window)), ms(mid),
1, 0.82, 0, 1, 1, 1)
GameTooltip:AddDoubleLine(L.PERFORMANCE_TIP_HOME, ms(home), 1, 1, 1, 1, 1, 1)
GameTooltip:AddDoubleLine(L.PERFORMANCE_TIP_WORLD, ms(world), 1, 1, 1, 1, 1, 1)
if down and up then
GameTooltip:AddDoubleLine(L.PERFORMANCE_TIP_BANDWIDTH, format(L.PERFORMANCE_KBS, down, up), 1, 1, 1, 1, 1, 1)
end
module.SuiteLines(GameTooltip)
GameTooltip:AddLine(L.PERFORMANCE_TIP_NOTE, 0.6, 0.6, 0.6, true)
GameTooltip:Show()
end
local function newFrame()
local f = CreateFrame("Frame", nil, UIParent)
f:SetSize(110, 22)
f:SetFrameStrata("MEDIUM")
f:SetClampedToScreen(true)
f:EnableMouse(true)
f.inner = CreateFrame("Frame", nil, f)
f.inner:SetAllPoints()
f.box = ns.Frames.StyledBox(f.inner)
f.box:SetAllPoints()
ns.Frames.StyleBox(f.box, true, 80)
f.text = f.inner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.text:SetPoint("CENTER")
f:SetScript("OnEnter", tooltip)
f:SetScript("OnLeave", function() GameTooltip:Hide() end)
f:Hide()
return f
end
local ticker = ns.Frames.Watcher(module, 1, update)
local function place()
frame:ClearAllPoints()
frame:SetPoint("CENTER", UIParent, "CENTER", module.db.x or 0, module.db.y or -300)
update()
end
local function sample(active)
sampling = active and true or false
update()
end
function module:OnEnable()
frame = frame or newFrame()
module.Reset()
place()
frame:Show()
ticker:Show()
ns.EditMode.RegisterModule(self, frame, L.PERFORMANCE_TITLE, place, sample)
end
function module:OnDisable()
ticker:Hide()
if frame then
ns.EditMode.Unregister(frame)
frame:Hide()
end
end
function module:OnOptionChanged(key)
if key == "window" then
prune(GetTime())
end
if frame then
update()
end
end
