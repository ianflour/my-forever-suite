local _, ns = ...
-- Settings Backup: save your key bindings, macros and chat windows, and put them back later,
-- on this character or another. Backups are kept for the whole account (up to 10).
-- Restoring never deletes: macros with the same name are updated and missing ones created,
-- chat windows are set up again and missing ones opened, and key bindings are set to the backup.
local _G, ipairs, pairs, type, format, pcall, select, tinsert, tremove, date, time, wipe =
_G, ipairs, pairs, type, string.format, pcall, select, table.insert, table.remove, date, time, wipe
local L = ns.L
local MAX_BACKUPS = 10
local module = ns.NewModule("SettingsBackup", L.SETTINGSBACKUP_DESC, {
enabled = false,
backups = {},
})
module.title = L.SETTINGSBACKUP_TITLE
module.category = "interface"
module.added = "1.27.0"
module.internal = {}
local internal = module.internal

local function text(v) return ns.IsText(v, true) and v or nil end
local function num(v) return ns.IsNumber(v) and v or nil end

---------------------------------------------------------------------------
-- Key bindings
---------------------------------------------------------------------------
function internal.ReadBindings()
local out = {}
for i = 1, (num(_G.GetNumBindings()) or 0) do
local command = select(1, _G.GetBinding(i))
if text(command) then
local keys = { select(3, _G.GetBinding(i)) }
local list = {}
for _, key in ipairs(keys) do
if text(key) then
list[#list + 1] = key
end
end
if #list > 0 then
out[command] = list
end
end
end
return out
end
function internal.WriteBindings(saved)
local wanted = {} -- key -> command
for command, keys in pairs(saved) do
for _, key in ipairs(keys) do
wanted[key] = command
end
end
-- clear keys the backup has elsewhere or not at all, then set the backup's keys
for command, keys in pairs(internal.ReadBindings()) do
for _, key in ipairs(keys) do
if wanted[key] ~= command then
_G.SetBinding(key)
end
end
end
local n = 0
for key, command in pairs(wanted) do
if _G.SetBinding(key, command) then
n = n + 1
end
end
local set = _G.GetCurrentBindingSet and _G.GetCurrentBindingSet()
_G.SaveBindings(num(set) or 1)
return n
end

---------------------------------------------------------------------------
-- Macros
---------------------------------------------------------------------------
local function accountMax() return num(_G.MAX_ACCOUNT_MACROS) or 120 end
function internal.ReadMacros()
local out = {}
local nAccount, nChar = _G.GetNumMacros()
local function add(index, perChar)
local name, icon, body = _G.GetMacroInfo(index)
if text(name) then
out[#out + 1] = { name = name, icon = icon, body = text(body) or "", char = perChar or nil }
end
end
for i = 1, num(nAccount) or 0 do
add(i, false)
end
for i = 1, num(nChar) or 0 do
add(accountMax() + i, true)
end
return out
end
-- The index of a macro with this name in that scope (account or character).
local function findMacro(name, perChar)
local nAccount, nChar = _G.GetNumMacros()
local first, count = 1, num(nAccount) or 0
if perChar then
first, count = accountMax() + 1, num(nChar) or 0
end
for i = first, first + count - 1 do
if _G.GetMacroInfo(i) == name then
return i
end
end
end
function internal.WriteMacros(saved)
local updated, created, failed = 0, 0, 0
for _, m in ipairs(saved) do
local index = findMacro(m.name, m.char)
if index then
if pcall(_G.EditMacro, index, m.name, m.icon, m.body) then
updated = updated + 1
else
failed = failed + 1
end
else
local ok, id = pcall(_G.CreateMacro, m.name, m.icon or 134400, m.body, m.char and true or nil)
if ok and id then
created = created + 1
else
failed = failed + 1
end
end
end
return updated, created, failed
end

---------------------------------------------------------------------------
-- Chat windows
---------------------------------------------------------------------------
local function windows() return num(_G.NUM_CHAT_WINDOWS) or 10 end
function internal.ReadChat()
local out = {}
for i = 1, windows() do
local name, size, r, g, b, alpha, shown, locked, docked = _G.GetChatWindowInfo(i)
if text(name) and (i <= 2 or shown or docked) then
local channels = {}
local list = { _G.GetChatWindowChannels(i) }
for k = 1, #list, 2 do
if text(list[k]) then
channels[#channels + 1] = list[k]
end
end
out[#out + 1] = { index = i, name = name, size = num(size), color = { num(r), num(g), num(b) },
alpha = num(alpha), locked = locked and true or nil,
messages = { _G.GetChatWindowMessages(i) }, channels = channels }
end
end
return out
end
local function addChannel(frame, name)
if frame.AddChannel then
return pcall(frame.AddChannel, frame, name)
elseif _G.ChatFrame_AddChannel then
return pcall(_G.ChatFrame_AddChannel, frame, name)
elseif _G.AddChatWindowChannel then
return pcall(_G.AddChatWindowChannel, frame:GetID(), name)
end
end
local function setup(frame, w)
if w.index ~= 2 then -- the combat log keeps its own filters
if _G.FCF_SetWindowName then pcall(_G.FCF_SetWindowName, frame, w.name) end
pcall(_G.ChatFrame_RemoveAllMessageGroups, frame)
for _, group in ipairs(w.messages or {}) do
if text(group) then pcall(_G.ChatFrame_AddMessageGroup, frame, group) end
end
if _G.ChatFrame_RemoveAllChannels then pcall(_G.ChatFrame_RemoveAllChannels, frame) end
for _, channel in ipairs(w.channels or {}) do
addChannel(frame, channel)
end
end
if w.size and _G.FCF_SetChatWindowFontSize then pcall(_G.FCF_SetChatWindowFontSize, nil, frame, w.size) end
local c = w.color or {}
if c[1] and _G.FCF_SetWindowColor then pcall(_G.FCF_SetWindowColor, frame, c[1], c[2], c[3]) end
if w.alpha and _G.FCF_SetWindowAlpha then pcall(_G.FCF_SetWindowAlpha, frame, w.alpha) end
end
function internal.WriteChat(saved)
local done, opened = 0, 0
for _, w in ipairs(saved) do
local frame = _G["ChatFrame" .. w.index]
local name, _, _, _, _, _, shown, _, docked = _G.GetChatWindowInfo(w.index)
local open = w.index <= 2 or shown or docked
if not open and _G.FCF_OpenNewWindow then
local ok, newFrame = pcall(_G.FCF_OpenNewWindow, w.name)
if ok then
frame = type(newFrame) == "table" and newFrame or frame
opened = opened + 1
open = true
end
end
if open and frame then
setup(frame, w)
done = done + 1
end
end
return done, opened
end

---------------------------------------------------------------------------
-- Backups
---------------------------------------------------------------------------
local PARTS = { "binds", "macros", "chat" }
internal.PARTS = PARTS
local PART_NAME = { binds = L.SETTINGSBACKUP_BINDS, macros = L.SETTINGSBACKUP_MACROS, chat = L.SETTINGSBACKUP_CHAT }

function internal.Label(b)
return format("%s  |cff999999%s|r", b.char or "?", date("%Y-%m-%d %H:%M", b.time or 0))
end

function internal.Save()
if _G.InCombatLockdown() then
ns.Print(L.SETTINGSBACKUP_COMBAT)
return
end
local name = _G.UnitName("player")
local realm = _G.GetRealmName and _G.GetRealmName()
local b = { char = text(name) and (name .. (text(realm) and (" - " .. realm) or "")) or "?", time = time(),
binds = internal.ReadBindings(), macros = internal.ReadMacros(), chat = internal.ReadChat() }
local list = module.db.backups
tinsert(list, 1, b)
while #list > MAX_BACKUPS do
tremove(list)
end
local nb = 0
for _ in pairs(b.binds) do nb = nb + 1 end
ns.Print(format(L.SETTINGSBACKUP_SAVED, nb, #b.macros, #b.chat))
return b
end

function internal.Restore(b, part)
if _G.InCombatLockdown() then
ns.Print(L.SETTINGSBACKUP_COMBAT)
return false
end
for _, p in ipairs(PARTS) do
if (not part or part == p) and b[p] then
if p == "binds" then
ns.Print(format(L.SETTINGSBACKUP_BINDS_DONE, internal.WriteBindings(b.binds)))
elseif p == "macros" then
ns.Print(format(L.SETTINGSBACKUP_MACROS_DONE, internal.WriteMacros(b.macros)))
else
ns.Print(format(L.SETTINGSBACKUP_CHAT_DONE, internal.WriteChat(b.chat)))
end
end
end
return true
end

local function confirmRestore(b, part)
local what = part and PART_NAME[part] or L.SETTINGSBACKUP_ALL
ns.Confirm("SETTINGSBACKUP_RESTORE", format(L.SETTINGSBACKUP_CONFIRM, what, internal.Label(b)), function()
internal.Restore(b, part)
end)
end

local function menu(_, root)
root:CreateTitle(L.SETTINGSBACKUP_TITLE)
root:CreateButton(L.SETTINGSBACKUP_SAVE, internal.Save)
local list = module.db.backups
if #list == 0 then
root:CreateTitle(L.SETTINGSBACKUP_NONE)
return
end
root:CreateDivider()
for i, b in ipairs(list) do
local sub = root:CreateButton(internal.Label(b))
sub:CreateButton(L.SETTINGSBACKUP_ALL, function() confirmRestore(b) end)
for _, p in ipairs(PARTS) do
sub:CreateButton(PART_NAME[p], function() confirmRestore(b, p) end)
end
sub:CreateDivider()
sub:CreateButton(L.SETTINGSBACKUP_DELETE, function()
for k, other in ipairs(module.db.backups) do
if other == b then tremove(module.db.backups, k) break end
end
end)
end
end
internal.Menu = menu
local function openMenu()
if not ns.Menus.Open(_G.UIParent, menu) then
ns.Print(L.SETTINGSBACKUP_SLASH_HELP)
end
end

local function slash(arg)
arg = (arg or ""):lower():match("^%s*(%S*)")
if arg == "save" then
internal.Save()
else
openMenu()
end
end
internal.Slash = slash

module.actions = {
{ name = L.SETTINGSBACKUP_SAVE, button = L.SETTINGSBACKUP_SAVE_BUTTON, description = L.SETTINGSBACKUP_SAVE_DESC, fn = internal.Save },
{ name = L.SETTINGSBACKUP_RESTORE, button = L.SETTINGSBACKUP_RESTORE_BUTTON, description = L.SETTINGSBACKUP_RESTORE_DESC, fn = openMenu },
}

function module:OnEnable()
ns.Slash.Add("MFSBACKUP", "/backup", slash, L.SETTINGSBACKUP_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSBACKUP", "/backup")
end
