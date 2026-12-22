local _, ns = ...
-- Quick Fix: one command for the things that get stuck. /fix opens a menu; /fix camera,
-- graphics, windows, cursor, combatlog or chat runs one fix straight away.
local _G, ipairs, pcall, format = _G, ipairs, pcall, string.format
local L = ns.L
local module = ns.NewModule("QuickFix", L.QUICKFIX_DESC, {
enabled = false,
})
module.title = L.QUICKFIX_TITLE
module.category = "system"
module.added = "1.27.0"
module.internal = {}
local internal = module.internal

local function call(name, ...)
local fn = _G[name]
if type(fn) ~= "function" then
return false
end
return (pcall(fn, ...))
end

-- { key, title, description, function, confirm text }
local FIXES = {
{ "camera", L.QUICKFIX_CAMERA, L.QUICKFIX_CAMERA_DESC, function()
call("MouselookStop")
call("ResetView", 2)
return call("SetView", 2)
end },
{ "graphics", L.QUICKFIX_GRAPHICS, L.QUICKFIX_GRAPHICS_DESC, function()
return call("RestartGx")
end },
{ "windows", L.QUICKFIX_WINDOWS, L.QUICKFIX_WINDOWS_DESC, function()
return call("CloseAllWindows")
end },
{ "cursor", L.QUICKFIX_CURSOR, L.QUICKFIX_CURSOR_DESC, function()
call("SpellStopTargeting")
call("ResetCursor")
return call("ClearCursor")
end },
{ "combatlog", L.QUICKFIX_COMBATLOG, L.QUICKFIX_COMBATLOG_DESC, function()
return call("CombatLogClearEntries")
end },
{ "chat", L.QUICKFIX_CHAT, L.QUICKFIX_CHAT_DESC, function()
return call("FCF_ResetChatWindows")
end, L.QUICKFIX_CHAT_CONFIRM },
}
internal.FIXES = FIXES

function internal.Find(key)
for _, fix in ipairs(FIXES) do
if fix[1] == key then
return fix
end
end
end

function internal.Run(key)
local fix = internal.Find(key)
if not fix then
return false
end
local function go()
if fix[4]() then
ns.Print(format(L.QUICKFIX_DONE, fix[2]))
else
ns.Print(format(L.QUICKFIX_FAILED, fix[2]))
end
end
if fix[5] then
ns.Confirm("QUICKFIX_" .. fix[1]:upper(), fix[5], go)
else
go()
end
return true
end

local function menu(_, root)
root:CreateTitle(L.QUICKFIX_TITLE)
for _, fix in ipairs(FIXES) do
local button = root:CreateButton(fix[2], function() internal.Run(fix[1]) end)
if button.SetTooltip then
button:SetTooltip(function(tooltip)
tooltip:SetText(fix[2], 1, 1, 1)
tooltip:AddLine(fix[3], nil, nil, nil, true)
tooltip:AddLine("/fix " .. fix[1], 0.6, 0.6, 0.6)
end)
end
end
end

local function slash(arg)
arg = (arg or ""):lower():match("^%s*(%S*)")
if arg ~= "" and internal.Run(arg) then
return
end
if arg == "" and ns.Menus.Available() then
ns.Menus.Open(UIParent, menu)
return
end
for _, fix in ipairs(FIXES) do
ns.Print("/fix " .. fix[1] .. " - " .. fix[2])
end
end
internal.Slash = slash

module.actions = {}
for _, fix in ipairs(FIXES) do
module.actions[#module.actions + 1] = { name = fix[2], button = L.QUICKFIX_RUN, description = fix[3],
fn = function() internal.Run(fix[1]) end }
end

function module:OnEnable()
ns.Slash.Add("MFSQUICKFIX", "/fix", slash, L.QUICKFIX_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSQUICKFIX", "/fix")
end
