local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.STANCEKEYBINDS_PER_SPEC = "Keys per Spec"
L.STANCEKEYBINDS_PER_SPEC_DESC = "Keep separate key bindings for each spec, swapped when you change spec (after combat). Turning this on saves your current keys for the spec you're in."
L.STANCEKEYBINDS_NO_STANCE = "No stance"
L.STANCEKEYBINDS_NONE = "none"
L.STANCEKEYBINDS_COMBAT = "Keys can't be changed in combat."
L.STANCEKEYBINDS_PRESS = "Press a key for %s\nEsc clears it, a click cancels"
L.STANCEKEYBINDS_COLUMN = "column %d"
L.STANCEKEYBINDS_HINT = "Click a key to set it, right-click to clear it. Drag spells and macros onto any stance's bar; right-click a slot to empty it."
L.STANCEKEYBINDS_MACROS = "Keys for Macros"
L.STANCEKEYBINDS_SWAPPED = "Keys for spec %d put back."
L.STANCEKEYBINDS_OPEN = "Keybinds Window"
L.STANCEKEYBINDS_OPEN_BUTTON = "Open"
L.STANCEKEYBINDS_OPEN_DESC = "Set keys for each stance's bar, the stance switches and your macros. Also /stancekeys."
L.STANCEKEYBINDS_MACRO_WHAT = "the keybinds window"
L.STANCEKEYBINDS_SLASH_HELP = "set keys for your stances and macros"
