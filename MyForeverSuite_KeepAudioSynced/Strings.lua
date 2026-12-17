local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.KEEPAUDIOSYNCED_NOT_DEFAULT = "Works only while \"Output Device\" is the system default"
L.KEEPAUDIOSYNCED_NOT_DEFAULT_DESC = "Set to a device by name, the game's sound stays on that "
.. "device, so there is nothing to follow."
L.KEEPAUDIOSYNCED_USE_DEFAULT = "Use System Default"
