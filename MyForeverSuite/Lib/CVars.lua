local _, ns = ...
local type, pairs, ipairs, next, tonumber, C_CVar = type, pairs, ipairs, next, tonumber, C_CVar
local strlower, sort = string.lower, table.sort
local CVars = {}
ns.CVars = CVars
local function find(names)
if type(names) == "string" then
names = { names }
end
for i = 1, #names do
if C_CVar.GetCVar(names[i]) ~= nil then
return names[i]
end
end
end
function CVars.IsOn(names)
local name = find(names)
return name ~= nil and C_CVar.GetCVar(name) == "1"
end
function CVars.OffNotice(module, names, text, description)
return {
text = text,
description = description,
button = ns.L.SETTINGS_TURN_ON,
fn = function()
local name = find(names)
if name then
CVars.Apply(name, "1")
end
end,
shown = function()
return module.db.enabled and find(names) ~= nil and not CVars.IsOn(names)
end,
}
end
function CVars.Set(saved, names, value)
ns.AfterCombat(function()
local name = find(names)
if not name then
return
end
local current = C_CVar.GetCVar(name)
if current ~= value then
if saved[name] == nil then
saved[name] = current
end
C_CVar.SetCVar(name, value)
end
end)
end
function CVars.Apply(name, value, done)
ns.AfterCombat(function()
local ok = false
if C_CVar.GetCVar(name) ~= nil then
ok = C_CVar.SetCVar(name, value) ~= false
end
if done then
done(ok)
end
end)
end
function CVars.Same(value, wanted)
if value == wanted then
return true
end
local a, b = tonumber(value), tonumber(wanted)
return a ~= nil and a == b
end
function CVars.Hold(name, value, done)
ns.AfterCombat(function()
local now = C_CVar.GetCVar(name)
local result
if now == nil then
result = "missing"
elseif CVars.Same(now, value) then
result = "held"
elseif C_CVar.SetCVar(name, value) == false then
result = "refused"
else
now = C_CVar.GetCVar(name)
result = CVars.Same(now, value) and "set" or "kept"
end
if done then
done(result, now)
end
end)
end
function CVars.Bind(module, map)
CVars.Track(module)
local bound = {}
function bound.Apply(key)
local names = map[key]
if not names then
return
end
if module.db[key] then
CVars.Set(module.db.saved, names, "1")
else
CVars.Restore(module.db.saved, names)
end
end
function bound.ApplyAll()
for key in pairs(map) do
bound.Apply(key)
end
end
function bound.Restore()
CVars.RestoreAll(module.db.saved)
end
return bound
end
function CVars.Restore(saved, names)
ns.AfterCombat(function()
local name = find(names)
if name and saved[name] ~= nil then
C_CVar.SetCVar(name, saved[name])
saved[name] = nil
end
end)
end
function CVars.RestoreAll(saved)
ns.AfterCombat(function()
for name, value in pairs(saved) do
C_CVar.SetCVar(name, value)
saved[name] = nil
end
end)
end
local tracked = {}
function CVars.Track(module)
tracked[#tracked + 1] = module
end
local function heldKey(saved, name)
if type(saved) ~= "table" then
return nil
end
if saved[name] ~= nil then
return name
end
local wanted = strlower(name)
for key in pairs(saved) do
if type(key) == "string" and strlower(key) == wanted then
return key
end
end
end
function CVars.Own(name)
for _, module in pairs(tracked) do
local saved = module.db and module.db.saved
local key = heldKey(saved, name)
if key then
return saved[key]
end
end
return C_CVar.GetCVar(name)
end
function CVars.SetOwn(name, value)
local held = false
for _, module in pairs(tracked) do
local saved = module.db and module.db.saved
local key = heldKey(saved, name)
if key then
saved[key] = value
held = true
end
end
return held
end
function CVars.Choose(name, value, done)
ns.AfterCombat(function()
for _, module in pairs(tracked) do
local saved = module.db and module.db.saved
local key = heldKey(saved, name)
if key then
saved[key] = nil
end
end
CVars.Apply(name, value, done)
end)
end
function CVars.Snapshot(list)
local values = {}
for _, cvar in ipairs(list) do
if cvar.value ~= nil and not CVars.Same(cvar.value, cvar.default) then
values[strlower(cvar.name)] = cvar.value
end
end
return values
end
function CVars.SavedValue(values, name, default)
local value = values[strlower(name)]
if value == nil then
return default
end
return value
end
function CVars.Changes(values, list)
local changes = {}
for _, cvar in ipairs(list) do
local saved = CVars.SavedValue(values, cvar.name, cvar.default)
if saved ~= nil and cvar.value ~= nil and not CVars.Same(cvar.value, saved) then
changes[#changes + 1] = { name = cvar.name, now = cvar.value, saved = saved }
end
end
sort(changes, function(a, b) return strlower(a.name) < strlower(b.name) end)
return changes
end
local function restoreLeftovers()
ns.Off("PLAYER_ENTERING_WORLD", restoreLeftovers)
for _, module in pairs(tracked) do
local saved = module.db and module.db.saved
if not module.enabled and type(saved) == "table" and next(saved) ~= nil then
CVars.RestoreAll(saved)
end
end
end
ns.On("PLAYER_ENTERING_WORLD", restoreLeftovers)
