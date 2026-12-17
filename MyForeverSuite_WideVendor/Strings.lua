local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.WIDEVENDOR_NOTICE = "Shows the next time a vendor window opens"
L.WIDEVENDOR_NOTICE_DESC = "Turned on or off while a vendor's window is open, the window changes "
.. "once it closes."
L.WIDEVENDOR_CONTROLLER = "Off with the controller interface"
L.WIDEVENDOR_CONTROLLER_DESC = "The controller's cursor moves through a vendor's items by itself, so "
.. "the window keeps its usual size while the controller interface is on."
