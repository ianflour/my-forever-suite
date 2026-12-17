local _, ns = ...
local L = ns.NewLocale("enUS")
if not L then
return
end
L.WINDOWEXTRAS_WOWHEAD = "Wowhead Link in Quest Log"
L.WINDOWEXTRAS_WOWHEAD_DESC = "Show a box with the quest's Wowhead address above the quest details, ready "
.. "to copy."
L.WINDOWEXTRAS_WOWHEAD_URL = "https://www.wowhead.com/forever/quest=%d"
L.WINDOWEXTRAS_WOWHEAD_TIP = "Click, then press Ctrl+C to copy the address."
L.WINDOWEXTRAS_UNDRESS = "Undress Button"
L.WINDOWEXTRAS_UNDRESS_DESC = "Add a button to the dressing room that takes everything off the model."
L.WINDOWEXTRAS_UNDRESS_BUTTON = "Undress"
L.WINDOWEXTRAS_TRAIN_ALL = "Train All Button"
L.WINDOWEXTRAS_TRAIN_ALL_DESC = "Add a button to trainers that learns everything you can, one after another, "
.. "while you have the money."
L.WINDOWEXTRAS_TRAIN_ALL_BUTTON = "Train All"
L.WINDOWEXTRAS_TRAIN_TIP = "Learn all %d available"
L.WINDOWEXTRAS_TRAIN_POOR = "Not enough money to learn the rest."
L.WINDOWEXTRAS_QUEST_TEXT = "Larger Quest Text"
L.WINDOWEXTRAS_QUEST_TEXT_DESC = "Change the size of the text in quest windows and the quest log."
L.WINDOWEXTRAS_QUEST_TEXT_SIZE = "Quest Text Size"
L.WINDOWEXTRAS_QUEST_TEXT_SIZE_DESC = "How large quest text is."
