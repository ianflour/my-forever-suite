local _, ns = ...
local ipairs = ipairs
local Providers = {}
ns.Providers = Providers
local offered = {}
local listeners = {}
function Providers.Set(name, impl)
if offered[name] == impl then
return
end
offered[name] = impl
Providers.Changed(name)
end
function Providers.Get(name)
return offered[name]
end
function Providers.OnChanged(name, fn)
listeners[name] = listeners[name] or {}
local list = listeners[name]
list[#list + 1] = fn
end
function Providers.Changed(name)
for _, fn in ipairs(listeners[name] or {}) do
ns.Call(fn)
end
end
