local _, ns = ...
local ipairs, pairs, type, error, tostring, setmetatable = ipairs, pairs, type, error, tostring,
setmetatable
local L = ns.L
local Presets = {}
ns.Presets = Presets
local registry = {}
local order = {}
function Presets.Register(name, info)
if type(name) ~= "string" or not name:match("^[%l%d_]+$") then
error("My Forever Suite: a preset's name is a lowercase key, not " .. tostring(name), 2)
elseif registry[name] then
error("My Forever Suite: a preset called " .. name .. " already exists", 2)
elseif type(info) ~= "table" or type(info.title) ~= "string" then
error("My Forever Suite: preset " .. name .. " needs a title", 2)
elseif info.extends ~= nil and not registry[info.extends] then
error("My Forever Suite: preset " .. name .. " extends " .. tostring(info.extends)
.. ", which isn't registered before it", 2)
end
registry[name] = { name = name, title = info.title, description = info.description,
extends = info.extends }
order[#order + 1] = name
return name
end
function Presets.Exists(name)
return type(name) == "string" and registry[name] ~= nil
end
function Presets.List()
local list = {}
for i, name in ipairs(order) do
list[i] = name
end
return list
end
function Presets.Title(name)
local preset = Presets.Exists(name) and registry[name]
return preset and preset.title or nil
end
function Presets.Description(name)
local preset = Presets.Exists(name) and registry[name]
return preset and preset.description or nil
end
function Presets.Chain(name)
local chain, seen = {}, {}
local preset = Presets.Exists(name) and registry[name]
while preset and not seen[preset.name] do
seen[preset.name] = true
chain[#chain + 1] = preset.name
preset = preset.extends and registry[preset.extends]
end
return chain
end
local function presetModule(moduleName)
local module = ns.modules and ns.modules[moduleName]
if not module or module.alwaysOn or module.unavailable then
return nil
end
return module
end
local settableKeys = setmetatable({}, { __mode = "k" })
local function settable(module, key)
local known = settableKeys[module]
if known and known[key] ~= nil then
return known[key]
end
local default = module.defaults and module.defaults[key]
local fine = default ~= nil and type(default) ~= "table"
for _, option in ipairs(fine and module.options or {}) do
if option.key == key then
fine = not option.cvar
end
end
known = known or {}
settableKeys[module] = known
known[key] = fine
return fine
end
function Presets.Enabled(name, moduleName)
local module = presetModule(moduleName)
if not module or module.locked then
return nil
end
local own = module.presets
if type(own) ~= "table" then
return nil
end
local preset, steps = Presets.Exists(name) and registry[name], #order
while preset and steps > 0 do
local part = own[preset.name]
if type(part) == "table" and type(part.enabled) == "boolean" then
return part.enabled
end
preset, steps = preset.extends and registry[preset.extends], steps - 1
end
return nil
end
function Presets.Value(name, moduleName, key)
if key == "enabled" then
return Presets.Enabled(name, moduleName)
end
local module = presetModule(moduleName)
local own = module and module.presets
if type(own) ~= "table" then
return nil
end
local preset, steps = Presets.Exists(name) and registry[name], #order
while preset and steps > 0 do
local part = own[preset.name]
local options = type(part) == "table" and part.options
local value
if type(options) == "table" then
value = options[key]
end
if value ~= nil then
if type(value) == "table" or not settable(module, key) then
return nil
end
return value
end
preset, steps = preset.extends and registry[preset.extends], steps - 1
end
return nil
end
function Presets.Resolve(name)
local out = {}
if not Presets.Exists(name) then
return out
end
local chain = Presets.Chain(name)
for _, moduleName in ipairs(ns.order or {}) do
local module = ns.modules[moduleName]
local own = type(module.presets) == "table" and module.presets
if own then
local keys = { enabled = true }
for _, level in ipairs(chain) do
local part = own[level]
for key in pairs(type(part) == "table" and type(part.options) == "table" and part.options or {}) do
keys[key] = true
end
end
for key in pairs(keys) do
local value = Presets.Value(name, moduleName, key)
if value ~= nil then
out[moduleName] = out[moduleName] or {}
out[moduleName][key] = value
end
end
end
end
return out
end
function Presets.Flat(name)
local resolved = Presets.Resolve(name)
local enables, options = {}, {}
for _, moduleName in ipairs(ns.order or {}) do
local values = resolved[moduleName]
if values then
if values.enabled == true then
enables[#enables + 1] = moduleName
end
for key, value in pairs(values) do
if key ~= "enabled" then
options[moduleName] = options[moduleName] or {}
options[moduleName][key] = value
end
end
end
end
return enables, options
end
local function showMenu(onPick)
ns.Menus.Open(nil, function(_, root)
for _, name in ipairs(order) do
local button = root:CreateButton(registry[name].title, function()
onPick(name)
end)
local description = registry[name].description
if description and button and button.SetTooltip then
button:SetTooltip(function(tooltip)
tooltip:SetText(registry[name].title)
tooltip:AddLine(description, 1, 1, 1, true)
end)
end
end
end)
end
function Presets.Buttons(room, onPick)
local buttons = {}
if #order <= room then
for i, name in ipairs(order) do
buttons[i] = { text = registry[name].title, fn = function() onPick(name) end }
end
elseif room > 0 then
buttons[1] = { text = L.PRESETS_MORE, fn = function() showMenu(onPick) end }
end
return buttons
end
function Presets.Mention()
if #order == 1 then
return registry[order[1]].title
end
return L.PRESETS_A_PRESET
end
Presets.Register("developer", { title = L.DEFAULTS_DEVELOPER, description = L.PRESETS_DEVELOPER_DESC })
