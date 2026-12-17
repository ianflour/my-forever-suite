local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.FEEDPETBUTTON_BINDING = "Feed Pet"
L.FEEDPETBUTTON_BIND_NAME = "Key for Feed Pet"
L.FEEDPETBUTTON_BIND = "Set Key"
L.FEEDPETBUTTON_BIND_DESC = "Open the key bindings to give the Feed Pet button a key (under My Forever Suite)."
L.FEEDPETBUTTON_FORGET = "Forget Learned Food"
L.FEEDPETBUTTON_FORGET_BUTTON = "Forget"
L.FEEDPETBUTTON_FORGET_DESC = "Forget which food your pets refused, and the food you told the button never to use."
L.FEEDPETBUTTON_FOOD = "Feeds: %s (%d in your bags)"
L.FEEDPETBUTTON_NO_FOOD = "No food in your bags that your pet eats (as far as the button has learned)."
L.FEEDPETBUTTON_HAPPY = "Your pet is %s: %d%% damage."
L.FEEDPETBUTTON_DIET = "Eats: %s"
L.FEEDPETBUTTON_HINT = "Click: feed. Shift-right-click: never use this food."
L.FEEDPETBUTTON_SKIPPED = "Feed Pet won't use %s any more (Forget Learned Food in its settings undoes this)."