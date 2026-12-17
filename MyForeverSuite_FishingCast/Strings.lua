local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.FISHINGCAST_SPEED = "Double-Click Speed"
L.FISHINGCAST_SPEED_DESC = "How quickly the second right-click must follow the first."
L.FISHINGCAST_MS = "%d ms"
L.FISHINGCAST_COMBAT = "Combat Warning"
L.FISHINGCAST_COMBAT_DESC = "Warn once when combat starts while a fishing pole is equipped."
L.FISHINGCAST_COMBAT_TEXT = "You have a fishing pole equipped."
