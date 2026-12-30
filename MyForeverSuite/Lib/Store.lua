local _, ns = ...
local pairs, ipairs, type, next, setmetatable, sort = pairs, ipairs, type, next, setmetatable, table.sort
local Store = {}
ns.Store = Store
Store.VERSION = 9
Store.profile = nil
local function child(t, key)
local value = t[key]
if type(value) ~= "table" then
value = {}
t[key] = value
end
return value
end
function Store.Root(db, id)
local profiles = db.profiles
local profile = id and type(profiles) == "table" and profiles[id]
if type(profile) == "table" then
return profile
end
return db
end
function Store.Preset(db, id)
local name = db and Store.Root(db, id).preset
local presets = ns.Presets
if name ~= nil and presets and presets.Exists(name) then
return name
end
return nil
end
function Store.SetPreset(db, id, name)
Store.Root(db, id).preset = name
end
function Store.Base(db, id, name, key, defaults)
local preset = Store.Preset(db, id)
if preset and type(defaults[key]) ~= "table" then
local value = ns.Presets.Value(preset, name, key)
if value ~= nil then
return value
end
end
return defaults[key]
end
function Store.Roots(db)
local roots = { db }
if type(db.profiles) == "table" then
for _, profile in pairs(db.profiles) do
if type(profile) == "table" then
roots[#roots + 1] = profile
end
end
end
return roots
end
local steps, characterSteps = {}, {}
local loose = false
local function add(list, version, fn)
list[#list + 1] = { version = version, fn = fn, order = #list }
end
local function run(list, from, ...)
local due = {}
for _, step in ipairs(list) do
if step.version > from then
due[#due + 1] = step
end
end
sort(due, function(a, b)
if a.version ~= b.version then
return a.version < b.version
end
return a.order < b.order
end)
for _, step in ipairs(due) do
if ns.Call then
ns.Call(step.fn, ...)
else
step.fn(...)
end
end
end
function Store.Step(version, fn)
add(steps, version, fn)
end
function Store.CharacterStep(version, fn)
add(characterSteps, version, fn)
end
function Store.HighestStep()
local highest, count = 0, 0
for _, list in ipairs({ steps, characterSteps }) do
for _, step in ipairs(list) do
count = count + 1
if step.version > highest then
highest = step.version
end
end
end
return highest, count
end
function Store.Upgrade(db, char)
local fresh = next(db) == nil
if fresh then
db.version = Store.VERSION
end
loose = loose or (db.version or 0) < 2
run(steps, db.version or 0, db)
if (db.version or 0) < Store.VERSION then
db.version = Store.VERSION
end
run(characterSteps, char.version or 0, char, db)
if (char.version or 0) < Store.VERSION then
char.version = Store.VERSION
end
return fresh
end
function Store.Split(db, perCharacter)
db.settings, db.data, db.unclaimed = db.settings or {}, db.data or {}, db.unclaimed or {}
for name, saved in pairs(db.modules or {}) do
if type(saved) == "table" then
for key, value in pairs(saved) do
local into = db.settings
if type(value) == "table" and next(value) == nil then
into = nil
elseif type(value) == "table" then
into = perCharacter[name] and perCharacter[name][key] and db.unclaimed or db.data
end
if into then
into[name] = into[name] or {}
into[name][key] = value
end
end
end
end
db.modules = nil
end
local function byModule(db, seen)
local list = {}
for _, root in ipairs(Store.Roots(db)) do
list[#list + 1] = root.settings
list[#list + 1] = root.data
end
list[#list + 1] = db.unclaimed
if seen then
list[#list + 1] = db.seenModules
end
local tables = {}
for _, byName in pairs(list) do
if type(byName) == "table" then
tables[#tables + 1] = byName
end
end
return tables
end
function Store.Rename(db, names)
for _, byName in ipairs(byModule(db, true)) do
for old, new in pairs(names) do
if byName[old] ~= nil and byName[new] == nil then
byName[new] = byName[old]
end
byName[old] = nil
end
end
end
function Store.Claim(char, db, name, key, take)
local byKey = db.unclaimed and db.unclaimed[name]
local entries = byKey and byKey[key]
if type(entries) ~= "table" then
return
end
local part = take(entries)
if type(part) == "table" then
local own = child(child(char, "data"), name)
own[key] = part
end
if next(entries) == nil then
byKey[key] = nil
if next(byKey) == nil then
db.unclaimed[name] = nil
end
end
end
local function isData(defaults, key)
return type(defaults[key]) == "table"
end
local function fill(target, defaults)
for key, value in pairs(defaults) do
if type(value) == "table" then
if type(target[key]) ~= "table" then
target[key] = {}
end
fill(target[key], value)
elseif target[key] == nil then
target[key] = value
end
end
end
-- Saved keys a module has no default for but keeps anyway: the position and size the suite's layout
-- mode saves for every module (x, y, scale), plus those a module lists in module.keep.
local ALWAYS_KEEP = { x = true, y = true, scale = true }
function Store.Load(db, char, name, defaults, perCharacter, linked, perProfile, keep)
keep = keep or {}
perCharacter = perCharacter or {}
linked = linked or {}
perProfile = perProfile or {}
local function settingsTable()
return child(child(Store.Root(db, Store.profile), "settings"), name)
end
local function dataTable(key)
local home = db
if perCharacter[key] then
home = char
elseif perProfile[key] then
home = Store.Root(db, Store.profile)
end
return child(child(home, "data"), name)
end
local function dataFor(key)
local store = dataTable(key)
if type(store[key]) ~= "table" then
store[key] = {}
end
fill(store[key], defaults[key])
return store[key]
end
for _, root in ipairs(Store.Roots(db)) do
local settings = type(root.settings) == "table" and root.settings[name]
for key, value in pairs(type(settings) == "table" and settings or {}) do
if (defaults[key] == nil and not ALWAYS_KEEP[key] and not keep[key]) or isData(defaults, key) or linked[key]
or (loose and root == db and value == defaults[key]) then
settings[key] = nil
end
end
local data = root ~= db and type(root.data) == "table" and root.data[name]
for key in pairs(type(data) == "table" and data or {}) do
if not (isData(defaults, key) and perProfile[key] and not perCharacter[key]) then
data[key] = nil
end
end
end
local account, own = child(child(db, "data"), name), child(child(char, "data"), name)
for _, pair in ipairs({ { account, own, true }, { own, account, false } }) do
local store, other, belongsElsewhere = pair[1], pair[2], pair[3]
for key, value in pairs(store) do
local data = isData(defaults, key)
if not data or (perCharacter[key] and true or false) == belongsElsewhere then
if data and other[key] == nil then
other[key] = value
end
store[key] = nil
end
end
end
for key, value in pairs(defaults) do
if type(value) == "table" then
dataFor(key)
end
end
return setmetatable({}, {
__index = function(_, key)
if isData(defaults, key) then
local store = dataTable(key)
return type(store[key]) == "table" and store[key] or dataFor(key)
elseif linked[key] then
return linked[key].get()
end
local root = Store.Root(db, Store.profile)
local value = child(child(root, "settings"), name)[key]
if value == nil then
if root.preset ~= nil then
return Store.Base(db, Store.profile, name, key, defaults)
end
return defaults[key]
end
return value
end,
__newindex = function(_, key, value)
if isData(defaults, key) then
dataTable(key)[key] = value
elseif linked[key] then
linked[key].set(value)
else
settingsTable()[key] = value
end
end,
})
end
local function hollow(t)
for _, value in pairs(t) do
if type(value) ~= "table" or not hollow(value) then
return false
end
end
return true
end
function Store.Tidy(db, char)
local tables = byModule(db)
tables[#tables + 1] = char.data
for _, byName in ipairs(tables) do
for name, byKey in pairs(byName) do
for key, value in pairs(byKey) do
if type(value) == "table" and hollow(value) then
byKey[key] = nil
end
end
if next(byKey) == nil then
byName[name] = nil
end
end
end
end
function Store.Prune(db, char, known)
local tables = byModule(db)
tables[#tables + 1] = char.data
for _, byName in ipairs(tables) do
for name in pairs(byName) do
if not known[name] then
byName[name] = nil
end
end
end
end
