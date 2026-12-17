local _, ns = ...
local pairs, next, setmetatable, C_NamePlate = pairs, next, setmetatable, C_NamePlate
local Nameplates = {}
ns.Nameplates = Nameplates
local users = {}
local frames = {}
local barUnits = setmetatable({}, { __mode = "k" })
local hookedBars = setmetatable({}, { __mode = "k" })
local SOURCES = {
OnAdded = ns.L.PROFILER_SOURCE_PLATE_ADDED,
OnRemoved = ns.L.PROFILER_SOURCE_PLATE_REMOVED,
OnCastBar = ns.L.PROFILER_SOURCE_PLATE_CAST,
}
local function dispatch(method, ...)
local profiler = ns.Profiler
local timed = profiler and profiler.recording
for owner, handlers in pairs(users) do
local fn = handlers[method]
if fn then
if timed then
profiler.CallFrom(owner, SOURCES[method] or method, ns.Call, fn, ...)
else
ns.Call(fn, ...)
end
end
end
end
-- With a nameplate addon running (ElvUI, EllesmereUI, Plater, Kui...), the game's own plate
-- is hidden: marks go on that addon's plate, or on the base plate, which is always placed.
-- Nameplate Colors stands for "the game's plates are replaced": every such addon locks it.
local function replaced()
local rivals = ns.Rivals
return rivals and rivals.Of and rivals.Of("NameplateColors") ~= nil or false
end
local function frameFor(unit)
local plate = C_NamePlate.GetNamePlateForUnit(unit)
if not plate then
return nil
end
if replaced() then
local own = plate.unitFrame or plate.kui
return type(own) == "table" and own.GetObjectType and own or plate
end
return plate.UnitFrame
end
local function onBarChanged(bar)
local unit = barUnits[bar]
if unit and frames[unit] then
dispatch("OnCastBar", unit)
end
end
local function barsIn(container)
local bars = { container:GetChildren() }
if #bars == 0 then
bars[1] = container
end
return bars
end
local function castBarsOf(frame)
local container = frame.CastBarsContainer
return container and barsIn(container) or nil
end
local function watchCastBars(unit, frame)
local bars = castBarsOf(frame)
if not bars then
return
end
for i = 1, #bars do
local bar = bars[i]
barUnits[bar] = unit
if not hookedBars[bar] then
hookedBars[bar] = true
bar:HookScript("OnShow", onBarChanged)
bar:HookScript("OnHide", onBarChanged)
end
end
end
local function unwatchCastBars(frame)
local bars = castBarsOf(frame)
if bars then
for i = 1, #bars do
barUnits[bars[i]] = nil
end
end
end
local function onEvent(event, unit)
if event == "NAME_PLATE_UNIT_ADDED" then
local frame = frameFor(unit)
frames[unit] = frame
if frame then
watchCastBars(unit, frame)
dispatch("OnAdded", unit, frame)
end
elseif event == "NAME_PLATE_UNIT_REMOVED" then
local frame = frames[unit]
frames[unit] = nil
if frame then
unwatchCastBars(frame)
dispatch("OnRemoved", unit, frame)
end
end
end
local EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED" }
local function scan()
for _, plate in pairs(C_NamePlate.GetNamePlates()) do
local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
local frame = unit and frameFor(unit)
if frame then
frames[unit] = frame
watchCastBars(unit, frame)
end
end
end
function Nameplates.Register(owner, handlers)
if users[owner] then
return
end
if not next(users) then
for _, event in pairs(EVENTS) do
ns.On(event, onEvent)
end
scan()
end
users[owner] = handlers
if handlers.OnAdded then
for unit, frame in pairs(frames) do
handlers.OnAdded(unit, frame)
end
end
end
function Nameplates.Unregister(owner)
local handlers = users[owner]
if not handlers then
return
end
users[owner] = nil
if handlers.OnRemoved then
for unit, frame in pairs(frames) do
handlers.OnRemoved(unit, frame)
end
end
if not next(users) then
for _, event in pairs(EVENTS) do
ns.Off(event, onEvent)
end
for _, frame in pairs(frames) do
unwatchCastBars(frame)
end
frames = {}
end
end
function Nameplates.ForEach(fn)
for unit, frame in pairs(frames) do
fn(unit, frame)
end
end
function Nameplates.FrameFor(unit)
return frames[unit]
end
function Nameplates.IsCastBarShown(castBar)
if not castBar then
return false
end
local bars = barsIn(castBar)
for i = 1, #bars do
local shown = bars[i]:IsVisible()
if ns.IsReadable(shown) and shown then
return true
end
end
return false
end
function Nameplates.Parts(frame)
local auras = frame.AurasFrame
return {
buffs = auras and auras.BuffListFrame,
classification = frame.ClassificationFrame,
elite = frame.classificationIndicator
or frame.ClassificationFrame and frame.ClassificationFrame.classificationIndicator,
name = frame.name or frame.Name,
container = frame.HealthBarsContainer or frame.healthBar,
level = frame.LevelFrame,
levelDiff = frame.PlayerLevelDiffFrame,
castBar = frame.CastBarsContainer,
raidTarget = frame.RaidTargetFrame,
}
end
