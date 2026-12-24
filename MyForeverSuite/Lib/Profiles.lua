local _, ns = ...
local pairs, ipairs, type, next, tostring, sort = pairs, ipairs, type, next, tostring, table.sort
local format, gsub, sub = string.format, string.gsub, string.sub
local Store = ns.Store
local L = ns.L
local Profiles = {}
ns.Profiles = Profiles
Profiles.DEFAULT = "default"
-- For new characters: a profile of their own, made at first login with every module off.
Profiles.OWN = "own"
Profiles.MAX_NAME = 32
local listeners = {}
local me
local function db()
return ns.db
end
local function child(t, key)
local value = t[key]
if type(value) ~= "table" then
value = {}
t[key] = value
end
return value
end
local function copy(value)
if type(value) ~= "table" then
return value
end
local out = {}
for k, v in pairs(value) do
out[k] = copy(v)
end
return out
end
Profiles.Copy = copy
local function storeID(id)
if id == Profiles.DEFAULT then
return nil
end
return id
end
local function publicID(id)
return id or Profiles.DEFAULT
end
local function changed(switched)
for _, fn in ipairs(listeners) do
ns.Call(fn, switched and true or false)
end
end
function Profiles.OnChanged(fn)
listeners[#listeners + 1] = fn
end
function Profiles.Exists(id)
if id == Profiles.DEFAULT then
return true
end
local profiles = db() and db().profiles
return id ~= nil and type(profiles) == "table" and type(profiles[id]) == "table"
end
function Profiles.Current()
return publicID(Store.profile)
end
function Profiles.Name(id)
if id == Profiles.DEFAULT then
return L.PROFILES_DEFAULT
end
local profile = Profiles.Exists(id) and db().profiles[id]
return profile and tostring(profile.name or id) or nil
end
function Profiles.List()
local ids = {}
for id, profile in pairs(db() and db().profiles or {}) do
if type(profile) == "table" then
ids[#ids + 1] = id
end
end
local Lower = ns.Text.Lower
sort(ids, function(a, b)
local na, nb = Lower(Profiles.Name(a)), Lower(Profiles.Name(b))
if na ~= nb then
return na < nb
end
return a < b
end)
table.insert(ids, 1, Profiles.DEFAULT)
return ids
end
function Profiles.Count()
return #Profiles.List()
end
function Profiles.CleanName(text)
if type(text) ~= "string" then
return ""
end
text = ns.Text.Plain(text)
text = gsub(text, "[|%%]", "")
text = gsub(text, "[%c]", "")
text = gsub(gsub(text, "^%s+", ""), "%s+$", "")
text = gsub(text, "%s+", " ")
if #text > Profiles.MAX_NAME then
text = gsub(sub(text, 1, Profiles.MAX_NAME), "%s+$", "")
end
return text
end
function Profiles.Find(name)
local Lower = ns.Text.Lower
name = Lower(Profiles.CleanName(name))
if name == Profiles.DEFAULT then
return Profiles.DEFAULT
end
for _, id in ipairs(Profiles.List()) do
if Lower(Profiles.Name(id)) == name then
return id
end
end
end
local function checkName(name, except)
name = Profiles.CleanName(name)
if name == "" then
return nil, L.PROFILES_NAME_EMPTY
end
local taken = Profiles.Find(name)
if taken and taken ~= except then
return nil, format(L.PROFILES_NAME_TAKEN, name)
end
return name
end
Profiles.CheckName = checkName
function Profiles.FreeName(name)
local clean = Profiles.CleanName(name)
if clean == "" then
clean = L.PROFILES_IMPORTED
end
local try, n = clean, 1
while Profiles.Find(try) do
n = n + 1
local suffix = " " .. n
try = gsub(sub(clean, 1, Profiles.MAX_NAME - #suffix), "%s+$", "") .. suffix
end
return try
end
local function contents(id)
local root = Store.Root(db(), storeID(id))
local settings = copy(type(root.settings) == "table" and root.settings or {})
local data = {}
for name, module in pairs(ns.modules or {}) do
for key in pairs(module.perProfile or {}) do
local byKey = type(root.data) == "table" and root.data[name]
local value = type(byKey) == "table" and byKey[key]
if type(value) == "table" and next(value) ~= nil then
child(data, name)[key] = copy(value)
end
end
end
local preset = type(root.preset) == "string" and root.preset or nil
return settings, data, preset
end
Profiles.Contents = contents
local function fill(id, settings, data, preset)
local root = Store.Root(db(), storeID(id))
root.settings = copy(settings or {})
root.preset = type(preset) == "string" and preset or nil
if root == db() then
for name, module in pairs(ns.modules or {}) do
for key in pairs(module.perProfile or {}) do
local byKey = type(root.data) == "table" and root.data[name]
if type(byKey) == "table" then
byKey[key] = nil
end
local value = data and data[name] and data[name][key]
if type(value) == "table" then
child(child(root, "data"), name)[key] = copy(value)
end
end
end
else
root.data = copy(data or {})
end
end
function Profiles.Create(name, from)
local clean, reason = checkName(name)
if not clean then
return nil, reason
end
local saved = db()
local profiles = child(saved, "profiles")
local serial = (type(saved.profileSerial) == "number" and saved.profileSerial or 0) + 1
while profiles["p" .. serial] do
serial = serial + 1
end
saved.profileSerial = serial
local id = "p" .. serial
profiles[id] = { name = clean }
if from and Profiles.Exists(from) then
fill(id, contents(from))
end
changed(false)
return id
end
function Profiles.Rename(id, name)
if id == Profiles.DEFAULT or not Profiles.Exists(id) then
return nil, L.PROFILES_DEFAULT_ALWAYS
end
local clean, reason = checkName(name, id)
if not clean then
return nil, reason
end
db().profiles[id].name = clean
changed(false)
return true
end
local function characters()
return child(db(), "characters")
end
function Profiles.Characters()
local list = {}
for key, record in pairs(characters()) do
if type(record) == "table" then
local profile = record.profile
if not Profiles.Exists(profile) then
profile = nil
end
list[#list + 1] = {
key = key, name = tostring(record.name or "?"), realm = record.realm,
class = record.class, level = record.level, full = record.full, faction = record.faction,
profile = publicID(profile), current = key == me,
}
end
end
sort(list, function(a, b)
if a.name ~= b.name then
return a.name < b.name
end
return tostring(a.realm) < tostring(b.realm)
end)
return list
end
function Profiles.Users(id)
local users = {}
for _, character in ipairs(Profiles.Characters()) do
if character.profile == id then
users[#users + 1] = character
end
end
return users
end
function Profiles.Me()
for _, character in ipairs(Profiles.Characters()) do
if character.current then
return character
end
end
end
local function record()
if not me then
return
end
local entry = child(characters(), me)
local name = UnitName and UnitName("player")
entry.name = ns.IsText and ns.IsText(name) and name or entry.name
local realm = GetRealmName and GetRealmName()
entry.realm = ns.IsText and ns.IsText(realm) and realm or entry.realm
if UnitClass then
local _, class = UnitClass("player")
entry.class = ns.IsText and ns.IsText(class) and class or entry.class
end
local level = UnitLevel and UnitLevel("player")
entry.level = type(level) == "number" and level or entry.level
-- The name mail and whispers need: on Forever, characters share first names and the part after
-- the dash (UnitFullName's realm) tells them apart.
if UnitFullName then
local ok, short, suffix = pcall(UnitFullName, "player")
if ok and ns.IsText and ns.IsText(short, true) and ns.IsText(suffix, true) then
entry.full = short .. "-" .. suffix
end
end
local faction = UnitFactionGroup and UnitFactionGroup("player")
entry.faction = ns.IsText and ns.IsText(faction, true) and faction or entry.faction
entry.profile = Store.profile
entry.moved = nil
end
function Profiles.Login(fresh)
local saved, char = db(), ns.charDB
me = UnitGUID and UnitGUID("player")
if type(me) ~= "string" then
me = nil
end
local entry = me and characters()[me]
if type(entry) == "table" and entry.moved then
char.profile = entry.profile
elseif fresh and type(entry) ~= "table" then
local target = saved.newCharacters
if target == nil or target == Profiles.OWN or not Profiles.Exists(target) then
char.profile = Profiles.MakeOwn()
else
char.profile = storeID(target)
end
end
if not Profiles.Exists(char.profile) then
char.profile = nil
end
if saved.newCharacters ~= nil and not Profiles.Exists(saved.newCharacters) then
saved.newCharacters = nil
end
Store.profile = char.profile
record()
if ns.On then
ns.On("PLAYER_LOGOUT", record)
end
end
function Profiles.Forget(key)
if key == me then
return
end
characters()[key] = nil
changed(false)
end
-- What a character logging in for the first time starts on: Profiles.OWN (the default) or a
-- profile id. Default is stored as its id, so nil can mean OWN.
function Profiles.NewCharacters()
local id = db().newCharacters
return id ~= nil and Profiles.Exists(id) and id or Profiles.OWN
end
function Profiles.SetNewCharacters(id)
if id == Profiles.OWN then
db().newCharacters = nil
elseif Profiles.Exists(id) then
db().newCharacters = id
else
return
end
changed(false)
end
-- A new profile for this character, named after it, with every module off. Returns its
-- stored id (nil if it couldn't be made, so the character falls back to Default).
function Profiles.MakeOwn()
local name = UnitName and UnitName("player")
local realm = GetRealmName and GetRealmName()
local IsText = ns.IsText
if not (IsText and IsText(name)) then
return nil
end
local label = IsText(realm) and realm ~= "" and format("%s - %s", name, realm) or name
local settings = {}
for moduleName, module in pairs(ns.modules or {}) do
if not module.alwaysOn then
settings[moduleName] = { enabled = false }
end
end
return storeID(Profiles.CreateFrom(Profiles.FreeName(label), settings, {}, nil))
end
function Profiles.Switch(id)
if not Profiles.Exists(id) then
return nil
end
local now = not (InCombatLockdown and InCombatLockdown())
ns.AfterCombat(function()
if not Profiles.Exists(id) then
return
end
if publicID(Store.profile) ~= id then
ns.ChangeProfile(function()
Store.profile = storeID(id)
ns.charDB.profile = Store.profile
record()
end)
end
changed(true)
end)
return now
end
function Profiles.SetCharacter(key, id)
if not Profiles.Exists(id) then
return nil
end
if key == me then
return Profiles.Switch(id)
end
local entry = characters()[key]
if type(entry) ~= "table" then
return nil
end
entry.profile, entry.moved = storeID(id), true
changed(false)
return true
end
function Profiles.Delete(id)
if id == Profiles.DEFAULT or not Profiles.Exists(id) then
return nil
end
local function drop()
if not Profiles.Exists(id) then
return
end
for key, entry in pairs(characters()) do
if type(entry) == "table" and entry.profile == id and key ~= me then
entry.profile, entry.moved = nil, true
end
end
if db().newCharacters == id then
db().newCharacters = nil
end
db().profiles[id] = nil
if next(db().profiles) == nil then
db().profiles = nil
end
changed(false)
end
if Profiles.Current() ~= id then
drop()
return true
end
local now = Profiles.Switch(Profiles.DEFAULT)
ns.AfterCombat(drop)
return now
end
function Profiles.Replace(id, settings, data, preset)
if not Profiles.Exists(id) then
return nil
end
local now = not (InCombatLockdown and InCombatLockdown())
ns.AfterCombat(function()
if not Profiles.Exists(id) then
return
end
if Profiles.Current() == id then
ns.ChangeProfile(function()
fill(id, settings, data, preset)
end)
else
fill(id, settings, data, preset)
end
changed(Profiles.Current() == id)
end)
return now
end
function Profiles.CreateFrom(name, settings, data, preset)
local clean, reason = checkName(name)
if not clean then
return nil, reason
end
local id = Profiles.Create(clean)
fill(id, settings, data, preset)
changed(false)
return id
end
function Profiles.Preset(id)
if not Profiles.Exists(id) then
return nil
end
return Store.Preset(db(), storeID(id))
end
local function snapshot(preset)
local settings = {}
for name, values in pairs(ns.Presets.Resolve(preset)) do
local module = ns.modules[name]
for key, value in pairs(values) do
if value ~= module.defaults[key] then
child(settings, name)[key] = value
end
end
end
return settings
end
Profiles.Snapshot = snapshot
local function link(id, preset)
local root = Store.Root(db(), storeID(id))
local old = Store.Preset(db(), storeID(id))
if not preset and old then
root.settings = type(root.settings) == "table" and root.settings or {}
for name, values in pairs(snapshot(old)) do
local own = child(root.settings, name)
for key, value in pairs(values) do
if own[key] == nil then
own[key] = value
end
end
end
end
if preset or old then
Store.SetPreset(db(), storeID(id), preset)
end
end
function Profiles.SetPreset(id, preset)
if not Profiles.Exists(id) or (preset ~= nil and not ns.Presets.Exists(preset)) then
return nil
end
local now = not (InCombatLockdown and InCombatLockdown())
ns.AfterCombat(function()
if not Profiles.Exists(id) or Profiles.Preset(id) == preset then
return
end
if Profiles.Current() == id then
ns.ChangeProfile(function()
link(id, preset)
end)
else
link(id, preset)
end
changed(Profiles.Current() == id)
end)
return now
end
function Profiles.CreateFromPreset(name, preset)
if not ns.Presets.Exists(preset) then
return nil, format(L.PRESETS_NO_SUCH, tostring(preset))
end
return Profiles.CreateFrom(name, {}, {}, preset)
end
local function count(settings, preset)
if preset and not ns.Presets.Exists(preset) then
preset = nil
end
local resolved = preset and ns.Presets.Resolve(preset) or {}
local on, changedCount = 0, 0
for name, module in pairs(ns.modules or {}) do
if not (module.alwaysOn or module.unavailable) then
local own = type(settings[name]) == "table" and settings[name] or {}
local given = resolved[name] or {}
local enabled = own.enabled
if enabled == nil then
enabled = given.enabled
end
if enabled == nil then
enabled = module.defaults.enabled
end
if enabled and not module.locked then
on = on + 1
end
local keys = {}
for key in pairs(own) do
keys[key] = true
end
for key in pairs(given) do
keys[key] = true
end
for key in pairs(keys) do
local value = own[key]
if value == nil then
value = given[key]
end
local default = module.defaults[key]
if key ~= "enabled" and default ~= nil and type(default) ~= "table" and value ~= default then
changedCount = changedCount + 1
end
end
end
end
return on, changedCount
end
Profiles.CountSettings = count
function Profiles.Summary(id)
local settings, _, preset = contents(id)
return count(settings, preset)
end
function Profiles.UsersText(n)
return format(ns.Text.Plural(L.PROFILES_CHARACTERS, n), n)
end
function Profiles.SwitchAndSay(id)
local now = Profiles.Switch(id)
if now ~= nil then
ns.Print(format(now and L.PROFILES_SWITCHED or L.PROFILES_AFTER_COMBAT, Profiles.Name(id)))
end
end
local function command(rest)
rest = gsub(gsub(rest or "", "^%s+", ""), "%s+$", "")
if rest ~= "" then
local id = Profiles.Find(rest)
if id then
Profiles.SwitchAndSay(id)
else
ns.Print(format(L.PROFILES_NO_SUCH, Profiles.CleanName(rest)))
end
return
end
ns.Print(L.PROFILES_HEADER)
local current = Profiles.Current()
for _, id in ipairs(Profiles.List()) do
ns.PrintLine(format("  %s%s  |cff999999%s|r", id == current and "|cff44dd44>|r " or "  ",
Profiles.Name(id), Profiles.UsersText(#Profiles.Users(id))))
end
end
ns.AddCommand("profiles", "[name]", L.SLASH_PROFILE, command)
ns.AddCommand("profile", "[name]", L.SLASH_PROFILE, command)
