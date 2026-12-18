local _, ns = ...
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTXPBAR_IN_PROGRESS = "Show Unfinished Quests"
L.QUESTXPBAR_IN_PROGRESS_DESC = "After the finished quests, carry the bar on faintly by the XP of the quests "
.. "you haven't finished yet."
L.QUESTXPBAR_LABEL = "Show Amount on Bar"
L.QUESTXPBAR_LABEL_DESC = "Write the XP of your finished quests at the right end of the bar, and say when "
.. "turning them in would level you up."
L.QUESTXPBAR_LABEL_TEXT = "Quests +%s (%d%%)"
L.QUESTXPBAR_LEVEL_UP = "- level up!"
L.QUESTXPBAR_TOOLTIP = "Bar Tooltip"
L.QUESTXPBAR_TOOLTIP_DESC = "Add your quests' XP to the experience bar's tooltip."
L.QUESTXPBAR_TIP_READY = "Finished quests (%d)"
L.QUESTXPBAR_TIP_OPEN = "Unfinished quests (%d)"
L.QUESTXPBAR_TIP_LEVELS = "Turning in your finished quests levels you up."
L.QUESTXPBAR_TIP_AFTER = "Left after turning them in"
L.QUESTXPBAR_LOWER = "Quest XP Below Rested XP"
L.QUESTXPBAR_LOWER_DESC = "Draw the quest XP in the lower half of the bar, so the yellow rested XP stays visible above it."
L.QUESTXPBAR_MARKS = "Mark Where Your XP Ends"
L.QUESTXPBAR_MARKS_DESC = "Draw a thin line where your XP ends, and one where your finished quests would take you."
L.QUESTXPBAR_COLORS = "Color the Bar"
L.QUESTXPBAR_COLORS_DESC = "Your XP in blue, rested XP in yellow and quest XP in purple, so each part is easy to tell apart. "
.. "Off: Blizzard's colors for your XP and rested XP."
