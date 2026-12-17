local _, ns = ...
local ipairs, format, tostring, concat = ipairs, string.format, tostring, table.concat
local strlower, strsub, time, InCombatLockdown = string.lower, string.sub, time, InCombatLockdown
local max, min = math.max, math.min
local L = ns.L
local module = ns.modules.ConsoleVariables
local internal = module.internal
local LINES = 10
local NAMES = 5
local VALUE_LENGTH = 24
local function current()
local list = {}
for _, entry in ipairs(internal.Entries()) do
local _, default, flags = internal.Read(entry.name)
if not flags.readOnly then
list[#list + 1] = { name = entry.name, value = ns.CVars.Own(entry.name), default = default }
end
end
return list
end
function internal.HasSnapshot()
return module.db.snapshot.values ~= nil
end
function internal.SnapshotAge()
local saved = module.db.snapshot.time
return saved and max(time() - saved, 0) or nil
end
function internal.SavedValue(name)
local values = module.db.snapshot.values
if not values then
return nil
end
local _, default = internal.Read(name)
return ns.CVars.SavedValue(values, name, default)
end
function internal.ChangedSinceSaved(name)
local saved = internal.SavedValue(name)
if saved == nil then
return false
end
local now = ns.CVars.Own(name)
return now ~= nil and not ns.CVars.Same(now, saved)
end
local function changes()
local values = module.db.snapshot.values
return values and ns.CVars.Changes(values, current()) or {}
end
local function save()
module.db.snapshot = { time = time(), values = ns.CVars.Snapshot(current()) }
ns.Print(L.CONSOLEVARIABLES_SAVE_DONE)
internal.Refresh()
end
function internal.Save()
if internal.HasSnapshot() then
ns.Confirm("CONSOLEVARIABLES_SAVE_REPLACE", L.CONSOLEVARIABLES_SAVE_REPLACE, save)
else
save()
end
end
local function short(value)
value = tostring(value)
if #value > VALUE_LENGTH then
return strsub(value, 1, VALUE_LENGTH - 3) .. "..."
end
return value
end
local function restore()
local list = changes()
local restored, held, failed = 0, 0, {}
for _, change in ipairs(list) do
local name, saved = change.name, change.saved
if ns.CVars.SetOwn(name, saved) then
held = held + 1
else
local key = strlower(name)
local locked = internal.IsLocked(key)
if locked then
internal.PauseLock(key)
end
ns.CVars.Hold(name, saved, function(result, now)
if locked and internal.IsLocked(key) and now ~= nil then
internal.Lock(name, now)
end
if result == "set" or result == "held" then
restored = restored + 1
else
failed[#failed + 1] = name
end
end)
end
end
if restored > 0 then
ns.Print(format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORED, restored), restored))
end
if held > 0 then
ns.Print(format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_HELD, held), held))
end
if #failed > 0 then
local names = {}
for i = 1, min(#failed, NAMES) do
names[i] = failed[i]
end
local text = concat(names, ", ")
if #failed > NAMES then
text = text .. ", " .. format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_MORE, #failed - NAMES),
#failed - NAMES)
end
ns.Print(format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_FAILED, #failed), #failed, text))
end
if restored + held + #failed == 0 then
ns.Print(L.CONSOLEVARIABLES_RESTORE_NOTHING)
end
internal.Refresh()
end
function internal.Restore()
local list = changes()
if #list == 0 then
ns.Print(L.CONSOLEVARIABLES_RESTORE_NOTHING)
return
end
local lines = { format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_CONFIRM, #list), #list), "" }
for i = 1, min(#list, LINES) do
local change = list[i]
lines[#lines + 1] = format(L.CONSOLEVARIABLES_RESTORE_LINE, change.name, short(change.now),
short(change.saved))
end
if #list > LINES then
lines[#lines + 1] = format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_MORE, #list - LINES), #list - LINES)
end
ns.Confirm("CONSOLEVARIABLES_RESTORE", "%s", function()
if InCombatLockdown() then
ns.Print(L.CONSOLEVARIABLES_RESTORE_AFTER_COMBAT)
end
ns.AfterCombat(function()
if module.enabled then
restore()
end
end)
end, concat(lines, "\n"))
end
