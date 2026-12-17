local _, ns = ...
local floor, format, ipairs, type = math.floor, string.format, ipairs, type
local CreateFrame, GetTime, time = CreateFrame, GetTime, time
local L = ns.L
local Taxi = ns.Taxi
local module = ns.NewModule("FlightTimes", L.FLIGHTTIMES_DESC, {
enabled = false,
tooltip = true,
bar = true,
chat = true,
scale = 100,
x = 0,
y = -160,
times = {},
flight = {},
})
module.title = L.FLIGHTTIMES_TITLE
module.category = "map"
module.added = "1.12.0"
module.perCharacter = { flight = true }
module.options = {
{ key = "tooltip", name = L.FLIGHTTIMES_TOOLTIP, description = L.FLIGHTTIMES_TOOLTIP_DESC },
{ key = "bar", name = L.FLIGHTTIMES_BAR, description = L.FLIGHTTIMES_BAR_DESC },
ns.ChatOption(L.FLIGHTTIMES_CHAT_DESC),
}
local SHORTEST = 5
local function clock(seconds)
seconds = floor(seconds + 0.5)
return format("%d:%02d", floor(seconds / 60), seconds % 60)
end
module.clock = clock
local function routeKey(from, to)
return from .. ">" .. to
end
-- Taxi map nodes ------------------------------------------------------------------
local function taxiNodes()
local map = GetTaxiMapID and GetTaxiMapID()
if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and ns.IsNumber(map)) then
return {}
end
return C_TaxiMap.GetAllTaxiNodes(map) or {}
end
local CURRENT = Enum and Enum.FlightPathState and Enum.FlightPathState.Current or 0
local function nodeBySlot(nodes, slot)
for _, node in ipairs(nodes) do
if node.slotIndex == slot then
return node
end
end
end
local function currentNode(nodes)
for _, node in ipairs(nodes) do
if node.state == CURRENT then
return node
end
end
end
-- The nodes a flight to slot passes through, from here to there.
local function hops(nodes, slot)
local list = {}
local routes = GetNumRoutes and GetNumRoutes(slot)
if ns.IsNumber(routes) and routes > 0 and TaxiGetNodeSlot then
for route = 1, routes do
local node = nodeBySlot(nodes, TaxiGetNodeSlot(slot, route, true))
if not node then
return nil
end
list[#list + 1] = node.nodeID
end
local last = nodeBySlot(nodes, TaxiGetNodeSlot(slot, routes, false))
if not last then
return nil
end
list[#list + 1] = last.nodeID
return list
end
local here, there = currentNode(nodes), nodeBySlot(nodes, slot)
if here and there then
return { here.nodeID, there.nodeID }
end
end
-- Provider ------------------------------------------------------------------------
local pending, current, last
local provider = {}
function provider.Time(from, to)
local seconds = module.db.times[routeKey(from, to)]
return type(seconds) == "number" and seconds or nil
end
function provider.Current()
if not current then
return nil
end
local copy = {}
for k, v in pairs(current) do
copy[k] = v
end
copy.elapsed = GetTime() - current.started
return copy
end
function provider.Last()
return last
end
function provider.AllTimes()
return module.db.times
end
module.provider = provider
-- Estimate for a flight to slot: the learned time of the direct route, else the
-- one worked out from the route's length.
local function forSlot(slot)
local nodes = taxiNodes()
local route = hops(nodes, slot)
if not route or #route < 2 then
return nil
end
local from, to = route[1], route[#route]
local known = provider.Time(from, to)
local estimate = Taxi.FlightEstimate(route)
return from, to, known, estimate
end
module.forSlot = forSlot
-- Progress bar ---------------------------------------------------------------------
local bar
local function newBar()
local f = CreateFrame("Frame", nil, UIParent)
f:SetSize(220, 18)
f:SetFrameStrata("MEDIUM")
f.inner = CreateFrame("StatusBar", nil, f)
f.inner:SetAllPoints()
f.inner:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
f.inner:SetStatusBarColor(0.25, 0.6, 1)
f.inner:SetMinMaxValues(0, 1)
local back = f.inner:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints()
back:SetColorTexture(0, 0, 0, 0.55)
f.text = f.inner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f.text:SetPoint("CENTER")
f:Hide()
f:SetScript("OnUpdate", function(self, elapsed)
self.wait = (self.wait or 0) - elapsed
if self.wait > 0 then
return
end
self.wait = 0.2
local flight = provider.Current()
if not flight then
if not ns.EditMode.IsActive() then
self:Hide()
end
return
end
local total = flight.total or flight.estimate
if total and total > 0 then
local left = total - flight.elapsed
self.inner:SetValue(flight.elapsed / total)
self.text:SetText(format(flight.total and L.FLIGHTTIMES_LEFT or L.FLIGHTTIMES_LEFT_ESTIMATE,
clock(left > 0 and left or 0)))
else
self.inner:SetValue(1)
self.text:SetText(format(L.FLIGHTTIMES_ELAPSED, clock(flight.elapsed)))
end
end)
return f
end
local function place()
if not bar then
return
end
bar:SetScale((module.db.scale or 100) / 100)
bar:ClearAllPoints()
bar:SetPoint("CENTER", UIParent, "CENTER", module.db.x or 0, module.db.y or -160)
end
local function sample(active)
if not bar then
return
end
if active then
bar.inner:SetValue(0.4)
bar.text:SetText(format(L.FLIGHTTIMES_LEFT, clock(83)))
bar:Show()
elseif not current then
bar:Hide()
end
end
local function showBar()
if module.db.bar and bar then
bar.wait = 0
bar:Show()
end
end
-- Flights ---------------------------------------------------------------------------
local function begin(info, startedAt)
current = info
current.started = startedAt or GetTime()
local saved = module.db.flight
saved.from, saved.to, saved.total, saved.estimate = info.from, info.to, info.total, info.estimate
saved.at = time() - (GetTime() - current.started)
ns.Providers.Changed("flights")
showBar()
end
local function land()
local flight = current
current = nil
local saved = module.db.flight
wipe(saved)
if not flight then
return
end
local seconds = floor(GetTime() - flight.started + 0.5)
if seconds >= SHORTEST and not flight.resumed then
module.db.times[routeKey(flight.from, flight.to)] = seconds
last = { from = flight.from, to = flight.to, seconds = seconds }
if flight.total == nil then
module:Print(format(L.FLIGHTTIMES_LEARNED, clock(seconds)))
end
end
ns.Providers.Changed("flights")
end
module.land = land
local watch
local function stopWatch()
if watch then
watch:Cancel()
watch = nil
end
end
local function check()
local flying = ns.IsTrue(UnitOnTaxi("player"))
if pending and flying then
local info = pending
pending = nil
begin(info)
elseif current and not flying then
stopWatch()
land()
elseif pending and GetTime() - pending.asked > 8 then
pending = nil
stopWatch()
end
end
module.check = check
local function startWatch()
stopWatch()
watch = C_Timer.NewTicker(0.5, function()
ns.Call(check)
end)
end
local function onTakeTaxi(slot)
local from, to, known, estimate = forSlot(slot)
if not from then
return
end
pending = { from = from, to = to, total = known, estimate = estimate, asked = GetTime() }
startWatch()
end
module.onTakeTaxi = onTakeTaxi
local function resume()
local saved = module.db.flight
if current or not (saved.from and saved.to) then
return
end
if not ns.IsTrue(UnitOnTaxi("player")) then
wipe(saved)
return
end
local elapsed = Taxi.ResumeElapsed(saved.at, saved.total or saved.estimate, time())
if not elapsed then
wipe(saved)
return
end
begin({ from = saved.from, to = saved.to, total = saved.total, estimate = saved.estimate, resumed = true },
GetTime() - elapsed)
startWatch()
end
-- Tooltips --------------------------------------------------------------------------
local function addLine(tooltip, slot)
if not module.db.tooltip or not ns.IsNumber(slot) then
return
end
local _, _, known, estimate = forSlot(slot)
if known then
tooltip:AddLine(format(L.FLIGHTTIMES_TIME, clock(known)), 1, 1, 1)
elseif estimate then
tooltip:AddLine(format(L.FLIGHTTIMES_ESTIMATE, clock(estimate)), 0.8, 0.8, 0.8)
else
return
end
tooltip:Show()
end
local function onNodeEnter(button)
if button and button.GetID then
addLine(GameTooltip, button:GetID())
end
end
local function onPinEnter(pin)
local data = pin and pin.taxiNodeData
if data and data.state ~= CURRENT then
addLine(GameTooltip, data.slotIndex)
end
end
function module:OnEnable()
bar = bar or newBar()
place()
ns.EditMode.RegisterModule(self, bar, L.FLIGHTTIMES_TITLE, place, sample)
self:Hook("TakeTaxiNode", onTakeTaxi)
self:Hook("TaxiNodeOnButtonEnter", onNodeEnter)
if FlightMap_FlightPointPinMixin then
self:Hook(FlightMap_FlightPointPinMixin, "OnMouseEnter", onPinEnter)
end
self:On("PLAYER_CONTROL_GAINED", check)
self:On("PLAYER_CONTROL_LOST", check)
self:On("PLAYER_ENTERING_WORLD", resume)
ns.Providers.Set("flights", provider)
resume()
end
function module:OnDisable()
stopWatch()
pending, current = nil, nil
if bar then
ns.EditMode.Unregister(bar)
bar:Hide()
end
if ns.Providers.Get("flights") == provider then
ns.Providers.Set("flights", nil)
end
end
function module:OnOptionChanged(key)
if key == "bar" and bar then
if self.db.bar and current then
showBar()
elseif not self.db.bar then
bar:Hide()
end
end
end
