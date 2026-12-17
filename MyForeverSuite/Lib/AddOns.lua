local addonName, ns = ...
local _G, pairs, next, sort, C_AddOns = _G, pairs, next, table.sort, C_AddOns
local call = ns.Call
local AddOns = {}
ns.AddOns = AddOns
function AddOns.IsLoaded(name)
return not C_AddOns or (C_AddOns.IsAddOnLoaded(name) and true or false)
end
local waiting = {}
local function onLoaded(_, name)
local fns = waiting[name]
if not fns then
return
end
waiting[name] = nil
if not next(waiting) then
ns.Off("ADDON_LOADED", onLoaded)
end
for fn in pairs(fns) do
call(fn, name)
end
end
function AddOns.WhenLoaded(name, fn)
if AddOns.IsLoaded(name) then
fn(name)
return
end
if not next(waiting) then
ns.On("ADDON_LOADED", onLoaded)
end
waiting[name] = waiting[name] or {}
waiting[name][fn] = true
end
function AddOns.Cancel(name, fn)
local fns = waiting[name]
if not (fns and fns[fn]) then
return
end
fns[fn] = nil
if not next(fns) then
waiting[name] = nil
end
if not next(waiting) then
ns.Off("ADDON_LOADED", onLoaded)
end
end
function AddOns.States()
local states = {}
local C, guid = _G.C_AddOns, _G.UnitGUID and _G.UnitGUID("player")
if not (C and C.GetNumAddOns and C.GetAddOnInfo and C.GetAddOnEnableState and guid) then
return states
end
local none = _G.Enum and _G.Enum.AddOnEnableState and _G.Enum.AddOnEnableState.None or 0
for index = 1, C.GetNumAddOns() do
local name = C.GetAddOnInfo(index)
if name then
states[name] = C.GetAddOnEnableState(index, guid) > none
end
end
return states
end
function AddOns.Changes(wanted)
local on, off = {}, {}
for name, now in pairs(AddOns.States()) do
local want = wanted[name]
if want == true and not now then
on[#on + 1] = name
elseif want == false and now and name ~= addonName then
off[#off + 1] = name
end
end
sort(on)
sort(off)
return on, off
end
function AddOns.Apply(wanted)
local C, guid = _G.C_AddOns, _G.UnitGUID and _G.UnitGUID("player")
if not (C and C.EnableAddOn and C.DisableAddOn and guid) then
return
end
local on, off = AddOns.Changes(wanted)
for _, name in ipairs(on) do
C.EnableAddOn(name, guid)
end
for _, name in ipairs(off) do
C.DisableAddOn(name, guid)
end
if C.SaveAddOns then
C.SaveAddOns()
end
end
