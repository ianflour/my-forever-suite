local _, ns = ...
local L = ns.NewLocale("enUS")
if not L then
return
end
L.TOOLTIPTWEAKS_SECTION_PLACE = "Place and Size"
L.TOOLTIPTWEAKS_SECTION_UNITS = "Players and NPCs"
L.TOOLTIPTWEAKS_ANCHOR = "Position"
L.TOOLTIPTWEAKS_ANCHOR_DESC = "Where tooltips show that usually sit in the screen's corner."
L.TOOLTIPTWEAKS_ANCHOR_DEFAULT = "Game Default"
L.TOOLTIPTWEAKS_ANCHOR_WORLD = "At the Mouse, Game World Only"
L.TOOLTIPTWEAKS_ANCHOR_CURSOR = "At the Mouse"
L.TOOLTIPTWEAKS_SCALE = "Size"
L.TOOLTIPTWEAKS_SCALE_DESC = "How large the tooltip is."
L.TOOLTIPTWEAKS_HIDE_COMBAT = "Hide in Combat"
L.TOOLTIPTWEAKS_HIDE_COMBAT_DESC = "Hide players' and NPCs' tooltips while you're in combat."
L.TOOLTIPTWEAKS_SHOW_KEY = "Show Anyway Key"
L.TOOLTIPTWEAKS_SHOW_KEY_DESC = "Hold this key to see the tooltips in combat anyway."
L.TOOLTIPTWEAKS_CLASS_NAMES = "Class-Colored Names"
L.TOOLTIPTWEAKS_CLASS_NAMES_DESC = "Show players' names in their class color."
L.TOOLTIPTWEAKS_TARGET = "Target Line"
L.TOOLTIPTWEAKS_TARGET_DESC = "Add a line with whom the player or NPC is targeting."
L.TOOLTIPTWEAKS_TARGET_LINE = "Target: %s"
L.TOOLTIPTWEAKS_YOU = ">> You <<"
L.TOOLTIPTWEAKS_HIDE_HEALTH = "Hide Health Bar"
L.TOOLTIPTWEAKS_HIDE_HEALTH_DESC = "Hide the health bar under the tooltip."
