local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.TRINKETMENU_MENU = "Trinket List"
L.TRINKETMENU_MENU_DESC = "When to show the trinkets in your bags above a button. Click one to put it in that slot, right-click for the other slot."
L.TRINKETMENU_MENU_HOVER = "On Hover"
L.TRINKETMENU_MENU_SHIFT = "Shift + Hover"
L.TRINKETMENU_MENU_NEVER = "Never"
L.TRINKETMENU_ROTATE = "Swap Used Trinkets"
L.TRINKETMENU_ROTATE_DESC = "Out of combat, when a trinket you used has more than 30 seconds of cooldown left, put on a trinket from your bags whose use is ready. Only trinkets you can use are swapped."
L.TRINKETMENU_TOOLTIPS = "Tooltips"
L.TRINKETMENU_TOOLTIPS_DESC = "Show the worn trinket's tooltip when you point at one of the two buttons. The menu of trinkets in your bags never shows tooltips."
L.TRINKETMENU_VERTICAL = "Stack Vertically"
L.TRINKETMENU_VERTICAL_DESC = "Put the second trinket under the first instead of beside it."
L.TRINKETMENU_QUEUED = "%s is queued: it goes on as soon as you can change gear."
