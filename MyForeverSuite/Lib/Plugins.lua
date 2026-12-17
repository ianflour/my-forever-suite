local addonName, ns = ...
local type, pairs, ipairs, error, setmetatable, match = type, pairs, ipairs, error, setmetatable, string.match
local pcall, tostring, format, huge, min, max = pcall, tostring, string.format, math.huge, math.min, math.max
local select = select
local L = ns.L
local Plugins = {}
ns.Plugins = Plugins
local NAME = "^[%a][%w_]*$"
local handles = setmetatable({}, { __mode = "k" })
local modules = setmetatable({}, { __mode = "k" })
local states = setmetatable({}, { __mode = "k" })
local function fail(message, level)
error(addonName .. ": " .. message, (level or 1) + 1)
end
local function guarded(fn, fallback)
return function(...)
local done, result = false, nil
ns.Call(function(...)
result = fn(...)
done = true
end, ...)
if done then
return result
end
return fallback
end
end
local function finish(ok, ...)
if ok then
return ...
end
local handler = geterrorhandler and geterrorhandler()
if handler then
handler(...)
end
return nil
end
local function safe(fn, ...)
return finish(pcall(fn, ...))
end
local function finite(value)
return type(value) == "number" and value == value and value ~= huge and value ~= -huge
end
local function started()
return ns.db ~= nil
end
local function readOnly(contents, label)
return setmetatable({}, {
__index = contents,
__newindex = function()
error(label .. " is read only", 2)
end,
__metatable = false,
})
end
local DEPTH = 8
local function copyData(value, depth)
local kind = type(value)
if kind == "boolean" or kind == "string" then
return value, true
elseif kind == "number" then
return value, finite(value)
elseif kind ~= "table" or depth > DEPTH then
return nil, false
end
local copy = {}
for key, inner in pairs(value) do
local keyKind = type(key)
if keyKind ~= "string" and not (keyKind == "number" and finite(key)) then
return nil, false
end
local innerCopy, ok = copyData(inner, depth + 1)
if not ok then
return nil, false
end
copy[key] = innerCopy
end
return copy, true
end
local OPTION_FIELDS = {
key = "string", name = "string", description = "string", section = "string", added = "string",
requires = "string", slider = "string", choices = "table", shown = "function",
min = "number", max = "number", step = "number", format = "string",
editMode = "boolean",
}
local function builtOption(option)
local copy = {}
for field in pairs(OPTION_FIELDS) do
copy[field] = option[field]
end
if option.choices then
copy.choices = {}
for i, choice in ipairs(option.choices) do
copy.choices[i] = { choice[1], choice[2] }
end
end
return copy
end
local function copyOption(option, defaults, index)
if type(option) ~= "table" then
fail("option " .. index .. " isn't a table", 4)
end
local copy = {}
for field, kind in pairs(OPTION_FIELDS) do
local value = option[field]
if value ~= nil then
if type(value) ~= kind then
fail("option " .. index .. ": " .. field .. " must be a " .. kind, 4)
end
copy[field] = value
end
end
if copy.shown then
copy.shown = guarded(copy.shown, true)
end
local key = copy.key
if not key or not copy.name then
fail("option " .. index .. " needs a key and a name", 4)
end
local default = defaults[key]
if key == "enabled" or default == nil or type(default) == "table" then
fail("option " .. key .. " needs a default that isn't a table, and can't be \"enabled\"", 4)
end
if copy.choices then
local choices, found = {}, false
for i, choice in ipairs(copy.choices) do
if type(choice) ~= "table" or type(choice[1]) ~= "string" or type(choice[2]) ~= "string" then
fail("option " .. key .. ": each choice is { value, name }, both text", 4)
end
choices[i] = { choice[1], choice[2] }
found = found or choice[1] == default
end
if not found then
fail("option " .. key .. ": its default isn't one of its choices", 4)
end
copy.choices = choices
elseif copy.min or copy.max then
if not (finite(copy.min) and finite(copy.max) and copy.min < copy.max and finite(default)
and default >= copy.min and default <= copy.max) then
fail("option " .. key .. ": a slider needs min under max and a default between them", 4)
end
if copy.step and not (finite(copy.step) and copy.step > 0) then
fail("option " .. key .. ": a slider's step is a number above 0", 4)
end
if copy.format and not pcall(format, copy.format, default) then
fail("option " .. key .. ": its format doesn't take a number", 4)
end
elseif type(default) ~= "boolean" then
fail("option " .. key .. ": a checkbox needs true or false for its default", 4)
end
return copy
end
local function copyOptions(options, defaults)
local copies, keys = {}, {}
for index, option in ipairs(options) do
local copy = copyOption(option, defaults, index)
if keys[copy.key] then
fail("two options are called " .. copy.key, 3)
end
keys[copy.key] = copy
copies[index] = copy
end
for _, copy in ipairs(copies) do
for _, field in ipairs({ "requires", "slider" }) do
if copy[field] and not keys[copy[field]] then
fail("option " .. copy.key .. ": no option called " .. copy[field], 3)
end
end
end
for _, copy in ipairs(copies) do
local up, steps = copy, 0
while up.requires do
up, steps = keys[up.requires], steps + 1
if steps > #copies then
fail("option " .. copy.key .. ": its requires leads back to itself", 3)
end
end
end
return copies
end
local function copyActions(actions)
local copies = {}
for index, action in ipairs(actions) do
if type(action) ~= "table" or type(action.name) ~= "string" or type(action.button) ~= "string"
or type(action.fn) ~= "function" then
fail("button " .. index .. " needs a name, a button text, and a function", 3)
end
copies[index] = { name = action.name, button = action.button, fn = guarded(action.fn),
description = type(action.description) == "string" and action.description or nil,
section = type(action.section) == "string" and action.section or nil,
confirm = type(action.confirm) == "string" and action.confirm or nil }
end
return copies
end
local function copyNotices(notice, own)
local list = notice[1] and notice or { notice }
local copies = { own }
for index, row in ipairs(list) do
if type(row) ~= "table" or type(row.text) ~= "string" then
fail("notice " .. index .. " needs a text", 3)
end
copies[#copies + 1] = { text = row.text,
description = type(row.description) == "string" and row.description or nil,
shown = type(row.shown) == "function" and guarded(row.shown, true) or nil }
end
return copies
end
local FIELDS = {
title = "string", category = "string", added = "string", quickToggle = "string",
options = "table", actions = "table", notice = "table", perCharacter = "table",
oldKeys = "table", oldNames = "table",
OnEnable = "function", OnDisable = "function", OnOptionChanged = "function",
IsAvailable = "function", Problem = "function",
}
local AT_LOAD = { options = true, perCharacter = true, oldKeys = true, oldNames = true }
local QUICK_GROUPS = { loot = true, npcs = true, world = true, nameplates = true, gathering = true,
other = true }
local function setField(handle, key, value)
local module = handles[handle]
local kind = FIELDS[key]
if not kind then
fail("a plugin's module has no \"" .. tostring(key) .. "\" to set", 2)
end
if type(value) ~= kind then
fail(key .. " must be a " .. kind, 2)
end
if kind == "function" then
local run = guarded(value, false)
if key == "OnDisable" then
states[module].OnDisable = run
return
end
module[key] = function(_, ...)
return run(handle, ...)
end
return
end
if started() and AT_LOAD[key] then
fail(key .. " is set while the plugin loads, before PLAYER_LOGIN", 2)
end
if key == "quickToggle" then
if not QUICK_GROUPS[value] then
fail("quickToggle is loot, npcs, world, nameplates, gathering, or other", 2)
end
module.quickToggle = value
elseif key == "oldKeys" then
local keys = {}
for new, old in pairs(value) do
if type(new) ~= "string" or new == "enabled" or module.defaults[new] == nil then
fail("oldKeys names one of the module's defaults, then the name it had", 2)
end
if type(old) ~= "string" or old == "enabled" or module.defaults[old] ~= nil then
fail("oldKeys." .. new .. " is the old name, one the defaults no longer have", 2)
end
keys[new] = old
end
states[module].oldKeys = keys
elseif key == "oldNames" then
local names = {}
for index, old in ipairs(value) do
if type(old) ~= "string" or not match(old, NAME) or old == module.name then
fail("oldNames lists the names the module had before", 2)
end
names[index] = old
end
states[module].oldNames = names
elseif key == "options" then
module.options = copyOptions(value, module.defaults)
elseif key == "actions" then
module.actions = copyActions(value)
elseif key == "notice" then
module.notice = copyNotices(value, module.pluginNotice)
elseif key == "perCharacter" then
local keys = {}
for name, on in pairs(value) do
if type(name) ~= "string" or type(module.defaults[name]) ~= "table" then
fail("perCharacter names defaults that are tables", 2)
end
keys[name] = on and true or nil
end
module.perCharacter = keys
else
module[key] = value
end
end
local views = setmetatable({}, { __mode = "k" })
local function settingsView(module)
local view = views[module]
if view then
return view
end
local defaults = module.defaults
view = setmetatable({}, {
__index = function(_, key)
if module.db and type(key) == "string" and defaults[key] ~= nil then
return module.db[key]
end
return nil
end,
__newindex = function(_, key, value)
local default
if type(key) == "string" then
default = defaults[key]
end
if default == nil then
fail("db has no \"" .. tostring(key) .. "\": a setting is one of the module's defaults", 2)
end
if key == "enabled" then
fail("db.enabled is the player's to set, on the Modules page", 2)
end
if not module.db then
fail("db is there from PLAYER_LOGIN on", 2)
end
if value ~= nil and (type(value) ~= type(default) or type(value) == "number" and not finite(value)) then
fail("db." .. key .. " takes a " .. type(default) .. ", or nil for its default", 2)
end
module.db[key] = value
end,
__metatable = false,
})
views[module] = view
return view
end
local function getField(handle, key)
local module = handles[handle]
if key == "name" then
return module.name
elseif key == "db" then
return module.db and settingsView(module) or nil
elseif key == "enabled" then
return module.enabled and true or false
end
return nil
end
local function listen(module, event, fn)
module:On(event, fn)
return true
end
local function listenUnit(module, event, units, fn)
module:OnUnit(event, units, fn)
return true
end
local function addMethods(handle, module)
local function check(self, ok, usage)
if self ~= handle or not ok then
fail("call it as module:" .. usage, 3)
end
end
function handle.On(self, event, fn)
check(self, type(event) == "string" and type(fn) == "function", "On(event, fn)")
if not module.enabled or not safe(ns.HasEvent, event) then
return false
end
return safe(listen, module, event, fn) or false
end
function handle.OnUnit(self, event, units, fn)
check(self, type(event) == "string" and type(units) == "table" and type(units[1]) == "string"
and (units[2] == nil or type(units[2]) == "string") and units[3] == nil
and type(fn) == "function", "OnUnit(event, { unit, unit2 }, fn)")
if not module.enabled or not safe(ns.HasEvent, event) then
return false
end
return safe(listenUnit, module, event, { units[1], units[2] }, fn) or false
end
local tooltipFns = { OnInfo = {}, OnPrices = {} }
local function onItemTooltip(self, fn, where, usage)
check(self, type(fn) == "function", usage)
local wrapper = tooltipFns[where][fn]
if not wrapper then
local run = guarded(fn)
wrapper = function(tooltip, data)
if module.enabled then
run(tooltip, data)
end
end
tooltipFns[where][fn] = wrapper
end
safe(ns.ItemTooltip[where], wrapper, module)
end
function handle.OnItemInfo(self, fn)
onItemTooltip(self, fn, "OnInfo", "OnItemInfo(fn)")
end
function handle.OnItemPrices(self, fn)
onItemTooltip(self, fn, "OnPrices", "OnItemPrices(fn)")
end
function handle.Hook(self, target, method, fn)
if type(target) == "string" then
check(self, type(method) == "function", "Hook(name, fn) for a global function")
else
check(self, type(target) == "table" and type(method) == "string" and type(fn) == "function",
"Hook(target, method, fn)")
end
safe(module.Hook, module, target, method, fn)
end
function handle.HookScript(self, frame, script, fn)
check(self, (frame == nil or type(frame) == "table") and type(script) == "string"
and type(fn) == "function", "HookScript(frame, script, fn)")
safe(module.HookScript, module, frame, script, fn)
end
function handle.TooltipPostCall(self, kind, fn)
check(self, kind ~= nil and type(fn) == "function", "TooltipPostCall(kind, fn)")
safe(module.TooltipPostCall, module, kind, fn)
end
function handle.Print(self, message)
check(self, type(message) == "string", "Print(message)")
if module.db then
safe(module.Print, module, message)
end
end
end
function Plugins.Register(name, description, defaults, addon)
if type(name) ~= "string" or not match(name, NAME) then
fail("RegisterModule needs a name of letters, digits, and underscores", 2)
end
if type(description) ~= "string" or type(defaults) ~= "table" then
fail("RegisterModule(name, description, defaults)", 2)
end
if started() then
fail("RegisterModule is for the time a plugin loads, before PLAYER_LOGIN", 2)
end
if ns.modules[name] then
fail("there is already a module called " .. name, 2)
end
local own = {}
for key, value in pairs(defaults) do
if type(key) ~= "string" then
fail("a default's key must be text", 2)
end
local copy, ok = copyData(value, 1)
if not ok then
fail("the default " .. key .. " must be true or false, text, a number, or a table of those", 2)
end
own[key] = copy
end
if own.enabled == nil then
own.enabled = false
elseif type(own.enabled) ~= "boolean" then
fail("the default enabled must be true or false", 2)
end
local module = ns.NewModule(name, description, own)
module.plugin = type(addon) == "string" and addon ~= "" and addon or true
module.pluginNotice = {
text = module.plugin == true and L.PLUGIN_NOTICE or L.PLUGIN_NOTICE_ADDON:format(module.plugin),
description = L.PLUGIN_NOTICE_DESC,
}
module.notice = { module.pluginNotice }
local handle = {}
addMethods(handle, module)
local state = { layers = {}, marks = {}, frames = {} }
states[module] = state
function module.OnDisable()
if state.OnDisable then
state.OnDisable(handle)
end
for _, layer in ipairs(state.layers) do
safe(layer.Disable, layer)
end
for _, marks in ipairs(state.marks) do
safe(marks.Disable)
end
for frame in pairs(state.frames) do
safe(ns.EditMode.Unregister, frame)
end
end
handles[handle], modules[module] = module, handle
return setmetatable(handle, { __index = getField, __newindex = setField, __metatable = false })
end
function Plugins.Module(handle)
if handle == nil then
return nil
end
return handles[handle]
end
function Plugins.Remember(db, known)
if type(db.plugins) ~= "table" then
db.plugins = {}
end
for name, module in pairs(ns.modules) do
if module.plugin then
db.plugins[name] = true
end
end
for name in pairs(db.plugins) do
known[name] = true
end
end
local function moveKeys(t, keys, defaults)
if type(t) ~= "table" then
return
end
for new, old in pairs(keys) do
local value = t[old]
if value ~= nil then
if t[new] == nil and type(value) == type(defaults[new]) then
t[new] = value
end
t[old] = nil
end
end
end
function Plugins.Migrate(db, char)
local seen = type(db.plugins) == "table" and db.plugins or {}
local charData = type(char.data) == "table" and char.data or {}
for name, module in pairs(ns.modules) do
local state = states[module]
if state then
for _, old in ipairs(state.oldNames or {}) do
if seen[old] and not ns.modules[old] then
ns.Store.Rename(db, { [old] = name })
if charData[old] ~= nil and charData[name] == nil then
charData[name] = charData[old]
end
charData[old] = nil
end
end
if state.oldKeys then
for _, root in ipairs(ns.Store.Roots(db)) do
moveKeys(type(root.settings) == "table" and root.settings[name], state.oldKeys,
module.defaults)
moveKeys(type(root.data) == "table" and root.data[name], state.oldKeys, module.defaults)
end
moveKeys(charData[name], state.oldKeys, module.defaults)
end
end
end
end
local function ownerAtLoad(handle, what)
local module = Plugins.Module(handle)
if not module then
fail(what .. " needs your module, as RegisterModule returned it", 3)
end
if started() then
fail(what .. " is made once, while the plugin loads (before PLAYER_LOGIN), not in OnEnable", 3)
end
return module
end
local function startTimer(timer, seconds, fn)
timer:Start(seconds, fn)
return true
end
local function newTimer(module)
local timer = ns.Frames.Timer(module)
local wrapper
local function check(self, ok, usage)
if self ~= wrapper or not ok then
fail("call it as timer:" .. usage, 3)
end
end
wrapper = readOnly({
Start = function(self, seconds, fn)
check(self, finite(seconds) and seconds >= 0 and type(fn) == "function", "Start(seconds, fn)")
if not module.enabled then
return false
end
return safe(startTimer, timer, seconds, guarded(fn)) or false
end,
Cancel = function(self)
check(self, true, "Cancel()")
safe(timer.Cancel, timer)
end,
IsPending = function(self)
check(self, true, "IsPending()")
return safe(timer.IsPending, timer) or false
end,
}, "a plugin's timer")
return wrapper
end
local SIZE_MIN, SIZE_MAX = 4, 128
local function copyLine(line)
if type(line) == "string" then
return line
end
if type(line) ~= "table" or type(line[1]) ~= "string" then
return nil
end
local color = line[2]
if type(color) ~= "table" or not (finite(color.r) and finite(color.g) and finite(color.b)) then
return line[1]
end
return { line[1], { r = color.r, g = color.g, b = color.b },
right = type(line.right) == "string" and line.right or nil }
end
local function copyLines(lines)
local copies = {}
if type(lines) == "table" then
for _, line in ipairs(lines) do
copies[#copies + 1] = copyLine(line)
end
end
return copies
end
local CLICKS = { "click", "ctrlClick", "shiftClick" }
local TEXTS = { "title", "kind", "clickHint", "shiftHint" }
local function copyIcon(x, y, info)
if not (finite(x) and finite(y)) then
return nil, "x and y are numbers"
end
if type(info) ~= "table" then
return nil, "info is a table"
end
local atlas, texture = info.atlas, info.texture
if type(atlas) ~= "string" and type(texture) ~= "string" and not finite(texture) then
return nil, "info needs an atlas or a texture"
end
if not finite(info.size) then
return nil, "info.size is a number"
end
local icon = {
atlas = type(atlas) == "string" and atlas or nil,
size = max(SIZE_MIN, min(SIZE_MAX, info.size)),
desaturated = info.desaturated and true or false,
round = info.round and true or nil,
waypoint = info.waypoint and true or nil,
}
if not icon.atlas then
icon.texture = texture
end
for _, field in ipairs(TEXTS) do
local value = info[field]
if value ~= nil and type(value) ~= "string" then
return nil, "info." .. field .. " is text"
end
icon[field] = value
end
if not icon.title then
return nil, "info needs a title"
end
local color = info.color
if color ~= nil then
if type(color) ~= "table" or not (finite(color[1]) and finite(color[2]) and finite(color[3])) then
return nil, "info.color is { r, g, b }"
end
icon.color = { color[1], color[2], color[3] }
end
if info.alpha ~= nil then
if not finite(info.alpha) then
return nil, "info.alpha is a number"
end
icon.alpha = max(0, min(1, info.alpha))
end
local lines = info.lines
if type(lines) == "function" then
local run = guarded(lines)
icon.lines = function()
return copyLines(run(info))
end
elseif lines ~= nil then
if type(lines) ~= "table" then
return nil, "info.lines is a list, or a function giving one"
end
icon.lines = copyLines(lines)
end
for _, field in ipairs(CLICKS) do
local fn = info[field]
if fn ~= nil then
if type(fn) ~= "function" then
return nil, "info." .. field .. " is a function"
end
local run = guarded(fn)
icon[field] = function(pin, button)
run({ x = x, y = y, mapID = pin.mapID, info = info }, button)
end
end
end
return icon
end
local FILTER_ORDER = 100
local function toggleKey(module, key, what)
if type(key) ~= "string" or key == "enabled" or type(module.defaults[key]) ~= "boolean" then
fail(what .. " is one of the module's defaults that is true or false", 5)
end
return key
end
local function copyFilter(module, filter)
if type(filter) ~= "table" or type(filter.name) ~= "string" then
fail("NewMapLayer's filter is { name, key, kinds }", 4)
end
local copy = { name = filter.name, key = toggleKey(module, filter.key, "filter.key"), kinds = {} }
if filter.kinds ~= nil and type(filter.kinds) ~= "table" then
fail("filter.kinds is a list of { name, key }", 4)
end
for index, kind in ipairs(filter.kinds or {}) do
if type(kind) ~= "table" or type(kind.name) ~= "string" then
fail("filter.kinds is a list of { name, key }", 4)
end
copy.kinds[index] = { name = kind.name, key = toggleKey(module, kind.key, "a kind's key") }
end
return copy
end
local function newLayer(module, fill, filter)
filter = filter ~= nil and copyFilter(module, filter) or nil
local run = guarded(fill)
local layer = ns.MapPins.New(function(mapID, add)
local open = true
run(mapID, function(x, y, info)
if not open then
fail("add is for inside fill", 2)
end
local icon, problem = copyIcon(x, y, info)
if not icon then
fail("add(x, y, info): " .. problem, 2)
end
safe(add, x, y, icon)
end)
open = false
end)
local layers = states[module].layers
layers[#layers + 1] = layer
local function show()
if module.enabled and (not filter or module.db[filter.key]) then
safe(layer.Enable, layer)
return true
end
safe(layer.Disable, layer)
return false
end
if filter then
local kinds = {}
for index, kind in ipairs(filter.kinds) do
kinds[index] = {
name = kind.name,
get = function() return module.db[kind.key] end,
set = function(on)
ns.SetOption(module.name, kind.key, on and true or false)
safe(layer.Refresh, layer)
end,
}
end
safe(ns.WorldMap.AddFilter, FILTER_ORDER, function()
return module.enabled and true or false
end, function(root)
ns.WorldMap.FilterLayer(root, filter.name, function()
return module.db[filter.key]
end, function(on)
ns.SetOption(module.name, filter.key, on and true or false)
show()
end, kinds)
end)
end
local wrapper
local function check(self, usage)
if self ~= wrapper then
fail("call it as layer:" .. usage, 3)
end
end
wrapper = readOnly({
Enable = function(self)
check(self, "Enable()")
return show()
end,
Disable = function(self)
check(self, "Disable()")
safe(layer.Disable, layer)
end,
Refresh = function(self)
check(self, "Refresh()")
safe(layer.Refresh, layer)
end,
}, "a plugin's map layer")
return wrapper
end
local MARK_PLACES = { "bags", "bank", "merchant", "auction", "loot" }
local MARK_LOOK = { size = 14, corner = "TOPLEFT", padding = 1 }
local MARK_CORNERS = { TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }
local function newMarks(module, test, look)
if type(look) ~= "table" or (type(look.atlas) ~= "string" and type(look.texture) ~= "string"
and not finite(look.texture)) then
fail("NewItemMarks(test, module, look): look needs an atlas or a texture", 3)
end
local color = look.color
if color ~= nil and (type(color) ~= "table"
or not (finite(color[1]) and finite(color[2]) and finite(color[3]))) then
fail("NewItemMarks: look.color is { r, g, b }", 3)
end
local atlas = type(look.atlas) == "string" and look.atlas or nil
local texture, r, g, b = look.texture, color and color[1], color and color[2], color and color[3]
local run = guarded(test, false)
local ItemButtons = ns.ItemButtons
local active = false
local marks = ItemButtons.Overlays(function(icon)
local mark = icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 7)
if atlas then
mark:SetAtlas(atlas)
else
mark:SetTexture(texture)
end
if r then
mark:SetVertexColor(r, g, b)
end
return mark
end)
local function setting(key, ok)
local value = module.db[key]
if value == nil or not ok(value) then
return MARK_LOOK[key]
end
return value
end
local function place()
return {
size = setting("size", finite),
corner = setting("corner", function(value) return MARK_CORNERS[value] end),
padding = setting("padding", finite),
}
end
local walk = ItemButtons.Walk(module, function(icon, link, where)
if not icon then
return
end
local mark = marks:Set(icon, link and run(link, where))
if mark then
ItemButtons.PlaceMark(mark, icon, place())
end
end, { shows = function(where)
return active and module.db[where] ~= false
end })
local function refresh()
walk:Refresh()
end
local refreshSoon = ns.Frames.Coalesce(function()
if active then
refresh()
end
end, 0.5, module)
local function onItemInfo()
if active and ItemButtons.MerchantShown() then
refreshSoon()
end
end
local function hook()
walk:Hook()
module:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
refresh()
end
local function disable()
active = false
walk:Stop()
marks:HideAll()
end
local list = states[module].marks
list[#list + 1] = { Disable = disable }
local wrapper
local function check(self, usage)
if self ~= wrapper then
fail("call it as marks:" .. usage, 3)
end
end
wrapper = readOnly({
Enable = function(self)
check(self, "Enable()")
if not module.enabled then
return false
end
active = true
safe(hook)
return true
end,
Disable = function(self)
check(self, "Disable()")
safe(disable)
end,
Refresh = function(self)
check(self, "Refresh()")
if active then
safe(refresh)
end
end,
}, "a plugin's item marks")
return wrapper
end
local function placedFromSettings(module)
local defaults = module.defaults
return finite(defaults.x) and finite(defaults.y) and finite(defaults.scale)
and defaults.scale >= 50 and defaults.scale <= 200
end
local function isProtected(frame)
return frame:IsProtected()
end
local LINE_COLORS = { gray = true, white = true, gold = true }
local function lineColor(color, usage)
if color == nil then
return "white"
elseif LINE_COLORS[color] then
return color
elseif type(color) == "table" and finite(color[1]) and finite(color[2]) and finite(color[3]) then
return { color[1], color[2], color[3] }
end
fail("ItemTooltip." .. usage .. ": color is gray, white, gold, or { r, g, b }", 3)
end
local function lineAlign(align, usage)
if align == nil then
return "right"
elseif align ~= "right" and align ~= "inline" then
fail("ItemTooltip." .. usage .. ": align is right or inline", 3)
end
return align
end
local function texts(usage, ...)
for i = 1, select("#", ...) do
if type((select(i, ...))) ~= "string" then
fail("Options." .. usage, 3)
end
end
end
local function pick(library, names, label, checks)
local contents = {}
for _, name in ipairs(names) do
contents[name] = checks and checks[name] or function(...)
return safe(ns[library][name], ...)
end
end
return readOnly(contents, label)
end
local function lineText(value, usage)
if type(value) == "number" then
return tostring(value)
elseif type(value) ~= "string" then
fail("Tooltip." .. usage, 3)
end
return value
end
local readyFns = setmetatable({}, { __mode = "kv" })
local kit
function Plugins.Kit()
if kit then
return kit
end
kit = readOnly({
AfterCombat = function(fn)
if type(fn) ~= "function" then
fail("AfterCombat(fn)", 2)
end
safe(ns.AfterCombat, guarded(fn))
end,
Coalesce = function(fn, delay, handle)
if type(fn) ~= "function" or delay ~= nil and not (finite(delay) and delay >= 0) then
fail("Coalesce(fn, delay, module)", 2)
end
local module = ownerAtLoad(handle, "Coalesce")
local queue, cancel = ns.Frames.Coalesce(guarded(fn), delay, module)
return function()
if module.enabled then
safe(queue)
end
end, function()
safe(cancel)
end
end,
Timer = function(handle)
return newTimer(ownerAtLoad(handle, "Timer"))
end,
HasEvent = function(event)
return type(event) == "string" and safe(ns.HasEvent, event) or false
end,
IsReadable = ns.IsReadable,
IsText = ns.IsText,
IsNumber = ns.IsNumber,
NewMapLayer = function(fill, handle, filter)
if type(fill) ~= "function" then
fail("NewMapLayer(fill, module, filter)", 2)
end
return newLayer(ownerAtLoad(handle, "NewMapLayer"), fill, filter)
end,
NewItemMarks = function(test, handle, look)
if type(test) ~= "function" then
fail("NewItemMarks(test, module, look)", 2)
end
return newMarks(ownerAtLoad(handle, "NewItemMarks"), test, look)
end,
ItemTooltip = readOnly({
AddInfo = function(tooltip, label, text, color, align)
if type(tooltip) ~= "table" or type(label) ~= "string"
or (type(text) ~= "string" and not finite(text)) then
fail("ItemTooltip.AddInfo(tooltip, label, text, color, align)", 2)
end
safe(ns.ItemTooltip.AddInfo, tooltip, label, tostring(text), lineAlign(align, "AddInfo"),
lineColor(color, "AddInfo"))
end,
AddPrice = function(tooltip, data, label, copper, align)
if type(tooltip) ~= "table" or type(data) ~= "table" or type(label) ~= "string"
or not (finite(copper) and copper >= 0) then
fail("ItemTooltip.AddPrice(tooltip, data, label, copper, align)", 2)
end
safe(ns.ItemTooltip.AddPrice, tooltip, data, label, copper, "stack",
lineAlign(align, "AddPrice"), "gray")
end,
ItemID = function(data)
return type(data) == "table" and safe(ns.ItemTooltip.ItemID, data) or nil
end,
}, "the kit's ItemTooltip"),
EditMode = readOnly({
Register = function(handle, frame, label, apply, onChange)
local module = Plugins.Module(handle)
if not module or type(frame) ~= "table" or type(frame.SetPoint) ~= "function"
or type(label) ~= "string" or type(apply) ~= "function"
or (onChange ~= nil and type(onChange) ~= "function") then
fail("EditMode.Register(module, frame, label, apply, onChange)", 2)
end
if not placedFromSettings(module) then
fail("EditMode.Register needs the defaults x, y, and scale (50 to 200)", 2)
end
if safe(isProtected, frame) ~= false then
fail("EditMode.Register is for a frame of your own that isn't protected", 2)
end
if not module.enabled then
return false
end
states[module].frames[frame] = true
safe(ns.EditMode.RegisterModule, module, frame, label, guarded(apply),
onChange and guarded(onChange) or nil)
return true
end,
Place = function(frame, x, y)
if type(frame) ~= "table" or not (finite(x) and finite(y)) then
fail("EditMode.Place(frame, x, y)", 2)
end
safe(ns.EditMode.Place, frame, x, y)
end,
IsActive = function()
return safe(ns.EditMode.IsActive) and true or false
end,
}, "the kit's EditMode"),
Options = readOnly({
Sound = function(key, description, requires)
texts("Sound(key, description, requires)", key, description, requires or "")
return builtOption(ns.Sounds.Option(key, description, { requires = requires }))
end,
Key = function(key, name, description)
texts("Key(key, name, description)", key, name, description)
return builtOption(ns.Keys.Option(key, name, description))
end,
Chat = function(description)
texts("Chat(description)", description)
return builtOption(ns.ChatOption(description))
end,
MarkCorner = function(description)
texts("MarkCorner(description)", description)
return builtOption(ns.ItemButtons.CornerOption(description))
end,
MarkSize = function(name, description)
texts("MarkSize(name, description)", name, description)
return builtOption(ns.ItemButtons.SizeOption(name, description))
end,
MarkPadding = function()
return builtOption(ns.ItemButtons.PaddingOption())
end,
MarkPlace = function(place, description)
texts("MarkPlace(place, description)", place, description)
local known = false
for _, name in ipairs(MARK_PLACES) do
known = known or name == place
end
if not known then
fail("Options.MarkPlace: place is bags, bank, merchant, auction, or loot", 2)
end
return builtOption(ns.ItemButtons.PlaceOption(place, description))
end,
MapIconSize = function(key)
texts("MapIconSize(key)", key)
return builtOption(ns.MapPins.SizeOption(key))
end,
MapIconOpacity = function(key)
texts("MapIconOpacity(key)", key)
return builtOption(ns.MapPins.OpacityOption(key))
end,
MapOnContinents = function(key)
texts("MapOnContinents(key)", key)
return builtOption(ns.MapPins.ContinentOption(key))
end,
}, "the kit's Options"),
PlaySound = function(key)
if type(key) == "string" then
safe(ns.Sounds.Play, key)
end
end,
IsKeyDown = function(key)
return type(key) == "string" and safe(ns.Keys.IsDown, key) or false
end,
SetWaypoint = function(map, x, y, name)
if not (finite(x) and finite(y)) then
return false, "range"
elseif not finite(map) then
return false, "zone"
end
return safe(ns.WorldMap.SetWaypoint, map, x, y, type(name) == "string" and name or nil)
end,
IsContinent = function(info, cosmic)
return type(info) == "table" and safe(ns.WorldMap.IsContinent, info, cosmic) or false
end,
Tooltip = pick("MapTooltip", { "Note", "Detail", "Pair" }, "the kit's Tooltip", {
Note = function(text)
return safe(ns.MapTooltip.Note, lineText(text, "Note(text)"))
end,
Detail = function(text)
return safe(ns.MapTooltip.Detail, lineText(text, "Detail(text)"))
end,
Pair = function(label, value)
return safe(ns.MapTooltip.Pair, lineText(label, "Pair(label, value)"),
lineText(value, "Pair(label, value)"))
end,
}),
QuestieDB = pick("QuestieDB", { "Status", "IsAvailable", "IsReady", "OnReady", "Cancel", "Ids",
"IdsByName", "Quest", "QuestsUnlockedBy", "QuestsLeadingTo", "Npc", "Item", "Object", "UiMapID" },
"the kit's QuestieDB", {
OnReady = function(fn)
if type(fn) ~= "function" then
fail("QuestieDB.OnReady(fn)", 2)
end
local run = readyFns[fn] or guarded(fn)
readyFns[fn] = run
safe(ns.QuestieDB.OnReady, run)
end,
Cancel = function(fn)
local run = fn ~= nil and readyFns[fn]
if run then
safe(ns.QuestieDB.Cancel, run)
end
end,
}),
}, "the plugin kit")
return kit
end
