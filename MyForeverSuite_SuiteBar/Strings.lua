local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.SUITEBAR_COLUMNS = "Buttons per Row"
L.SUITEBAR_COLUMNS_DESC = "How many buttons go in a row before the bar starts another."
L.SUITEBAR_SIZE = "Button Size"
L.SUITEBAR_SIZE_DESC = "How big each button is."
L.SUITEBAR_SPACING = "Spacing"
L.SUITEBAR_SPACING_DESC = "The gap between buttons."
L.SUITEBAR_MOUSEOVER = "Show on Mouse-over Only"
L.SUITEBAR_MOUSEOVER_DESC = "Keep the bar invisible until you point at it."
L.SUITEBAR_SETTINGS = "Settings"
L.SUITEBAR_BUTTONS = "Buttons"
L.SUITEBAR_BUTTONS_BUTTON = "Choose..."
L.SUITEBAR_BUTTONS_DESC = "Pick which buttons the bar shows. New modules' buttons show until you hide them."
L.SUITEBAR_SHOW_ALL = "Show All"
L.SUITEBAR_HIDE_ALL = "Hide All"
L.SUITEBAR_HINT = "Right-click: choose buttons"
