local _, ns = ...
local pairs, ipairs, type, format, sort, pcall, _G = pairs, ipairs, type, string.format, table.sort, pcall, _G
local Slash = {}
ns.Slash = Slash
local added = {}
local warned = {}
-- Every suite macro made so far (name, icon, body, what), for the suite's hotbar and the minimap
-- icon's menu, and who to tell when that list or the slash commands change.
Slash.macros = {}
local listeners = {}
function Slash.OnChange(fn)
listeners[#listeners + 1] = fn
end
function Slash.Changed()
for _, listener in ipairs(listeners) do
pcall(listener)
end
end
local ready = false
ns.On("PLAYER_ENTERING_WORLD", function()
ready = true
end)
local function taken(slash, key)
slash = slash:upper()
local hash = _G.hash_SlashCmdList
if type(hash) == "table" and hash[slash] ~= nil then
return true
end
for name in pairs(SlashCmdList) do
if name ~= key then
local i = 1
local text = _G["SLASH_" .. name .. i]
while text do
if type(text) == "string" and text:upper() == slash then
return true
end
i = i + 1
text = _G["SLASH_" .. name .. i]
end
end
end
return false
end
-- The module whose file is calling (its pack folder's name), or nil for the core.
local function caller()
local stack = _G.debugstack and _G.debugstack(2, 12, 0)
return type(stack) == "string" and stack:match("MyForeverSuite_(%w+)[/\\]") or nil
end
Slash.Caller = caller
function Slash.Add(key, slash, fn, help, owner)
if added[key] then
return
end
if taken(slash, key) then
if ready and not warned[slash] then
warned[slash] = true
ns.Print(format(ns.L.SLASH_TAKEN, slash))
end
return
end
_G["SLASH_" .. key .. "1"] = slash
SlashCmdList[key] = fn
added[key] = { slash = slash, help = help, owner = owner or caller() }
Slash.Changed()
end
function Slash.List()
local list = {}
for _, command in pairs(added) do
local help = command.help
if help then
list[#list + 1] = {
slash = command.slash, usage = help.usage or "",
description = help.description, owner = help.owner,
}
end
end
sort(list, function(a, b) return a.slash < b.slash end)
return list
end
-- Every slash command the suite has added: { slash, help } (help as given: text or a table).
function Slash.Commands()
local list = {}
for _, command in pairs(added) do
list[#list + 1] = { slash = command.slash, help = command.help, owner = command.owner }
end
sort(list, function(a, b) return a.slash < b.slash end)
return list
end
function Slash.Remove(key, slash)
if not added[key] then
return
end
SlashCmdList[key] = nil
_G["SLASH_" .. key .. "1"] = nil
local hash = _G.hash_SlashCmdList
if type(hash) == "table" then
hash[slash:upper()] = nil
end
added[key] = nil
Slash.Changed()
end
-- A general macro that runs a slash command, made (or brought up to date) and put on the cursor
-- to drop on an action bar. Macros can't be made or picked up in combat.
function Slash.PickupMacro(name, icon, body)
if InCombatLockdown() then
ns.Frames.ErrorMessage(ns.L.SLASH_MACRO_COMBAT)
return false
end
local index = GetMacroIndexByName(name)
if not (index and index > 0) then
local ok, made = pcall(CreateMacro, name, icon, body, nil)
if not (ok and made) then
ns.Frames.ErrorMessage(format(ns.L.SLASH_MACRO_FAILED, name))
return false
end
index = GetMacroIndexByName(name)
elseif GetMacroBody(index) ~= body then
EditMacro(index, name, icon, body)
end
if not (index and index > 0) then
return false
end
PickupMacro(index)
return true
end
-- The handler a macro body like "/mfs layout" runs, and the text after the command.
function Slash.Handler(body)
local command, rest = (body or ""):match("^%s*(/%S+)%s*(.-)%s*$")
if not command then
return nil
end
local upper = command:upper()
local hash = _G.hash_SlashCmdList
local fn = type(hash) == "table" and hash[upper]
if type(fn) == "function" then
return fn, rest
end
for key, handler in pairs(SlashCmdList) do
local i = 1
local text = _G["SLASH_" .. key .. i]
while type(text) == "string" and i <= 9 do
if text:upper() == upper then
return handler, rest
end
i = i + 1
text = _G["SLASH_" .. key .. i]
end
end
return nil
end
-- The suite macros whose commands work right now (their module is on), sorted by label: each
-- { name, label, icon, iconPath, body, what }.
function Slash.Available()
local list = {}
for _, macro in ipairs(Slash.macros) do
if Slash.Handler(macro.body) then
local icon = macro.icon
list[#list + 1] = {
name = macro.name, icon = icon, body = macro.body, what = macro.what, owner = macro.owner,
label = (macro.name:gsub("%s*%-%s*MFS$", "")),
iconPath = (type(icon) == "number" or tostring(icon):find("\\", 1, true)) and icon
.. "" or ("Interface\\Icons\\" .. tostring(icon)),
}
end
end
sort(list, function(a, b) return a.label < b.label end)
return list
end
-- Runs a macro body's slash command directly, the way typing it would.
function Slash.Run(body)
local fn, rest = Slash.Handler(body)
if not fn then
return false
end
fn(rest, nil)
return true
end
-- A module action that puts such a macro on the cursor: what (shown in its description, such as
-- "the timetable") and the macro's name, icon and text.
function Slash.MacroAction(what, name, icon, body)
local known
for _, macro in ipairs(Slash.macros) do
if macro.name == name then
known = macro
end
end
if not known then
Slash.macros[#Slash.macros + 1] = { name = name, icon = icon, body = body, what = what, owner = caller() }
Slash.Changed()
end
return {
name = ns.L.SLASH_MACRO, button = ns.L.SLASH_MACRO_BUTTON,
description = format(ns.L.SLASH_MACRO_DESC, what, body, name),
fn = function() Slash.PickupMacro(name, icon, body) end,
}
end
-- The core's own: settings and the layout (the settings page offers the layout macro too).
Slash.macros[1] = { name = "Settings - MFS", icon = "Interface\\Icons\\INV_Misc_Gear_01", body = "/mfs" }
Slash.macros[2] = { name = "Layout - MFS", icon = "INV_Misc_Spyglass_03", body = "/mfs layout" }
