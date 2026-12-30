local addonName, ns = ...
local pairs, ipairs, next, type, print, format = pairs, ipairs, next, type, print, string.format
local tonumber, floor, min, max = tonumber, math.floor, math.min, math.max
local concat, sort, setmetatable = table.concat, table.sort, setmetatable
local InCombatLockdown, GetLocale, hooksecurefunc, _G = InCombatLockdown, GetLocale, hooksecurefunc, _G
local call = securecallfunction or function(fn, ...)
return fn(...)
end
ns.Call = call
ns.name = addonName
ns.title = "My Forever Suite"
-- No logo of its own: the game's gear icon stands for the suite.
ns.icon = "Interface\\Icons\\INV_Misc_Gear_01"
ns.modules = {}
ns.order = {}
-- Shared with the suite's load-on-demand module packs (MyForeverSuite_<Module>): each pack's
-- files see this table as their namespace (Packs.lua).
_G.MyForeverSuite_Private = ns
function ns.PrintLine(text)
print((ns.Chat and ns.Chat.Stamp() or "") .. text)
end
function ns.Print(message)
ns.PrintLine(format("|cff33d0ffMy Forever Suite|r %s", message))
end
function ns.StateText(on)
return on and format("|cff44dd44%s|r", ns.L.ON) or format("|cffdd4444%s|r", ns.L.OFF)
end
local enUS = {}
local L = setmetatable({}, {
__index = function(_, key)
return enUS[key] or key
end,
})
ns.L = L
local language
local shipped, isShipped = {}, {}
local function decide()
if not language then
local db = _G.MyForeverSuiteDB
local chosen = type(db) == "table" and db.language
ns.savedFirst = type(db) == "table"
language = type(chosen) == "string" and chosen or GetLocale()
end
return language
end
function ns.NewLocale(locale)
if not isShipped[locale] then
isShipped[locale] = true
shipped[#shipped + 1] = locale
end
if locale == "enUS" then
return enUS
elseif locale == decide() then
return L
end
end
local LANGUAGE_NAMES = {
enUS = "English",
deDE = "Deutsch",
ruRU = "\208\160\209\131\209\129\209\129\208\186\208\184\208\185",
zhCN = "\231\174\128\228\189\147\228\184\173\230\150\135",
zhTW = "\231\185\129\233\171\148\228\184\173\230\150\135",
koKR = "\237\149\156\234\181\173\236\150\180",
}
function ns.Language()
return decide()
end
function ns.Languages()
local codes = {}
for i, code in ipairs(shipped) do
codes[i] = code
end
sort(codes, function(a, b)
if (a == "enUS") ~= (b == "enUS") then
return a == "enUS"
end
return a < b
end)
local list = {}
for i, code in ipairs(codes) do
list[i] = { code, format("%s (%s)", LANGUAGE_NAMES[code] or code, code) }
end
return list
end
function ns.ChosenLanguage()
local db = _G.MyForeverSuiteDB
local chosen = type(db) == "table" and db.language
return type(chosen) == "string" and chosen or nil
end
function ns.SetLanguage(code)
if type(_G.MyForeverSuiteDB) == "table" then
_G.MyForeverSuiteDB.language = isShipped[code] and code or nil
end
end
function ns.GameText(keys)
ns.gameText = keys
if decide() == "enUS" or decide() ~= GetLocale() then
return
end
for key, tag in pairs(keys) do
local text = _G[tag]
if type(text) == "string" and text ~= "" then
L[key] = text
end
end
end
local events = CreateFrame("Frame")
local handlers = {}
local owners = setmetatable({}, { __mode = "k" })
local function dispatch(list, event, ...)
local profiler = ns.Profiler
if profiler and profiler.recording then
for i = 1, #list do
local fn = list[i]
profiler.CallFrom(owners[fn], event, call, fn, event, ...)
end
return
end
for i = 1, #list do
call(list[i], event, ...)
end
end
events:SetScript("OnEvent", function(_, event, ...)
local list = handlers[event]
if list then
dispatch(list, event, ...)
end
end)
function ns.CombatLogRestricted()
local log = C_CombatLog
if log and log.IsCombatLogRestricted then
local ok, restricted = pcall(log.IsCombatLogRestricted)
return not ok or restricted and true or false
end
return false
end
function ns.On(event, fn)
local list = handlers[event]
if not list then
-- The combat log: not while it's restricted, and not without its getter (missing on this client),
-- since a handler can't read a line then and every line would be passed on for nothing.
if event == "COMBAT_LOG_EVENT_UNFILTERED"
and (type(rawget(_G, "CombatLogGetCurrentEventInfo")) ~= "function" or ns.CombatLogRestricted()) then
return
end
-- An event this client doesn't have (renamed or removed): nothing to wait for.
local valid = C_EventUtils and C_EventUtils.IsEventValid
if valid and not valid(event) then
return
end
events:RegisterEvent(event)
list = {}
handlers[event] = list
end
for i = 1, #list do
if list[i] == fn then
return
end
end
list[#list + 1] = fn
end
function ns.HasEvent(event)
local utils = C_EventUtils
return not (utils and utils.IsEventValid) or utils.IsEventValid(event) and true or false
end
function ns.Off(event, fn)
local old = handlers[event]
if not old then
return
end
local list = {}
for i = 1, #old do
if old[i] ~= fn then
list[#list + 1] = old[i]
end
end
handlers[event] = list
if #list == 0 then
handlers[event] = nil
events:UnregisterEvent(event)
end
end
local unitEvents = {}
local issecret = issecretvalue or function()
return false
end
function ns.OnUnit(event, units, fn)
if #units < 1 or #units > 2 then
error("My Forever Suite: OnUnit takes one or two units", 2)
end
local key = event .. "|" .. concat(units, "|")
local entry = unitEvents[key]
if not entry then
local frame = CreateFrame("Frame")
entry = { frame = frame, list = {}, units = {} }
for _, unit in ipairs(units) do
entry.units[unit] = true
end
local filtered = frame.RegisterUnitEvent and true or false
frame:SetScript("OnEvent", function(_, name, unit, ...)
if not filtered and (issecret(unit) or not entry.units[unit]) then
return
end
dispatch(entry.list, name, unit, ...)
end)
unitEvents[key] = entry
end
for i = 1, #entry.list do
if entry.list[i] == fn then
return
end
end
if not entry.on then
if entry.frame.RegisterUnitEvent then
entry.frame:RegisterUnitEvent(event, units[1], units[2])
else
entry.frame:RegisterEvent(event)
end
entry.on = true
end
entry.list[#entry.list + 1] = fn
end
function ns.OffUnit(event, units, fn)
local entry = unitEvents[event .. "|" .. concat(units, "|")]
if not entry then
return
end
local list = {}
for i = 1, #entry.list do
if entry.list[i] ~= fn then
list[#list + 1] = entry.list[i]
end
end
entry.list = list
if #list == 0 and entry.on then
entry.on = false
entry.frame:UnregisterEvent(event)
end
end
local afterCombat = {}
local function runAfterCombat()
ns.Off("PLAYER_REGEN_ENABLED", runAfterCombat)
local waiting = afterCombat
afterCombat = {}
for i = 1, #waiting do
call(waiting[i])
end
end
function ns.AfterCombat(fn)
if not InCombatLockdown() then
fn()
return
end
if #afterCombat == 0 then
ns.On("PLAYER_REGEN_ENABLED", runAfterCombat)
end
afterCombat[#afterCombat + 1] = fn
end
function ns.OptionKind(option)
if option.choices then
return "dropdown"
elseif option.min then
return "slider"
end
return "checkbox"
end
function ns.SliderValue(option, value)
value = tonumber(value)
if not value then
return nil
end
local step = option.step or 1
value = option.min + floor((value - option.min) / step + 0.5) * step
return max(option.min, min(option.max, value))
end
local function checkValues(module)
for _, option in pairs(module.options or {}) do
local value = module.db[option.key]
local kind = ns.OptionKind(option)
if kind == "dropdown" then
local valid = false
for _, choice in pairs(option.choices) do
valid = valid or choice[1] == value
end
if not valid then
module.db[option.key] = nil
end
elseif kind == "slider" then
local fixed = ns.SliderValue(option, value)
if fixed == nil then
module.db[option.key] = nil
elseif fixed ~= value then
module.db[option.key] = fixed
end
end
end
end
function ns.Migrate(version, fn)
ns.Store.Step(version, fn)
end
function ns.MigrateCharacter(version, fn)
ns.Store.CharacterStep(version, fn)
end
function ns.MoveSettings(from, to, keys)
for new, old in pairs(keys) do
if type(new) == "number" then
new = old
end
if from[old] ~= nil then
to[new] = from[old]
end
end
end
local Module = {}
Module.__index = Module
function Module:On(event, fn)
self.events = self.events or {}
for _, entry in ipairs(self.events) do
if entry[1] == event and entry[2] == fn then
return
end
end
ns.On(event, fn)
self.events[#self.events + 1] = { event, fn }
owners[fn] = owners[fn] or self
end
function Module:OnUnit(event, units, fn)
self.events = self.events or {}
local key = concat(units, "|")
for _, entry in ipairs(self.events) do
if entry[1] == event and entry[2] == fn and entry[3] == key then
return
end
end
ns.OnUnit(event, units, fn)
self.events[#self.events + 1] = { event, fn, key, units }
owners[fn] = owners[fn] or self
end
local function stop(entry)
if entry[4] then
ns.OffUnit(entry[1], entry[4], entry[2])
else
ns.Off(entry[1], entry[2])
end
end
function Module:Off(event, fn)
local list = {}
for _, entry in ipairs(self.events or {}) do
if entry[1] == event and entry[2] == fn then
stop(entry)
else
list[#list + 1] = entry
end
end
self.events = list
end
function Module:OnWhile(when, events)
self.whiles = self.whiles or {}
self.whiles[#self.whiles + 1] = { when = when, events = events }
end
local function optionOn(module, key)
local value = module.db[key]
return value ~= nil and value ~= false and value ~= "off"
end
function ns.PartOn(module, key)
return optionOn(module, key)
end
local function holds(module, when)
if type(when) == "function" then
return when(module.db) and true or false
end
return optionOn(module, when)
end
local function syncWhiles(module)
for _, entry in ipairs(module.whiles or {}) do
local on = module.enabled and holds(module, entry.when)
for event, fn in pairs(entry.events) do
if on and ns.HasEvent(event) then
module:On(event, fn)
else
module:Off(event, fn)
end
end
end
end
local function child(t, key)
local value = t[key]
if not value then
value = {}
t[key] = value
end
return value
end
local LINE_PRE_CALLS = {}
local function hookName(target, method)
local script = type(method) == "string" and method:match("^script:(.+)$")
if target == _G then
return method
end
if target == LINE_PRE_CALLS then
for name, value in pairs(Enum and Enum.TooltipDataLineType or {}) do
if value == method then
return "TooltipLinePreCall " .. name
end
end
return "TooltipLinePreCall " .. tostring(method)
end
if target == TooltipDataProcessor then
for name, value in pairs(Enum and Enum.TooltipDataType or {}) do
if value == method then
return "TooltipPostCall " .. name
end
end
return "TooltipPostCall " .. tostring(method)
end
local function nameOf(object)
local name = type(object.GetName) == "function" and object:GetName()
return type(name) == "string" and name ~= "" and name or nil
end
local name = type(target) == "table" and nameOf(target)
local label = script or tostring(method)
if name then
return script and (name .. " " .. label) or (name .. ":" .. label)
end
local parent = type(target) == "table" and type(target.GetParent) == "function" and target:GetParent()
for _ = 1, 5 do
if type(parent) ~= "table" then
break
end
local parentName = nameOf(parent)
if parentName then
return label .. " in " .. parentName
end
parent = type(parent.GetParent) == "function" and parent:GetParent()
end
return label
end
-- A hook is installed once per function, and once per line of code that asks for it: a new inline
-- function from the same line (asked for again on every refresh, say) only replaces the one called,
-- instead of wrapping the game's function in one more layer each time until its stack runs out.
local debugstack = _G.debugstack
local function siteOf()
if type(debugstack) ~= "function" then
return nil
end
-- The first line outside this file is the one that asked for the hook.
local stack = debugstack(2, 8, 0)
if type(stack) ~= "string" then
return nil
end
for line in stack:gmatch("[^\n]+") do
if not line:find("Suite/Core.lua", 1, true) then
-- Shared helpers pass on hooks from many places, so a line in them doesn't tell those apart.
if not line:find(":%d+") or line:find("/Lib/", 1, true) then
return nil
end
return line
end
end
return nil
end
local function hookOnce(module, target, method, fn, install)
local byKey = child(child(child(module, "hooked"), target), method)
local key = siteOf() or fn
local slot = byKey[key]
if slot then
slot.fn = fn
return
end
slot = { fn = fn }
byKey[key] = slot
local source = hookName(target, method)
install(function(...)
if module.enabled then
local current = slot.fn
local profiler = ns.Profiler
if profiler and profiler.recording then
return profiler.CallFrom(module, source, call, current, ...)
end
return call(current, ...)
end
end)
end
function Module:Hook(target, method, fn)
if type(target) == "string" then
target, method, fn = _G, target, method
end
if type(target) ~= "table" or type(target[method]) ~= "function" then
return
end
hookOnce(self, target, method, fn, function(hook)
hooksecurefunc(target, method, hook)
end)
end
function Module:HookScript(frame, script, fn)
if not frame then
return
end
hookOnce(self, frame, "script:" .. script, fn, function(hook)
frame:HookScript(script, hook)
end)
end
function Module:TooltipPostCall(kind, fn)
if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and kind) then
return
end
hookOnce(self, TooltipDataProcessor, kind, fn, function(hook)
TooltipDataProcessor.AddTooltipPostCall(kind, hook)
end)
end
function Module:TooltipLinePreCall(kind, fn)
if not (TooltipDataProcessor and TooltipDataProcessor.AddLinePreCall and kind) then
return
end
hookOnce(self, LINE_PRE_CALLS, kind, fn, function(hook)
TooltipDataProcessor.AddLinePreCall(kind, hook)
end)
end
local quietModules = false
function ns.QuietModules(on)
quietModules = on and true or false
end
function Module:Print(message)
if self.db.chat ~= false and not quietModules then
ns.Print(message)
end
end
function ns.ChatOption(description, section)
return { key = "chat", name = ns.L.CHAT_MESSAGES, description = description, section = section }
end
local function offAll(module)
for _, entry in ipairs(module.events or {}) do
stop(entry)
end
module.events = nil
end
-- A module whose pack isn't loaded is a stub (Packs.lua) holding only what the settings and
-- menus list. When its pack loads, NewModule fills that same table, so anything that kept a
-- reference to it keeps working.
function ns.NewModule(name, description, defaults)
local existing = ns.modules[name]
local stub = existing and rawget(existing, "stub")
if existing and not stub then
error("My Forever Suite: a module called " .. name .. " already exists", 2)
end
local module = existing or {}
if stub then
setmetatable(module, nil)
for key in pairs(module) do
module[key] = nil
end
end
module.name, module.description, module.defaults = name, description, defaults or {}
setmetatable(module, Module)
module.defaults.enabled = false
ns.modules[name] = module
if not existing then
ns.order[#ns.order + 1] = name
end
return module
end
ns.ModuleClass = Module
function Module:NewPart(toggle, defaults)
local part = setmetatable({ name = self.name, module = self, key = toggle.key,
section = toggle.section, own = {}, dropdown = toggle.choices ~= nil }, Module)
toggle.toggle = true
defaults = defaults or {}
if defaults[toggle.key] == nil and not toggle.choices then
defaults[toggle.key] = true
end
for key, value in pairs(defaults) do
if self.defaults[key] ~= nil then
error("My Forever Suite: " .. self.name .. " already has a setting called " .. key, 2)
end
self.defaults[key] = value
end
self.parts = self.parts or {}
self.parts[#self.parts + 1] = part
self.options = self.options or {}
self.options[#self.options + 1] = toggle
return part
end
function Module:AddOptions(options)
local module = self.module
for _, option in ipairs(options) do
option.subsection = option.section
option.section = self.section
option.part = self.key
self.own[option.key] = true
module.options[#module.options + 1] = option
end
end
local function enable(module)
if module.enabled then
return
end
module.enabled = true
if module.OnEnable then
call(module.OnEnable, module)
end
syncWhiles(module)
for _, part in ipairs(module.parts or {}) do
if ns.PartOn(module, part.key) then
enable(part)
end
end
end
local function cancelTimers(module)
for _, timer in ipairs(module.timers or {}) do
timer:Cancel()
end
end
local function disable(module)
if not module.enabled then
return
end
for _, part in ipairs(module.parts or {}) do
disable(part)
end
module.enabled = false
if module.OnDisable then
call(module.OnDisable, module)
end
cancelTimers(module)
offAll(module)
end
local changeListeners = {}
local started = false
local pendingCVars = {}
function ns.OnModuleChanged(fn)
changeListeners[#changeListeners + 1] = fn
end
local function moduleChanged(name, key)
if not started then
return
end
for _, fn in ipairs(changeListeners) do
call(fn, name, key)
end
end
local function optionChanged(module, key)
local waiting = pendingCVars[module.name]
if waiting and waiting[key] ~= nil then
return
end
if module.enabled and module.OnOptionChanged then
call(module.OnOptionChanged, module, key)
end
syncWhiles(module)
for _, part in ipairs(module.parts or {}) do
if key == part.key then
if not (module.enabled and ns.PartOn(module, key)) then
disable(part)
elseif not part.enabled then
enable(part)
elseif part.dropdown and part.OnOptionChanged then
call(part.OnOptionChanged, part, key)
end
elseif part.own[key] and part.enabled and part.OnOptionChanged then
call(part.OnOptionChanged, part, key)
end
syncWhiles(part)
end
moduleChanged(module.name, key)
end
ns.OptionChanged = optionChanged
local welcomed = {}
function ns.WelcomePending()
return ns.db and ns.db.welcome == true or false
end
function ns.OnWelcomed(fn)
welcomed[#welcomed + 1] = fn
end
function ns.SetWelcome(pending)
if ns.WelcomePending() == pending then
return
end
ns.db.welcome = pending or nil
for _, fn in ipairs(welcomed) do
call(fn)
end
end
function ns.Metadata(field)
local get = C_AddOns and C_AddOns.GetAddOnMetadata
return get and get(addonName, field) or ""
end
function ns.ModulesOn()
local names = {}
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
if module.enabled and not module.alwaysOn then
names[#names + 1] = name
end
end
return names
end
local RENAMED = {
GatherTracking = "GatheringTracking",
CharacterFrame = "CharacterWindow",
ChannelNames = "ShortChannelNames",
ChatFading = "PersistentChat",
BagSlots = "BagSlotCounter",
UnusableItems = "UnusableItemsTint",
BestReward = "BestQuestReward",
QuestIcons = "ForeverQuestIcons",
QuestPlates = "QuestNameplates",
AddOnList = "AddOnsList",
Framerate = "MovableFramerate",
HideFeedback = "HideBetaFeedback",
CVarBrowser = "ConsoleVariables",
NpcPlates = "NpcNameplates",
PlayerPlates = "PlayerNameplates",
}
local function addCoreSteps()
local Store = ns.Store
Store.Step(2, function(db)
local perCharacter = {}
for name, module in pairs(ns.modules) do
perCharacter[name] = module.perCharacter
end
for old, new in pairs(RENAMED) do
perCharacter[old] = perCharacter[new]
end
Store.Split(db, perCharacter)
end)
Store.Step(3, function(db)
Store.Rename(db, RENAMED)
end)
end
local function cvarOptions(module)
local linked
local C_CVar = _G.C_CVar
for _, option in ipairs(module.options or {}) do
local name, key = option.cvar, option.key
if option.get and option.set then
linked = linked or {}
linked[key] = { get = option.get, set = option.set }
end
if name and C_CVar and C_CVar.GetCVar(name) ~= nil then
local default = C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(name)
if default ~= nil then
module.defaults[key] = default == "1"
end
linked = linked or {}
linked[key] = {
get = function()
local waiting = pendingCVars[module.name]
local value = waiting and waiting[key]
if value ~= nil then
return value
end
return ns.CVars.IsOn(name)
end,
set = function(value)
if value == nil then
value = module.defaults[key]
end
value = value and true or false
if not InCombatLockdown() then
ns.CVars.Apply(name, value and "1" or "0")
return
end
local waiting = pendingCVars[module.name] or {}
pendingCVars[module.name] = waiting
local first = waiting[key] == nil
waiting[key] = value
if not first then
return
end
local was = ns.CVars.IsOn(name)
ns.AfterCombat(function()
local want = waiting[key]
waiting[key] = nil
ns.CVars.Apply(name, want and "1" or "0", function()
local now = ns.CVars.IsOn(name)
if now ~= was or now ~= want then
optionChanged(module, key)
end
ns.RefreshSetting(module.name)
end)
end)
end,
}
end
end
return linked
end
function ns.Start()
local Store = ns.Store
MyForeverSuiteDB = type(MyForeverSuiteDB) == "table" and MyForeverSuiteDB or {}
MyForeverSuiteCharDB = type(MyForeverSuiteCharDB) == "table" and MyForeverSuiteCharDB or {}
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
MyForeverSuitePlayersDB = type(MyForeverSuitePlayersDB) == "table" and MyForeverSuitePlayersDB or {}
ns.playersDB = MyForeverSuitePlayersDB
addCoreSteps()
local freshCharacter = next(ns.charDB) == nil
local fresh = Store.Upgrade(ns.db, ns.charDB)
-- The packager writes the release tag ("v1.19.2") into the TOC. A copy straight from the repository
-- still says @project-version@: that's a development copy, shown as "dev".
local version = (ns.Metadata("Version") or ""):gsub("^v(%d)", "%1")
ns.dev = version == "" or version:find("^@") ~= nil
ns.version = ns.dev and "dev" or version
if type(ns.db.seenVersion) ~= "string" then
ns.db.seenVersion = fresh and not ns.dev and ns.version or "0"
end
if type(ns.db.seenModules) ~= "table" then
ns.db.seenModules = {}
end
if fresh then
ns.db.welcome = true
end
local known = {}
for _, name in ipairs(ns.order) do
known[name] = true
end
ns.Plugins.Migrate(ns.db, ns.charDB)
ns.Plugins.Remember(ns.db, known)
Store.Prune(ns.db, ns.charDB, known)
ns.Profiles.Login(freshCharacter)
ns.GameData.Prune(ns.db)
ns.Players.Prune(ns.playersDB)
ns.On("PLAYER_LOGOUT", function()
Store.Tidy(ns.db, ns.charDB)
if next(ns.playersDB) == nil then
MyForeverSuitePlayersDB = nil
end
end)
ns.Packs.LoadWanted()
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
if not rawget(module, "stub") then
ns.InitModule(module)
end
end
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
if not rawget(module, "stub") and module.db.enabled and not module.unavailable and not module.locked then
enable(module)
end
end
started = true
ns.Rivals.Report()
end
-- Loads a module's saved settings and gets it ready, once its code is loaded: at login, or
-- later when its pack loads (Packs.lua).
function ns.InitModule(module)
if rawget(module, "db") then
return
end
ns.Sounds.AddVolumes(module)
local name = module.name
local keep = {}
for _, key in ipairs(type(module.keep) == "table" and module.keep or {}) do
keep[key] = true
end
module.db = ns.Store.Load(ns.db, ns.charDB, name, module.defaults, module.perCharacter,
cvarOptions(module), module.perProfile, keep)
for _, part in ipairs(module.parts or {}) do
part.db = module.db
end
checkValues(module)
if module.OnLoad then
call(module.OnLoad, module)
end
if module.alwaysOn then
module.db.enabled = not module.defaults.enabled or nil
end
module.unavailable = module.IsAvailable and not call(module.IsAvailable, module) or nil
ns.Rivals.Apply(module)
end
-- After a pack loads once the suite has started: set its modules up, and turn on the ones
-- the settings have on.
function ns.StartLoaded(module)
if not started or rawget(module, "stub") then
return
end
ns.InitModule(module)
if module.db.enabled and not module.unavailable and not module.locked and not ns.switching then
enable(module)
moduleChanged(module.name, nil)
end
end
function ns.Started()
return started
end
function ns.ChangeProfile(swap)
ns.switching = true
local was, values = {}, {}
for i = #ns.order, 1, -1 do
local module = ns.modules[ns.order[i]]
was[module.name] = module.enabled and true or false
if rawget(module, "stub") then
-- not loaded, so not on: nothing to turn off
elseif module.alwaysOn then
local before = {}
for _, option in ipairs(module.options or {}) do
before[option.key] = module.db[option.key]
end
values[module.name] = before
else
disable(module)
end
end
call(swap)
for _, name in ipairs(ns.order) do
if rawget(ns.modules[name], "stub") and ns.Packs.Wanted(name) then
ns.Packs.Load(name)
end
end
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
-- A module still a stub is off in the new profile too (its pack would have loaded above).
if not rawget(module, "stub") then
ns.InitModule(module)
checkValues(module)
if module.alwaysOn then
module.db.enabled = not module.defaults.enabled or nil
for key, value in pairs(values[name] or {}) do
if module.db[key] ~= value then
optionChanged(module, key)
end
end
elseif module.db.enabled and not module.unavailable and not module.locked then
enable(module)
end
if was[name] ~= (module.enabled and true or false) then
moduleChanged(name, nil)
end
end
end
ns.switching = false
if ns.RefreshSetting then
for _, name in ipairs(ns.order) do
ns.RefreshSetting(name)
end
end
end
function ns.SetEnabled(name, on)
local module = ns.modules[name]
if rawget(module, "stub") then
if not on then
return
end
ns.Packs.Load(name)
module = ns.modules[name]
if rawget(module, "stub") then
return
end
end
if module.alwaysOn or module.unavailable or (module.locked and on) then
return
end
local was = module.enabled and true or false
module.db.enabled = on
if on then
enable(module)
else
disable(module)
end
ns.Packs.TurnedOff(name, not on)
if was and not on then
ns.Print(format(L.PACKS_RELOAD_TO_FREE, module.title or name))
end
if was ~= (module.enabled and true or false) then
moduleChanged(name, nil)
end
end
function ns.Suspend(name, off)
local module = ns.modules[name]
if not module or rawget(module, "stub") or not module.db or module.alwaysOn or module.locked or not module.db.enabled then
return
end
if off then
disable(module)
else
enable(module)
end
end
function ns.SetOption(name, key, value)
local module = ns.modules[name]
module.db[key] = value
optionChanged(module, key)
end
function ns.BaseValue(module, key)
return ns.Store.Base(ns.db, ns.Store.profile, module.name, key, module.defaults)
end
function ns.ResetOption(name, key)
local module = ns.modules[name]
local before = module.db[key]
module.db[key] = nil
if module.db[key] ~= before then
optionChanged(module, key)
end
end
