local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.EDITMODEGLOW_OPACITY = "Glow Opacity"
L.EDITMODEGLOW_OPACITY_DESC = "How strongly the boxes show. At 0% they're gone, but each frame can "
.. "still be clicked and dragged."
L.EDITMODEGLOW_PANEL = "Controls in Edit Mode"
L.EDITMODEGLOW_PANEL_DESC = "A Show Glow checkbox and this slider under the Edit Mode window. "
.. "Unchecking Show Glow hides the boxes until Edit Mode closes."
L.EDITMODEGLOW_SHOW = "Show Glow"
