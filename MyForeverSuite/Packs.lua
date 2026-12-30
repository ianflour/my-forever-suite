local addonName, ns = ...
local pairs, ipairs, type, rawget, setmetatable, pcall = pairs, ipairs, type, rawget, setmetatable, pcall
local L = ns.L
-- Load on demand: every module's code sits in its own pack, a load-on-demand addon named
-- MyForeverSuite_<Module> (see Manifest.lua). Only the packs of the modules that are on load,
-- at the suite's own ADDON_LOADED, so they load where the module files used to. Until a pack
-- loads, its modules are stubs that answer what the settings and menus list (title,
-- category, whether it's on). Asking a stub anything else loads its pack, so a feature that
-- reaches for a module that isn't loaded still works, it just loads it first.
local Packs = {}
ns.Packs = Packs
local byName, modulesOf, failed = {}, {}, {}
-- What a stub answers without loading its pack. Text fields hold locale keys.
local TEXT = { title = true, description = true, pageTitle = true }
local PLAIN = { category = true, added = true, quickToggle = true, presets = true, perProfile = true,
perCharacter = true, pack = true, loadWhen = true, loadSlash = true }
local NOTHING = { parts = true, events = true, timers = true, hooked = true, whiles = true,
alwaysOn = true, locked = true, plugin = true, db = false }
local Stub = {}
Stub.__index = function(stub, key)
local entry = byName[rawget(stub, "name")]
if TEXT[key] then
local text = entry[key]
return text and L[text] or nil
elseif PLAIN[key] then
return entry[key]
elseif key == "unavailable" then
return failed[entry.pack] and true or nil
elseif NOTHING[key] then
return nil
elseif key == "BuildPage" then
if entry.page then
return function(self, frame)
Packs.Load(self.name)
local real = ns.modules[self.name]
if not rawget(real, "stub") and real.BuildPage then
return real:BuildPage(frame)
end
end
end
return nil
end
Packs.Load(rawget(stub, "name"))
if rawget(stub, "stub") then
return nil
end
return stub[key]
end
-- Manifest.lua: the modules, in the order the suite lists them, with the pack each is in.
function Packs.Define(list)
for _, entry in ipairs(list) do
local name = entry[1]
entry.pack = entry[2]
byName[name] = entry
modulesOf[entry.pack] = modulesOf[entry.pack] or {}
local names = modulesOf[entry.pack]
names[#names + 1] = name
if not ns.modules[name] then
ns.modules[name] = setmetatable({ name = name, stub = true, enabled = false }, Stub)
ns.order[#ns.order + 1] = name
end
end
end
function Packs.IsStub(module)
return type(module) == "table" and rawget(module, "stub") == true
end
function Packs.PackOf(name)
return byName[name] and byName[name].pack
end
local function savedDB()
local db = ns.db or _G.MyForeverSuiteDB
return type(db) == "table" and db or nil
end
-- The profile this character uses. Before Profiles.Login has run (at ADDON_LOADED) it's
-- read from the character's saved data; Profiles.Login settles it, and Start checks again.
local function profileID(db)
if ns.Store.profile ~= nil or ns.Started() then
return ns.Store.profile
end
local char = _G.MyForeverSuiteCharDB
local id = type(char) == "table" and char.profile or nil
if id ~= nil and not (type(db.profiles) == "table" and type(db.profiles[id]) == "table") then
id = nil
end
return id
end
local OFF, ON = { enabled = false }, { enabled = true }
-- Whether the saved settings (or the profile's preset) have a module on.
function Packs.Wanted(name)
local entry = byName[name]
local default = entry and entry.defaultOn and ON or OFF
local db = savedDB()
if not db then
return default.enabled
end
local id = profileID(db)
local root = ns.Store.Root(db, id)
local settings = type(root.settings) == "table" and root.settings[name]
local value
if type(settings) == "table" then
value = settings.enabled
end
if value == nil then
local ok, base = pcall(ns.Store.Base, db, id, name, "enabled", default)
value = ok and base
end
return value and true or false
end
-- Whether a module is on: its own setting once loaded, the saved one while it's a stub.
function ns.ModuleOn(module)
if Packs.IsStub(module) then
return Packs.Wanted(module.name) and not ns.Rivals.Of(module.name)
end
return module.db and module.db.enabled and true or false
end
-- Loads a pack. A pack turned off in the game's AddOns list (it happens when all addons are switched
-- off for a character) is part of the suite, not an addon of its own: turn it back on for this
-- character and load it, rather than leave a module you have on without its code.
local function loadPack(pack)
local ok, reason = C_AddOns.LoadAddOn(pack)
if not ok and reason == "DISABLED" and C_AddOns.EnableAddOn then
local me = UnitName and UnitName("player")
C_AddOns.EnableAddOn(pack, type(me) == "string" and me or nil)
ok, reason = C_AddOns.LoadAddOn(pack)
end
return ok, reason
end
local loading = {}
local dropSlash
-- Loads the pack holding a module (and so every module in that pack). Returns true when the
-- module's code is loaded.
function Packs.Load(name)
local module = ns.modules[name]
if not Packs.IsStub(module) then
return module ~= nil
end
local pack = Packs.PackOf(name)
if not pack or failed[pack] or loading[pack] then
return false
end
loading[pack] = true
for _, other in ipairs(modulesOf[pack]) do
dropSlash(other)
end
-- Its library packs first (MyForeverSuite_Lib...), in case the client doesn't load a
-- load-on-demand dependency by itself.
local deps = C_AddOns.GetAddOnDependencies and { C_AddOns.GetAddOnDependencies(pack) } or {}
for _, dep in ipairs(deps) do
if type(dep) == "string" and dep:find("^MyForeverSuite_") and not C_AddOns.IsAddOnLoaded(dep) then
loadPack(dep)
end
end
local ok, reason = loadPack(pack)
loading[pack] = nil
if not ok then
failed[pack] = reason or "MISSING"
ns.Print(format(L.PACKS_LOAD_FAILED, ns.modules[name].title or name, pack,
_G["ADDON_" .. tostring(reason)] or tostring(reason)))
return false
end
for _, other in ipairs(modulesOf[pack]) do
local loaded = ns.modules[other]
if Packs.IsStub(loaded) then
-- The pack loaded but didn't define it: leave it a stub, marked unavailable.
failed[pack] = failed[pack] or "MISSING"
else
ns.StartLoaded(loaded)
end
end
return not Packs.IsStub(ns.modules[name])
end
-- Loads every pack: for whatever needs every module's full details (the settings window,
-- profiles, presets, sharing).
function Packs.LoadAll()
for _, name in ipairs(ns.order) do
if Packs.IsStub(ns.modules[name]) then
Packs.Load(name)
end
end
end
ns.LoadAllModules = Packs.LoadAll
-- Situational packs: a module that only does something at a merchant, at the auction house, in
-- a battleground or in the Group Finder is loaded when you get there, not at login. The event
-- that brought you there is passed on to it, as if it had been loaded all along. Once loaded, a
-- pack stays loaded (the game can't unload code).
local SITUATIONS = {
merchant = { events = { "MERCHANT_SHOW" } },
auction = { events = { "AUCTION_HOUSE_SHOW" } },
battleground = {
events = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" },
now = function()
local inside, kind = IsInInstance()
return inside and kind == "pvp"
end,
},
groupfinder = { addon = "Blizzard_GroupFinder_VanillaStyle" },
}
Packs.SITUATIONS = SITUATIONS
local waiting = {}
local function situationNow(key)
local situation = SITUATIONS[key]
if not situation then
return true
end
if situation.addon then
return ns.AddOns.IsLoaded(situation.addon)
end
return situation.now and situation.now() or false
end
-- Loads the modules waiting for a situation that has come, and hands each the event.
local function arrive(key, event, ...)
for name, wanted in pairs(waiting) do
if wanted == key then
waiting[name] = nil
local module = ns.modules[name]
if Packs.IsStub(module) and Packs.Wanted(name) and not ns.Rivals.Sure(name) and Packs.Load(name) and event then
for _, entry in ipairs(rawget(ns.modules[name], "events") or {}) do
if entry[1] == event and not entry[3] then
ns.Call(entry[2], event, ...)
end
end
end
end
end
end
local listeners = {}
local function listen(key)
if listeners[key] then
return
end
local situation = SITUATIONS[key]
if situation.addon then
listeners[key] = true
ns.AddOns.WhenLoaded(situation.addon, function()
listeners[key] = nil
arrive(key)
end)
return
end
local function fn(event, ...)
if situation.now and not situation.now() then
return
end
for _, e in ipairs(situation.events) do
ns.Off(e, listeners[key])
end
listeners[key] = nil
arrive(key, event, ...)
end
listeners[key] = fn
for _, e in ipairs(situation.events) do
ns.On(e, fn)
end
end
-- A situational module's slash command works before its pack loads: it loads it, then runs.
local slashes = {}
dropSlash = function(name)
local slash = slashes[name]
if slash then
slashes[name] = nil
ns.Slash.Remove(slash[1], slash[2])
end
end
local function stubSlash(name)
local entry = byName[name]
local slash = entry.loadSlash
if not slash or slashes[name] then
return
end
local function run(text)
waiting[name] = nil
dropSlash(name)
if Packs.Load(name) then
local fn = SlashCmdList[slash[1]]
if fn and fn ~= run then
fn(text)
end
end
end
slashes[name] = slash
ns.Slash.Add(slash[1], slash[2], run, slash[3] and L[slash[3]] or nil, name)
end
-- The modules that are on but wait for their situation: name -> situation.
function Packs.Waiting()
return waiting
end
-- The packs of the modules that are on. Called at ADDON_LOADED, and again by Start once the
-- profile is settled.
function Packs.LoadWanted()
for _, name in ipairs(ns.order) do
if Packs.IsStub(ns.modules[name]) and Packs.Wanted(name) and not ns.Rivals.Sure(name) then
local when = byName[name].loadWhen
if when and SITUATIONS[when] and not situationNow(when) then
waiting[name] = when
listen(when)
stubSlash(name)
else
Packs.Load(name)
end
end
end
end
-- Modules turned off this session while loaded: the game can't unload code, so their memory
-- only comes back with a reload (after which their packs don't load at all).
local turnedOff = {}
function Packs.TurnedOff(name, off)
turnedOff[name] = off and true or nil
end
function Packs.Freeable()
local n = 0
for name in pairs(turnedOff) do
n = n + 1
end
return n
end
function Packs.Loaded()
local on, total = 0, 0
for _, name in ipairs(ns.order) do
total = total + 1
if not Packs.IsStub(ns.modules[name]) then
on = on + 1
end
end
return on, total
end
local early = CreateFrame("Frame")
early:RegisterEvent("ADDON_LOADED")
early:SetScript("OnEvent", function(self, _, name)
if name == addonName then
self:UnregisterEvent("ADDON_LOADED")
Packs.LoadWanted()
end
end)
-- Key bindings name these functions whether or not their module's pack is loaded.
local function bound(global, module)
if _G[global] then
return
end
local function load()
Packs.Load(module)
local real = _G[global]
if real ~= load then
real()
end
end
_G[global] = load
end
bound("MyForeverSuite_ToggleHideChat", "HideChat")
