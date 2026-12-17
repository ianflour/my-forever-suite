local _, ns = ...
ns.On("PLAYER_LOGIN", function()
ns.Call(ns.Start)
ns.Call(ns.RegisterSettings)
ns.Call(ns.API.Fire, "READY")
end)
