local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTPLATES_OBJECTIVES = "Quest Mobs"
L.QUESTPLATES_OBJECTIVES_DESC = "A skull on mobs you still have to kill for a quest, a bag on those that drop "
.. "something a quest needs."
L.QUESTPLATES_PROGRESS = "Show Progress"
L.QUESTPLATES_PROGRESS_DESC = "Your progress under the icon, like 3/8."
L.QUESTPLATES_TURNINS = "Turn-ins"
L.QUESTPLATES_TURNINS_DESC = "A ? on whoever takes in a quest you've finished."
L.QUESTPLATES_GIVERS = "Quest Givers"
L.QUESTPLATES_GIVERS_DESC = "A ! on NPCs with a quest you can pick up now."
L.QUESTPLATES_LOWLEVEL = "Low-level Quests Too"
L.QUESTPLATES_LOWLEVEL_DESC = "Also mark givers whose only quests are gray to you."
L.QUESTPLATES_SIZE = "Icon Size"
L.QUESTPLATES_SIZE_DESC = "How big the icon is."
L.QUESTPLATES_SIDE = "Icon Side"
L.QUESTPLATES_SIDE_DESC = "Where the icon sits on the nameplate."
L.QUESTPLATES_SIDE_LEFT = "Left"
L.QUESTPLATES_SIDE_RIGHT = "Right"
L.QUESTPLATES_SIDE_TOP = "Above"
L.QUESTPLATES_SECTION_PLATES = "Nameplates"
L.QUESTPLATES_NPC_PLATES = "NPC Nameplates"
L.QUESTPLATES_NPC_PLATES_DESC = "Show the nameplates of friendly NPCs, so quest givers and the NPCs you turn quests in to get their icon. The game's own setting."
L.QUESTPLATES_ENEMY_PLATES = "Enemy Nameplates"
L.QUESTPLATES_ENEMY_PLATES_DESC = "Show the nameplates of enemies, so the mobs your quests need get their icon. The game's own setting."
L.QUESTPLATES_NPCS_OFF = "NPC nameplates are off"
L.QUESTPLATES_NPCS_OFF_DESC = "Quest givers and turn-ins get no icon until the game shows friendly NPCs' nameplates."
L.QUESTPLATES_ENEMIES_OFF = "Enemy nameplates are off"
L.QUESTPLATES_ENEMIES_OFF_DESC = "The mobs your quests need get no icon until the game shows enemy nameplates."