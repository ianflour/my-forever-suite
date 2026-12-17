local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.CHARACTERWINDOW_SIDETABS = "Side Tabs"
L.CHARACTERWINDOW_SIDETABS_DESC = "Move the Equipment, Titles, and Pet tabs beside the Reputation, "
.. "Skills, and other tabs, and remove the portrait above the stats so they start at the top. "
.. "They work like the other tabs: pick the Character tab to go back to the stats."
L.CHARACTERWINDOW_COLORTITLE = "Colored Title"
L.CHARACTERWINDOW_COLORTITLE_DESC = "Show your level, in gold, before your name, in your class color, "
.. "in the window's title, in place of the game's level line at the top of the window."
L.CHARACTERWINDOW_TITLE_FORMAT = "%s %s"
L.CHARACTERWINDOW_DURABILITY = "Durability Bars"
L.CHARACTERWINDOW_DURABILITY_DESC = "A small bar beside each item with how worn it is, from green "
.. "to red, and which items get one. Items without durability never do."
L.CHARACTERWINDOW_DURABILITY_ALWAYS = "Always"
L.CHARACTERWINDOW_DURABILITY_WORN = "Only When Worn"
L.CHARACTERWINDOW_DURABILITY_HALF = "Below 50%"
L.CHARACTERWINDOW_DURABILITY_QUARTER = "Below 25%"
L.CHARACTERWINDOW_DURABILITY_OFF = "Off"
L.CHARACTERWINDOW_WEAPONSKILLS = "Equipped Weapon Skills"
L.CHARACTERWINDOW_WEAPONSKILLS_DESC = "On the Skills tab, color the bars of the weapon skills for "
.. "the weapons you have equipped green instead of blue."
L.CHARACTERWINDOW_SECTION_ITEMS = "Items"
L.CHARACTERWINDOW_ITEMLEVEL = "Equipped Item Levels"
L.CHARACTERWINDOW_ITEMLEVEL_DESC = "Show each equipped item's level on its icon, in the color of its quality."
L.CHARACTERWINDOW_ITEMLEVEL_SIZE = "Text Size"
L.CHARACTERWINDOW_ITEMLEVEL_SIZE_DESC = "How big the item levels' text is."
L.CHARACTERWINDOW_ENCHANTS = "Enchant Marks"
L.CHARACTERWINDOW_ENCHANTS_DESC = "Mark each item that can be enchanted, in the corner nearest your "
.. "character: green when it is, red when it isn't. Rings, trinkets, shirts, and tabards take no "
.. "enchant and aren't marked, and a belt is marked only when it has one."
L.CHARACTERWINDOW_ENCHANT_MARK = "E"
L.CHARACTERWINDOW_INSPECT = "Inspect Window"
L.CHARACTERWINDOW_INSPECT_DESC = "Show them on the items of a player you inspect too."
