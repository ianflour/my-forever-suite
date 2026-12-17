local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.DUNGEONNAMEPLATES_NOTICE = "This changes the game's Simplified setting while you're inside."
L.DUNGEONNAMEPLATES_NOTICE_DESC = "The game's Simplified dropdown (Options > Nameplates) is one setting "
.. "for everywhere. Inside a dungeon or raid the kinds ticked here are added to yours, and your "
.. "own choice comes back when you leave. A change you make to that dropdown while inside is "
.. "lost when you leave."
L.DUNGEONNAMEPLATES_MINOR_ENEMIES = "Minor Enemies"
L.DUNGEONNAMEPLATES_FRIENDLY_PLAYERS_DESC = "Simplify friendly players' nameplates inside."
L.DUNGEONNAMEPLATES_FRIENDLY_NPCS_DESC = "Simplify friendly NPCs' nameplates inside."
L.DUNGEONNAMEPLATES_MINIONS_DESC = "Simplify the nameplates of pets, totems, and other minions inside."
L.DUNGEONNAMEPLATES_MINOR_ENEMIES_DESC = "Simplify the nameplates of minor enemies inside."
L.DUNGEONNAMEPLATES_NAMES_ONLY = "Player Nameplates' Names Only in Dungeons already hides friendly "
.. "players' bars inside, so this adds nothing for them."
L.DUNGEONNAMEPLATES_BATTLEGROUNDS = "In Battlegrounds Too"
L.DUNGEONNAMEPLATES_BATTLEGROUNDS_DESC = "Also simplify them in battlegrounds and arenas."
