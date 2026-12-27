local _, ns = ...
local wipe, debugstack = wipe, debugstack
local ipairs, pairs, type, tostring, pcall, select, time, date = ipairs, pairs, type, tostring, pcall, select, time, date
local format, concat, sort, min = string.format, table.concat, table.sort, math.min
local CreateFrame, C_Timer, C_CVar, GetBuildInfo = CreateFrame, C_Timer, C_CVar, GetBuildInfo
local issecurevariable, issecretvalue = issecurevariable, issecretvalue
local L = ns.L
local module = ns.NewModule("BugTracker", L.BUGTRACKER_DESC, {
enabled = true,
everything = false,
blocked = true,
warnings = true,
chat = true,
autoProbe = true,
log = {},
layout = {},
})
-- The one module on by default (the suite turns every module's default off): asked for, and
-- it has to be running when an error happens to catch it.
module.defaults.enabled = true
module.title = L.BUGTRACKER_TITLE
module.category = "system"
module.added = "1.12.0"
module.options = {
{ key = "everything", name = L.BUGTRACKER_EVERYTHING, description = L.BUGTRACKER_EVERYTHING_DESC },
{ key = "blocked", name = L.BUGTRACKER_BLOCKED, description = L.BUGTRACKER_BLOCKED_DESC },
{ key = "warnings", name = L.BUGTRACKER_WARNINGS, description = L.BUGTRACKER_WARNINGS_DESC },
{ key = "chat", name = L.BUGTRACKER_CHAT, description = L.BUGTRACKER_CHAT_DESC },
{ key = "autoProbe", name = L.BUGTRACKER_AUTOPROBE, description = L.BUGTRACKER_AUTOPROBE_DESC },
}
local KEEP = 100
local STACK_MAX, LOCALS_MAX = 4000, 1500
local SUITE = "MyForeverSuite"
local session = { count = 0, seen = {} }
local window, refresh
local function clean(text, most)
if text == nil then
return nil
end
if issecretvalue and issecretvalue(text) then
return "(secret)"
end
text = tostring(text)
if most and #text > most then
text = text:sub(1, most) .. "\n..."
end
return text
end
local function ours(...)
for i = 1, select("#", ...) do
local text = select(i, ...)
if type(text) == "string" and text:find(SUITE, 1, true) then
return true
end
end
return false
end
-- Taint probe: which fields of Blizzard's Edit Mode, game menu, settings and the frames Edit Mode
-- manages were last written by addon code, and by which addon. A field written by an addon
-- taints every Blizzard function that reads it, which is what breaks Edit Mode.
local ROOTS = { "EditModeManagerFrame", "GameMenuFrame", "SettingsPanel", "UIParent", "LootFrame", "PlayerFrame",
"TargetFrame", "FocusFrame", "PartyFrame", "CompactPartyFrame", "CompactRaidFrameContainer", "BuffFrame",
"DebuffFrame", "MainMenuBar", "MicroMenuContainer", "BagsBar", "ObjectiveTrackerFrame", "MinimapCluster",
"StatusTrackingBarManager", "DamageMeter", "EssentialCooldownViewer", "UtilityCooldownViewer",
"BuffIconCooldownViewer", "BuffBarCooldownViewer", "ChatFrame1", "GroupLootContainer", "TotemFrame" }
local function insecure(holder, key)
local ok, secure, by = pcall(issecurevariable, holder, key)
if ok and not secure then
return by or "?"
end
end
-- Forbidden tables (protected frames) error on any read: skip them.
local function readable(holder)
if not canaccesstable then
return true
end
local ok, can = pcall(canaccesstable, holder)
return not (ok and can == false)
end
local function scan(label, holder, out, depth, seen)
if type(holder) ~= "table" or seen[holder] or not readable(holder) then
return
end
seen[holder] = true
for key, value in pairs(holder) do
local by = insecure(holder, key)
if by then
out[#out + 1] = { label .. "." .. tostring(key), by }
end
if depth > 0 and type(value) == "table" and type(key) == "string" and type(value.GetObjectType) == "function" then
scan(label .. "." .. key, value, out, depth - 1, seen)
end
end
end
local function probe()
local out, seen = {}, {}
if not issecurevariable then
return L.BUGTRACKER_PROBE_UNSUPPORTED
end
for _, name in ipairs(ROOTS) do
local frame = _G[name]
local by = insecure(_G, name)
if by then
out[#out + 1] = { name, by }
end
pcall(scan, name, frame, out, 1, seen)
end
local manager = _G.EditModeManagerFrame
local systems = manager and manager.registeredSystemFrames
if type(systems) == "table" then
for index, frame in pairs(systems) do
local by = insecure(systems, index)
if by then
out[#out + 1] = { "EditModeManagerFrame.registeredSystemFrames[" .. tostring(index) .. "]", by }
end
local name = type(frame) == "table" and frame.GetName and frame:GetName() or ("system" .. tostring(index))
scan(name, frame, out, 1, seen)
end
end
for key in pairs(_G) do
if type(key) == "string" then
local by = insecure(_G, key)
if by and by:find(SUITE, 1, true) and not key:find("^" .. SUITE) and not key:find("^SLASH_")
and not key:find("^BINDING_") and not key:find("^MYFOREVERSUITE") then
out[#out + 1] = { "_G." .. key, by }
end
end
end
sort(out, function(a, b)
local sa, sb = a[2]:find(SUITE, 1, true) ~= nil, b[2]:find(SUITE, 1, true) ~= nil
if sa ~= sb then
return sa
end
return a[1] < b[1]
end)
local lines = { format(L.BUGTRACKER_PROBE_HEAD, date("%Y-%m-%d %H:%M:%S"), #out) }
local byAddon = {}
for _, entry in ipairs(out) do
byAddon[entry[2]] = (byAddon[entry[2]] or 0) + 1
end
for addon, count in pairs(byAddon) do
lines[#lines + 1] = format("  %s: %d", addon, count)
end
lines[#lines + 1] = ""
for _, entry in ipairs(out) do
lines[#lines + 1] = format("%s  <-  %s", entry[1], entry[2])
end
if #out == 0 then
lines[#lines + 1] = L.BUGTRACKER_PROBE_CLEAN
end
return concat(lines, "\n")
end
-- The log: one entry per distinct message, newest last, kept across sessions.
local function log()
return module.db.log
end
local function find(message)
for i, entry in ipairs(log()) do
if entry.message == message then
return entry, i
end
end
end
local function trim()
local list = log()
while #list > KEEP do
table.remove(list, 1)
end
end
local probedThisSession = false
local busy = false
local record
local function store(kind, message, stack, locals)
message = clean(message) or "?"
local suite = ours(message, stack)
if not suite and not module.db.everything then
return
end
local entry, index = find(message)
local now = time()
if entry then
entry.count = (entry.count or 1) + 1
entry.last = now
if entry.session ~= session.id then
entry.session = session.id
entry.stack = clean(stack, STACK_MAX) or entry.stack
entry.locals = clean(locals, LOCALS_MAX) or entry.locals
table.remove(log(), index)
log()[#log() + 1] = entry
end
else
entry = { kind = kind, message = message, stack = clean(stack, STACK_MAX), locals = clean(locals, LOCALS_MAX),
count = 1, first = now, last = now, session = session.id, version = ns.version, suite = suite }
log()[#log() + 1] = entry
trim()
end
if not session.seen[message] then
session.seen[message] = true
session.count = session.count + 1
if module.db.chat and suite then
local first = message:match("^[^\n]*") or message
ns.Print(format(L.BUGTRACKER_CAUGHT, first:sub(1, 160)))
end
end
if module.db.autoProbe and suite and not probedThisSession and message:find("tainted", 1, true) then
probedThisSession = true
C_Timer.After(0, function()
entry.probe = probe()
if refresh then
refresh()
end
end)
end
ns.Errors.Changed()
if refresh then
refresh()
end
end
function record(kind, message, stack, locals)
if busy or not (module.enabled and module.db) then
return
end
busy = true
local ok, err = pcall(store, kind, message, stack, locals)
busy = false
if not ok then
print("|cff33d0ffMy Forever Suite|r bug tracker: " .. tostring(err))
end
end
local function onScriptError(_, errorType, text, stack, locals)
local types = Enum and Enum.ScriptErrorType
local prefix = types and errorType == types.Xml and "XML: " or ""
record("error", prefix .. (clean(text) or ""), stack, locals)
end
local function onBlocked(event, addon, func)
if not module.db.blocked then
return
end
local name = clean(addon) or "?"
local message = format("[%s] %s -> %s()", event, name, clean(func) or "?")
local stack = debugstack and debugstack(3) or nil
if name:find(SUITE, 1, true) then
record("blocked", message, stack)
elseif module.db.everything then
record("blocked", message, stack)
end
end
local function onWarning(_, _, message)
if module.db.warnings then
record("warning", message, debugstack and debugstack(3) or nil)
end
end
-- Debug info for a report: versions, what's on, what's loaded and its memory.
local function info()
local lines = {}
local version, build, _, interface = GetBuildInfo()
lines[#lines + 1] = format("My Forever Suite %s, client %s (%s), interface %s", tostring(ns.version), tostring(version),
tostring(build), tostring(interface))
lines[#lines + 1] = format("taintLog = %s", C_CVar and tostring(C_CVar.GetCVar("taintLog")) or "?")
local on, packs = {}, {}
for _, name in ipairs(ns.order) do
local m = ns.modules[name]
if ns.ModuleOn(m) then
on[#on + 1] = name
end
end
lines[#lines + 1] = format(L.BUGTRACKER_INFO_ON, #on, #ns.order, concat(on, ", "))
if UpdateAddOnMemoryUsage then
pcall(UpdateAddOnMemoryUsage)
end
local total = 0
local addons = C_AddOns
for i = 1, addons and addons.GetNumAddOns() or 0 do
local name = addons.GetAddOnInfo(i)
if type(name) == "string" and name:find("^" .. SUITE) and addons.IsAddOnLoaded(i) then
local kb = GetAddOnMemoryUsage and GetAddOnMemoryUsage(name) or 0
total = total + kb
packs[#packs + 1] = { name, kb }
end
end
sort(packs, function(a, b) return a[2] > b[2] end)
lines[#lines + 1] = format(L.BUGTRACKER_INFO_MEMORY, #packs, total / 1024)
for _, pack in ipairs(packs) do
lines[#lines + 1] = format("  %-40s %8.1f KB", pack[1], pack[2])
end
return concat(lines, "\n")
end
-- The window: one entry at a time in a box you can copy from, or the probe, or the info.
local view, position = "errors", 0
local function entryText(entry, index, total)
local lines = {
format(L.BUGTRACKER_ENTRY_HEAD, index, total, entry.kind or "error", entry.count or 1),
format(L.BUGTRACKER_ENTRY_WHEN, date("%Y-%m-%d %H:%M", entry.first or 0), date("%Y-%m-%d %H:%M", entry.last or 0),
tostring(entry.version)),
"",
entry.message or "",
}
if entry.stack then
lines[#lines + 1] = "\n" .. L.BUGTRACKER_STACK
lines[#lines + 1] = entry.stack
end
if entry.locals then
lines[#lines + 1] = "\n" .. L.BUGTRACKER_LOCALS
lines[#lines + 1] = entry.locals
end
if entry.probe then
lines[#lines + 1] = "\n" .. L.BUGTRACKER_PROBE_ATTACHED
lines[#lines + 1] = entry.probe
end
return concat(lines, "\n")
end
local probeText
local function currentText()
if view == "probe" then
probeText = probeText or probe()
return probeText
elseif view == "info" then
return info()
end
local list = log()
if #list == 0 then
return L.BUGTRACKER_EMPTY
end
if position < 1 or position > #list then
position = #list
end
return entryText(list[position], position, #list)
end
local function makeWindow()
local f = ns.Frames.PortraitWindow("MyForeverSuiteBugTracker", L.BUGTRACKER_TITLE, {
width = 620, height = 480, resize = { 420, 300, 1400, 1100 }, strata = "HIGH",
layout = function()
return module.db.layout
end,
})
local buttons = {}
local function button(text, onClick)
local b = ns.Frames.Button(f, text, 92, onClick)
if #buttons == 0 then
b:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -30)
else
b:SetPoint("LEFT", buttons[#buttons], "RIGHT", 4, 0)
end
buttons[#buttons + 1] = b
return b
end
button(L.BUGTRACKER_VIEW_ERRORS, function() view = "errors" refresh() end)
button(L.BUGTRACKER_VIEW_PROBE, function() view, probeText = "probe", nil refresh() end)
button(L.BUGTRACKER_VIEW_INFO, function() view = "info" refresh() end)
local prev = ns.Frames.Button(f, "<", 28, function() position = position - 1 refresh() end)
prev:SetPoint("TOPRIGHT", f, "TOPRIGHT", -112, -30)
local nextButton = ns.Frames.Button(f, ">", 28, function() position = position + 1 refresh() end)
nextButton:SetPoint("LEFT", prev, "RIGHT", 2, 0)
local clear = ns.Frames.Button(f, L.BUGTRACKER_CLEAR, 70, function()
ns.Confirm("MYFOREVERSUITE_BUGTRACKER_CLEAR", L.BUGTRACKER_CLEAR_CONFIRM, function()
ns.Errors.ClearAll()
end)
end)
clear:SetPoint("LEFT", nextButton, "RIGHT", 4, 0)
local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -62)
scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 34)
local box = CreateFrame("EditBox", nil, scroll)
box:SetMultiLine(true)
box:SetAutoFocus(false)
box:SetFontObject(ChatFontNormal)
box:SetWidth(560)
box:SetScript("OnEscapePressed", box.ClearFocus)
box:SetScript("OnTextChanged", function(self, user)
if user then
self:SetText(self.shown or "")
self:HighlightText()
end
end)
box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
scroll:SetScrollChild(box)
scroll:SetScript("OnSizeChanged", function(self, width) box:SetWidth(width) end)
local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 12)
hint:SetText(L.BUGTRACKER_COPY_HINT)
local log = ns.Frames.Button(f, L.BUGTRACKER_TAINTLOG, 150, function()
local on = C_CVar.GetCVar("taintLog") ~= "0"
pcall(C_CVar.SetCVar, "taintLog", on and "0" or "1")
ns.Print(C_CVar.GetCVar("taintLog") ~= "0" and L.BUGTRACKER_TAINTLOG_ON or L.BUGTRACKER_TAINTLOG_OFF)
refresh()
end)
log:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 8)
f.box, f.prev, f.next = box, prev, nextButton
ns.Frames.CloseOnEscape(f)
return f
end
function refresh()
if not (window and window:IsShown()) then
return
end
local text = currentText()
window.box.shown = text
window.box:SetText(text)
window.box:SetCursorPosition(0)
local paging = view == "errors" and #log() > 1
window.prev:SetEnabled(paging and position > 1)
window.next:SetEnabled(paging and position < #log())
end
local function open(which)
window = window or makeWindow()
if which then
view = which
if which == "probe" then
probeText = nil
end
end
position = #log()
window:Show()
refresh()
end
local function toggle()
if window and window:IsShown() then
window:Hide()
else
open()
end
end
local provider = {
session = function() return session.count end,
saved = function() return module.db and #module.db.log or 0 end,
toggle = toggle,
clearSession = function()
session.count, session.seen = 0, {}
ns.Errors.Changed()
end,
clearAll = function()
if module.db then
wipe(module.db.log)
end
session.count, session.seen = 0, {}
position = 0
ns.Errors.Changed()
if refresh then
refresh()
end
end,
report = function(message)
record("report", message, debugstack and debugstack(2) or nil)
end,
}
local function slash(arg)
arg = (arg or ""):lower():match("^%s*(%S*)")
if arg == "taint" or arg == "probe" then
open("probe")
elseif arg == "info" then
open("info")
elseif arg == "clear" then
provider.clearAll()
ns.Print(L.BUGTRACKER_CLEARED)
else
open("errors")
end
end
function module:OnEnable()
session.id = session.id or time()
-- Not every client has every one of these (this one has no SCRIPT_ERROR): registering an
-- unknown event errors and would stop the rest of this setup.
for event, fn in pairs({ SCRIPT_ERROR = onScriptError, ADDON_ACTION_BLOCKED = onBlocked,
ADDON_ACTION_FORBIDDEN = onBlocked, LUA_WARNING = onWarning }) do
if ns.HasEvent(event) then
self:On(event, fn)
end
end
ns.Errors.Provide(provider)
ns.Slash.Add("MYFOREVERSUITE_BUG", "/mfsbug", slash, { description = L.BUGTRACKER_SLASH_HELP, owner = "BugTracker" })
end
function module:OnDisable()
ns.Errors.Provide(nil)
if window then
window:Hide()
end
end
ns.BugTracker = { Probe = probe, Open = open }
module.actions = {
ns.Slash.MacroAction(L.BUGTRACKER_MACRO_WHAT, "Bugs - MFS", "INV_Gizmo_02", "/mfsbug"),
}
