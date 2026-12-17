local _, ns = ...
local ipairs = ipairs
local call = ns.Call
local Errors = {}
ns.Errors = Errors
local source
local listeners = {}
function Errors.Changed()
for _, fn in ipairs(listeners) do
call(fn)
end
end
function Errors.Provide(provider)
source = provider
Errors.Changed()
end
function Errors.IsOn()
return source ~= nil
end
function Errors.SessionCount()
return source and source.session() or 0
end
function Errors.SavedCount()
return source and source.saved() or 0
end
function Errors.Toggle()
if source then
source.toggle()
end
end
function Errors.ClearSession()
if source then
source.clearSession()
end
end
function Errors.ClearAll()
if source then
source.clearAll()
end
end
function Errors.Report(message)
if source and source.report then
source.report(message)
return true
end
return false
end
function Errors.OnChanged(fn)
listeners[#listeners + 1] = fn
end
