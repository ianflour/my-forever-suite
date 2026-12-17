local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.TARGETMARKERS_BINDING = "Marker Ring"
L.TARGETMARKERS_NO_KEY = "No key is bound yet"
L.TARGETMARKERS_NO_KEY_DESC = "The ring opens with a key you choose in Key Bindings, under My Forever Suite."
L.TARGETMARKERS_MOUSEOVER = "Mark What's Under the Mouse"
L.TARGETMARKERS_MOUSEOVER_DESC = "When your mouse is over a unit as you press the key, target it, so "
.. "it's the one marked. Off, the ring always marks your current target."
L.TARGETMARKERS_SCALE = "Ring Size"
L.TARGETMARKERS_SCALE_DESC = "The size of the ring."
L.TARGETMARKERS_CLEAR_ALL = "Clear All World Markers"
L.TARGETMARKERS_ON_GROUND = "%s on the Ground"
L.TARGETMARKERS_SHIFT_HINT = "Hold Shift to place a world marker"
