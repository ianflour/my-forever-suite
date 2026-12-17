local _, ns = ...
local ipairs, type, format, tostring = ipairs, type, string.format, tostring
local concat, strsplit, strtrim = table.concat, strsplit, strtrim
local L = ns.L
local function reset(preset, enable, options)
local before = {}
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
if not (module.alwaysOn or module.unavailable) then
for _, option in ipairs(module.options or {}) do
local key = option.key
if type(module.defaults[key]) ~= "table" and not option.cvar then
before[#before + 1] = { module, key, module.db[key] }
end
end
end
end
local Store = ns.Store
Store.SetPreset(ns.db, Store.profile, preset)
local changed = {}
for _, entry in ipairs(before) do
local module, key, was = entry[1], entry[2], entry[3]
local base = ns.BaseValue(module, key)
local overrides = options and options[module.name]
local value = overrides and overrides[key]
if value == nil or type(value) == "table" then
value = base
end
if value == base then
module.db[key] = nil
else
module.db[key] = value
end
if was ~= value then
changed[#changed + 1] = entry
end
end
local wanted = {}
for _, name in ipairs(enable or {}) do
wanted[name] = true
end
ns.switching = true
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
local base = ns.BaseValue(module, "enabled") and true or false
local on = wanted[name] or base
ns.SetEnabled(name, on)
if on == base and not (module.alwaysOn or module.unavailable) then
module.db.enabled = nil
end
end
for _, entry in ipairs(changed) do
local module, key = entry[1], entry[2]
if module.enabled then
ns.OptionChanged(module, key)
end
end
ns.switching = false
for _, name in ipairs(ns.order) do
ns.RefreshSetting(name)
end
end
function ns.ApplyPreset(enable, options)
reset(nil, enable, options)
end
function ns.UsePreset(name)
if not ns.Presets.Exists(name) then
return false
end
reset(name)
return true
end
local commands, commandOrder = {}, {}
function ns.AddCommand(name, usage, description, fn, owner)
if commands[name] then
error("My Forever Suite: /mfs " .. name .. " already exists", 2)
end
commands[name] = { usage = usage, description = description, fn = fn, owner = owner }
commandOrder[#commandOrder + 1] = name
end
local function commandOn(info)
local owner = info and (info.owner and ns.modules[info.owner])
return info and (not owner or owner.enabled) or false
end
local function findModule(query)
query = query:lower()
for _, name in ipairs(ns.order) do
if name:lower() == query and not ns.modules[name].unavailable then
return ns.modules[name]
end
end
end
local function list()
ns.Print(L.SLASH_MODULES)
for _, name in ipairs(ns.order) do
local module = ns.modules[name]
if not (module.alwaysOn or module.unavailable) then
ns.PrintLine(format("  %s  %s  |cff999999%s|r",
ns.StateText(module.db.enabled and not module.locked), name,
module.description))
end
end
end
local booleans = { on = true, off = false, ["true"] = true, ["false"] = false, yes = true,
no = false, ["1"] = true, ["0"] = false }
local function findOption(module, query)
query = query:lower()
for _, option in ipairs(module.options or {}) do
if option.key:lower() == query then
return option
end
end
end
local function describe(module, option)
local value = module.db[option.key]
local kind = ns.OptionKind(option)
if kind == "slider" then
return tostring(value), format("%s-%s", option.min, option.max)
elseif kind == "checkbox" then
return value and "on" or "off", "on, off"
end
local keys = {}
for i, choice in ipairs(option.choices) do
keys[i] = choice[1]
end
return tostring(value), concat(keys, ", ")
end
local function listOptions(module)
ns.Print(format(L.OPTIONS_HEADER, module.name, module.enabled and L.ON or L.OFF,
module.name))
if not module.options or #module.options == 0 then
ns.PrintLine(format("  |cff999999%s|r", L.OPTIONS_NONE))
end
for _, option in ipairs(module.options or {}) do
local value, allowed = describe(module, option)
ns.PrintLine(format("  %s = |cffffd100%s|r  |cff999999%s (%s)%s|r", option.key, value,
option.name, allowed, option.debug and L.OPTIONS_DEBUG or ""))
end
end
local function set(rest, flip)
local moduleName, key, value = strsplit(" ", rest or "", 3)
local module = moduleName and moduleName ~= "" and findModule(moduleName)
if not module then
ns.Print(moduleName and moduleName ~= "" and format(L.NO_MODULE, moduleName)
or L.SET_USAGE)
return
end
if not key or key == "" then
listOptions(module)
return
end
value = value and strtrim(value):lower()
if key:lower() == "enabled" then
if module.alwaysOn then
ns.Print(format(L.MODULE_ALWAYS_ON, module.title or module.name))
return
end
local on = booleans[value or ""]
if on == nil and flip and not value then
on = not module.enabled
end
if on == nil then
ns.Print(format(L.MODULE_STATE_ALLOWED, module.name,
module.enabled and L.ON or L.OFF))
return
end
ns.SetEnabled(module.name, on)
ns.Print(format(L.MODULE_STATE, module.name, module.enabled and L.ON or L.OFF))
return
end
local option = findOption(module, key)
if not option then
ns.Print(format(L.NO_OPTION, module.name, key, module.name))
return
end
local new
local kind = ns.OptionKind(option)
if kind == "slider" then
new = ns.SliderValue(option, value)
elseif kind == "dropdown" then
for _, choice in ipairs(option.choices) do
if choice[1]:lower() == value then
new = choice[1]
end
end
elseif value then
new = booleans[value]
elseif flip then
new = not module.db[option.key]
end
if new == nil then
local current, allowed = describe(module, option)
ns.Print(format(L.OPTION_STATE_ALLOWED, module.name, option.key, current, allowed))
if option.description then
ns.PrintLine(format("  |cff999999%s: %s|r", option.name, option.description))
end
return
end
ns.SetOption(module.name, option.key, new)
ns.Print(format(L.OPTION_STATE, module.name, option.key, (describe(module, option))))
end
SLASH_MYFOREVERSUITE1 = "/mfs"
SLASH_MYFOREVERSUITE2 = "/foreversuite"
SlashCmdList.MYFOREVERSUITE = function(message)
local command, rest = strsplit(" ", strtrim(message or ""), 2)
command = (command or ""):lower()
if commandOn(commands[command]) then
commands[command].fn(rest or "")
elseif commands[command] then
local owner = ns.modules[commands[command].owner]
ns.Print(format(L.COMMAND_NEEDS_MODULE, command, owner.title or owner.name))
elseif command == "toggle" and rest then
set(rest:find(" ") and rest or rest .. " enabled", true)
elseif command == "set" then
set(rest)
elseif command == "options" and rest then
local module = findModule(rest)
if module then
listOptions(module)
else
ns.Print(format(L.NO_MODULE, rest))
end
elseif command == "reset" then
ns.Confirm("RESET_ALL", L.RESET_CONFIRM, function()
ns.AfterCombat(function()
for _, name in ipairs(ns.order) do
ns.SetEnabled(name, false)
end
MyForeverSuiteDB, MyForeverSuiteCharDB = nil, nil
ReloadUI()
end)
end)
elseif command == "list" or command == "help" or not ns.OpenSettings() then
list()
for _, line in ipairs(ns.Commands()) do
ns.PrintLine(format("  %s  |cff999999%s|r", line[1], line[2]))
end
end
end
local function commandLine(command, usage, description, owner)
local text = usage ~= "" and command .. " " .. usage or command
return { text, description, command = command, usage = usage, owner = owner }
end
function ns.Commands()
local lines = {
commandLine("/mfs", "", L.SLASH_OPEN),
commandLine("/mfs list", "", L.SLASH_LIST),
commandLine("/mfs toggle", "<module> [option]", L.SLASH_TOGGLE),
commandLine("/mfs options", "<module>", L.SLASH_OPTIONS),
commandLine("/mfs set", "<module> <option> [value]", L.SLASH_SET),
commandLine("/mfs reset", "", L.SLASH_RESET),
}
lines[1][1] = "/mfs, /foreversuite"
for _, name in ipairs(commandOrder) do
local info = commands[name]
if commandOn(info) then
lines[#lines + 1] = commandLine("/mfs " .. name, info.usage, info.description, info.owner)
end
end
for _, command in ipairs(ns.Slash.List()) do
lines[#lines + 1] = commandLine(command.slash, command.usage, command.description, command.owner)
end
return lines
end
