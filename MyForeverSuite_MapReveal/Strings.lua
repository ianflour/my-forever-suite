local _, ns = ...
-- English texts only this module uses; they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.MAPREVEAL_REVEAL = "Show Unexplored Areas"
L.MAPREVEAL_REVEAL_DESC = "Draw the zone art of areas you haven't been to yet, instead of leaving them blank."
L.MAPREVEAL_TINT = "Tint Unexplored Areas"
L.MAPREVEAL_TINT_DESC = "Color the areas you haven't explored, so you can still see where you haven't been."
L.MAPREVEAL_TINT_NONE = "None"
L.MAPREVEAL_TINT_DIM = "Darker"
L.MAPREVEAL_TINT_BLUE = "Blue"
L.MAPREVEAL_LEVELS = "Zone Levels"
L.MAPREVEAL_LEVELS_DESC = "On continent maps, add the zone's level range to its name when you point at it, colored by how hard it is for you. Without the game's own ranges, they're worked out from the monsters QuestieDB places there."
L.MAPREVEAL_RANGE = "%d-%d"
