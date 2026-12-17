local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTITEMBUTTON_BINDING = "Use Closest Quest Item"
L.QUESTITEMBUTTON_NO_KEY = "No key is bound yet"
L.QUESTITEMBUTTON_NO_KEY_DESC = "The item is used with a key you choose in Key Bindings, under My Forever Suite."
L.QUESTITEMBUTTON_COMBAT = "It picks another item only out of combat."
L.QUESTITEMBUTTON_COMBAT_DESC = "The game lets a key change what it does only out of combat, so in "
.. "combat the key and the button keep the item they had. They pick again when combat ends."
L.QUESTITEMBUTTON_BUTTON = "Show Button"
L.QUESTITEMBUTTON_BUTTON_DESC = "Show the item the key uses on a button, which you can click too. "
.. "Off, only the key uses it."
L.QUESTITEMBUTTON_SELECTED = "Selected Quest First"
L.QUESTITEMBUTTON_SELECTED_DESC = "When the quest you picked in the quest tracker or on the map has an "
.. "item, use that one before a closer quest's."
L.QUESTITEMBUTTON_BAGS = "Quest Items in Your Bags"
L.QUESTITEMBUTTON_BAGS_DESC = "Also use quest items in your bags that the quest log doesn't list with "
.. "a quest, as many older quests' items aren't. With QuestieDB, each is matched to its quest; one "
.. "with no quest found is used only when there's nothing else."
L.QUESTITEMBUTTON_NEAR = "Only Near Its Quest"
L.QUESTITEMBUTTON_NEAR_DESC = "Leave out a quest's item while you're further than this from where "
.. "the quest takes you, it's in another zone, or it's a dungeon or raid quest and you're "
.. "outside, so the button isn't up for a quest across the world. A quest nothing gives a "
.. "place for counts as near, and so does every quest while you're in a dungeon."
L.QUESTITEMBUTTON_NEAR_YARDS = "Distance"
L.QUESTITEMBUTTON_NEAR_YARDS_DESC = "How far from where its quest takes you an item is still used."
L.QUESTITEMBUTTON_NOWHERE = "Items With No Known Place"
L.QUESTITEMBUTTON_NOWHERE_DESC = "Also use the item of a quest that neither the game nor QuestieDB "
.. "gives a place for, such as an item you can use anywhere or one for a quest new to Forever, "
.. "and a quest item matched to no quest. Off, those are left out unless it's the quest you "
.. "selected, so the button isn't up everywhere. In a dungeon or raid, they're always used."
L.QUESTITEMBUTTON_FOR = "Quest:"
L.QUESTITEMBUTTON_HINT_HIDE = "<Shift right click to hide this item>"
L.QUESTITEMBUTTON_HID = "Hidden from the Quest Item Button: %s. Show Hidden Items in Settings "
.. "brings it back."
L.QUESTITEMBUTTON_RESET = "Hidden Items"
L.QUESTITEMBUTTON_RESET_BUTTON = "Show Hidden Items"
L.QUESTITEMBUTTON_RESET_DESC = "List the items you hid from the button on this character with "
.. "Shift+right-click, to bring back one of them or all."
L.QUESTITEMBUTTON_SHOW_ALL = "Show All"
L.QUESTITEMBUTTON_ITEM = "Item %d"
L.QUESTITEMBUTTON_RESTORED_ONE = "Showing %s on the button again."
L.QUESTITEMBUTTON_RESTORED = {
"Showing %d hidden quest item again.",
"Showing %d hidden quest items again.",
}
L.QUESTITEMBUTTON_NONE_HIDDEN = "No hidden quest items on this character."
