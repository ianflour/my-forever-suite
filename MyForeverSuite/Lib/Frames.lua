local _, ns = ...
local select, ipairs, tinsert, CreateFrame, C_Timer = select, ipairs, table.insert, CreateFrame, C_Timer
local pcall, UIParent, format = pcall, UIParent, string.format
local setmetatable, type, unpack, InCombatLockdown = setmetatable, type, unpack, InCombatLockdown
local pairs = pairs
local L = ns.L
local Frames = {}
ns.Frames = Frames
function Frames.HasAtlas(name)
return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) and true or false
end
function Frames.FirstAtlas(...)
for i = 1, select("#", ...) do
local name = select(i, ...)
if Frames.HasAtlas(name) then
return name
end
end
end
function Frames.HasTemplate(name)
return C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo(name) and true
or false
end
function Frames.TemplateBox(parent, template)
local hasTemplate = Frames.HasTemplate(template)
local box = CreateFrame("Frame", nil, parent, hasTemplate and template or "BackdropTemplate")
if not hasTemplate and box.SetBackdrop and BACKDROP_TOOLTIP_16_16_5555 then
box:SetBackdrop(BACKDROP_TOOLTIP_16_16_5555)
box:SetBackdropColor(0, 0, 0, 0.8)
end
box:ClearAllPoints()
return box
end
function Frames.TooltipBox(parent)
return Frames.TemplateBox(parent, "TooltipBackdropTemplate")
end
local boxColors = setmetatable({}, { __mode = "k" })
function Frames.StyledBox(parent)
local box = Frames.TemplateBox(parent, "TooltipBorderedFrameTemplate")
-- A child frame draws over its parent's own textures and texts: put the box a level below its
-- parent, so a window's title and lines made on the window itself stay on top, not dimmed.
if parent and parent ~= UIParent and parent.GetFrameLevel then
box:SetFrameLevel(math.max(0, parent:GetFrameLevel() - 1))
end
local r, g, b, br, bg, bb = 0, 0, 0, 1, 1, 1
if box.GetBackdropColor then
r, g, b = box:GetBackdropColor()
end
if box.GetBackdropBorderColor then
br, bg, bb = box:GetBackdropBorderColor()
end
boxColors[box] = { r or 0, g or 0, b or 0, br or 1, bg or 1, bb or 1 }
return box
end
function Frames.StyleBox(box, border, opacity)
local colors = boxColors[box]
if not colors then
return
end
if box.SetBackdropColor then
box:SetBackdropColor(colors[1], colors[2], colors[3], opacity / 100)
end
if box.SetBackdropBorderColor then
box:SetBackdropBorderColor(colors[4], colors[5], colors[6], border and 1 or 0)
end
end
local function withExtra(option, extra)
for key, value in pairs(extra or {}) do
option[key] = value
end
return option
end
function Frames.BorderOption(key, section, extra)
return withExtra({
key = key, name = L.FRAMES_BORDER, description = L.FRAMES_BORDER_DESC, section = section,
}, extra)
end
function Frames.BackgroundOption(key, section, extra)
return withExtra({
key = key, name = L.FRAMES_BACKGROUND, description = L.FRAMES_BACKGROUND_DESC,
section = section, min = 0, max = 100, step = 5, format = "%d%%",
}, extra)
end
function Frames.CloseOnEscape(frame)
local name = frame:GetName()
if not (name and UISpecialFrames) then
return
end
for _, special in ipairs(UISpecialFrames) do
if special == name then
return
end
end
tinsert(UISpecialFrames, name)
end
local function saveWindow(frame, opts)
if frame.SetUserPlaced then
frame:SetUserPlaced(false)
end
local layout = opts.layout and opts.layout()
if not layout then
return
end
local point, _, relativePoint, x, y = frame:GetPoint(1)
layout.point, layout.relativePoint, layout.x, layout.y = point, relativePoint, x, y
if opts.resize then
layout.width, layout.height = frame:GetWidth(), frame:GetHeight()
end
end
function Frames.WindowSize(saved, default, least, most)
if type(saved) ~= "number" then
return default
end
if least and saved < least then
return least
end
if most and saved > most then
return most
end
return saved
end
local function addResizeGrip(frame, opts)
local minWidth, minHeight, maxWidth, maxHeight = unpack(opts.resize)
frame:SetResizable(true)
if frame.SetResizeBounds then
frame:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
end
if not Frames.HasTemplate("PanelResizeButtonTemplate") then
return
end
local grip = CreateFrame("Button", nil, frame, "PanelResizeButtonTemplate")
grip:SetPoint("BOTTOMRIGHT", -2, 2)
grip:SetFrameLevel(frame:GetFrameLevel() + 10)
if grip.Init then
pcall(grip.Init, grip, frame, minWidth, minHeight, maxWidth, maxHeight)
end
grip:HookScript("OnMouseUp", function()
saveWindow(frame, opts)
end)
end
local function setUpWindow(frame, opts)
-- The layer the game's own big windows (map, bags) use, so a click brings either to the front.
frame:SetFrameStrata(opts.strata or "HIGH")
frame:SetToplevel(true)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:SetScript("OnMouseDown", frame.StartMoving)
frame:SetScript("OnMouseUp", function(self)
self:StopMovingOrSizing()
saveWindow(self, opts)
end)
Frames.CloseOnEscape(frame)
local layout = opts.layout and opts.layout() or {}
frame:ClearAllPoints()
if layout.point then
frame:SetPoint(layout.point, UIParent, layout.relativePoint or layout.point, layout.x or 0,
layout.y or 0)
else
frame:SetPoint("CENTER")
end
local bounds = opts.resize or {}
frame:SetSize(Frames.WindowSize(layout.width, opts.width, bounds[1], bounds[3]),
Frames.WindowSize(layout.height, opts.height, bounds[2], bounds[4]))
if opts.resize then
addResizeGrip(frame, opts)
end
end
function Frames.PortraitWindow(name, title, opts)
local ok, f = pcall(CreateFrame, "Frame", name, UIParent, "ButtonFrameTemplate")
if not (ok and f) then
f = CreateFrame("Frame", name, UIParent, "BasicFrameTemplateWithInset")
end
if f.SetPortraitToAsset then
pcall(f.SetPortraitToAsset, f, ns.icon)
end
local gray = ns.Colors.GRAY
title = format(ns.L.FRAMES_WINDOW_TITLE, ns.Colors.Code(gray[1], gray[2], gray[3]) .. ns.title
.. "|r", title)
if f.SetTitle then
f:SetTitle(title)
elseif f.TitleText then
f.TitleText:SetText(title)
end
setUpWindow(f, opts)
return f
end
function Frames.Inset(parent)
local ok, inset = pcall(CreateFrame, "Frame", nil, parent, "InsetFrameTemplate")
if ok and inset then
return inset
end
return CreateFrame("Frame", nil, parent)
end
function Frames.RowTexture(row, layer, atlas, r, g, b, a)
local texture = row:CreateTexture(nil, layer)
texture:SetAllPoints()
if Frames.HasAtlas(atlas) then
texture:SetAtlas(atlas)
else
texture:SetColorTexture(r, g, b, a)
end
return texture
end
function Frames.GetPoints(frame)
local points = {}
for i = 1, frame:GetNumPoints() do
points[i] = { frame:GetPoint(i) }
end
return points
end
function Frames.SetPoints(frame, points)
frame:ClearAllPoints()
for _, p in ipairs(points) do
frame:SetPoint(p[1], p[2], p[3], p[4], p[5])
end
end
-- A window with a read-only text box to copy from: window:SetText(text) shows and selects it.
function Frames.CopyWindow(name, title, opts)
opts = opts or {}
local f = Frames.PortraitWindow(name, title, {
width = opts.width or 640, height = opts.height or 480, resize = { 420, 260, 1600, 1200 }, strata = "DIALOG",
layout = opts.layout,
})
if f.Inset then
f.Inset:Hide()
end
local inset = Frames.Inset(f)
inset:SetPoint("TOPLEFT", 4, -60)
inset:SetPoint("BOTTOMRIGHT", -6, 30)
local scroll = CreateFrame("ScrollFrame", nil, inset, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 8, -6)
scroll:SetPoint("BOTTOMRIGHT", -28, 6)
local box = CreateFrame("EditBox", nil, scroll)
box:SetMultiLine(true)
box:SetAutoFocus(false)
box:SetFontObject(opts.font or ChatFontNormal)
box:SetWidth(560)
box:SetScript("OnEscapePressed", function(self)
self:ClearFocus()
f:Hide()
end)
box:SetScript("OnTextChanged", function(self, user)
if user then
self:SetText(self.shown or "")
self:HighlightText()
end
end)
box:SetScript("OnEditFocusGained", function(self)
self:HighlightText()
end)
scroll:SetScrollChild(box)
scroll:SetScript("OnSizeChanged", function(_, width)
box:SetWidth(width)
end)
local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint:SetPoint("BOTTOMLEFT", 12, 10)
hint:SetText(ns.L.FRAMES_COPY_HINT)
f.box, f.hint = box, hint
function f:SetText(text)
box.shown = text or ""
box:SetText(box.shown)
box:SetCursorPosition(0)
self:Show()
box:SetFocus()
box:HighlightText()
end
return f
end
function Frames.Button(parent, text, width, onClick)
local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
button:SetSize(width, 22)
if text then
button:SetText(text)
end
if onClick then
button:SetScript("OnClick", function() onClick() end)
end
return button
end
function Frames.InfoMessage(text)
if not (text and UIErrorsFrame) then
return
end
local color = YELLOW_FONT_COLOR
UIErrorsFrame:AddMessage(text, color.r, color.g, color.b)
end
function Frames.ErrorMessage(text)
if not (text and UIErrorsFrame) then
return
end
if UIErrorsFrame.AddExternalErrorMessage then
UIErrorsFrame:AddExternalErrorMessage(text)
else
UIErrorsFrame:AddMessage(text, 1, 0.1, 0.1)
end
end
local function own(module, timer)
if module then
local timers = module.timers
if not timers then
timers = {}
module.timers = timers
end
timers[#timers + 1] = timer
end
end
function Frames.Coalesce(fn, delay, module)
if module then
fn = ns.Profiler.Wrap(module, fn, ns.Profiler.SOURCE_DELAYED)
end
local timer
local function run()
timer = nil
if module and not module.enabled then
return
end
fn()
end
local function queue()
if not timer then
timer = C_Timer.NewTimer(delay or 0, run)
end
end
local function cancel()
if timer then
timer:Cancel()
timer = nil
end
end
own(module, { Cancel = cancel })
return queue, cancel
end
function Frames.Throttled(interval, fn)
local elapsed = 0
return function(frame, delta)
elapsed = elapsed + delta
if elapsed >= interval then
elapsed = 0
fn(frame)
end
end
end
function Frames.Watcher(module, interval, fn)
local frame = CreateFrame("Frame", nil, UIParent)
frame:Hide()
frame:SetScript("OnUpdate", Frames.Throttled(interval, ns.Profiler.Wrap(module, fn)))
return frame
end
function Frames.PlayerActivity()
if InCombatLockdown() then
return "combat"
end
local speed = GetUnitSpeed and GetUnitSpeed("player")
if ns.IsNumber(speed) and speed > 0 then
return "moving"
end
if IsFalling and ns.IsTrue(IsFalling()) then
return "moving"
end
end
local Timer = {}
Timer.__index = Timer
local function now()
local get = _G.GetTime
local t = type(get) == "function" and get()
return type(t) == "number" and t or nil
end
-- One callback per timer, made once: restarting (modules do it on frequent events) makes no new closure.
local function runner(self)
local run = self.run
if run then
return run
end
run = function()
self.handle = nil
-- Restarted for later while this one was pending: wait the rest of the way.
local due, fires = self.due, self.fires
if due and fires and due > fires then
self.fires = due
self.handle = C_Timer.NewTimer(due - fires, run)
return
end
local fn, owner = self.fn, self.module
self.fn, self.due, self.fires = nil, nil, nil
if not fn or owner and not owner.enabled then
return
end
local profiler = ns.Profiler
if owner and profiler.recording then
profiler.CallFrom(owner, profiler.SOURCE_TIMER, fn)
else
fn()
end
end
self.run = run
return run
end
-- Runs fn once, seconds from now; starting again replaces both. A restart for no earlier than the
-- pending timer keeps that timer and only moves the deadline, instead of making a new one.
function Timer:Start(seconds, fn)
local t = now()
local due = t and t + seconds
if self.handle and due and self.fires and due >= self.fires then
self.fn, self.due = fn, due
return
end
self:Cancel()
self.fn, self.due, self.fires = fn, due, due
self.handle = C_Timer.NewTimer(seconds, runner(self))
end
function Timer:Cancel()
if self.handle then
self.handle:Cancel()
self.handle = nil
end
self.fn, self.due, self.fires = nil, nil, nil
end
function Timer:IsPending()
return self.handle ~= nil
end
function Frames.Timer(module)
local timer = setmetatable({ module = module }, Timer)
own(module, timer)
return timer
end
