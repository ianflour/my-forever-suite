local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTLINKS_LEVELS = "Show Quest Levels"
L.QUESTLINKS_LEVELS_DESC = "Show a quest's level before each quest link in chat, like [60+], with a + "
.. "for an elite quest, as the quest tracker shows it. Only you see it: the link itself stays the "
.. "game's, as others get it. A quest your game hasn't seen yet gets its level once the game "
.. "loads it, or from QuestieDB if you have it."
