local _, ns = ...
-- English texts only this module uses (the title and description are in the core).
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTPINS_SECTION_SHOW = "Pins"
L.QUESTPINS_SECTION_LOOK = "Size"
L.QUESTPINS_WORLDMAP = "On the Map"
L.QUESTPINS_WORLDMAP_DESC = "Show quest pins on the zone map."
L.QUESTPINS_MINIMAP = "On the Minimap"
L.QUESTPINS_MINIMAP_DESC = "Show quest pins on the minimap. Point at one to see its quests."
L.QUESTPINS_AVAILABLE = "Quests You Can Pick Up"
L.QUESTPINS_AVAILABLE_DESC = "A ! where someone (or something) gives a quest you can take now: your race and class, "
.. "your level, and what comes before it done."
L.QUESTPINS_LOWLEVEL = "Low-Level Quests Too"
L.QUESTPINS_LOWLEVEL_DESC = "Also show quests that are gray to you, with a faded !."
L.QUESTPINS_OBJECTIVES = "Where Your Quests' Work Is"
L.QUESTPINS_OBJECTIVES_DESC = "Pins on what to kill (skull), loot (bag), use (gear) and the places to go (map) "
.. "for the quests in your log. Finished objectives lose their pins."
L.QUESTPINS_TURNINS = "Turn-Ins"
L.QUESTPINS_TURNINS_DESC = "A ? on who takes in your quests that are complete."
L.QUESTPINS_MAPSIZE = "Map Pin Size"
L.QUESTPINS_MAPSIZE_DESC = "How big the pins are on the zone map."
L.QUESTPINS_MINIMAPSIZE = "Minimap Pin Size"
L.QUESTPINS_MINIMAPSIZE_DESC = "How big the pins are on the minimap."
L.QUESTPINS_KIND_TURNIN = "Turn in: "
L.QUESTPINS_KIND_AVAILABLE = "Quest: "
L.QUESTPINS_KIND_SLAY = "Kill for: "
L.QUESTPINS_KIND_LOOT = "Loot for: "
L.QUESTPINS_KIND_USE = "Use for: "
L.QUESTPINS_KIND_EVENT = "Go here for: "
L.QUESTPINS_CLICK_HINT = "Click: open the quest in your log"
