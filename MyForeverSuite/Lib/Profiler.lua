local _, ns = ...
local Profiler = { recording = false, SHARED = {}, SPIKE_MS = 16 }
ns.Profiler = Profiler
Profiler.SOURCE_UPDATE, Profiler.SOURCE_DELAYED = "update", "delayed"
Profiler.SOURCE_TIMER, Profiler.SOURCE_TOOLTIP = "timer", "tooltip"
function Profiler.Call(_, fn, ...)
return (fn(...))
end
function Profiler.CallFrom(_, _, fn, ...)
return (fn(...))
end
function Profiler.Count() end
function Profiler.Part(module, label)
return { parent = module, label = label }
end
function Profiler.Wrap(_, fn)
return fn
end
