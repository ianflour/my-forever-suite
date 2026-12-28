local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.NAMEPLATETHREAT_SIDE = "Text Side"
L.NAMEPLATETHREAT_SIDE_DESC = "Where the percent sits on the nameplate."
L.NAMEPLATETHREAT_SIDE_RIGHT = "Right"
L.NAMEPLATETHREAT_SIDE_LEFT = "Left"
L.NAMEPLATETHREAT_SIDE_TOP = "Above"
L.NAMEPLATETHREAT_SIZE = "Text Size"
L.NAMEPLATETHREAT_SIZE_DESC = "How big the percent is."
L.NAMEPLATETHREAT_OFFSET_X = "Move Sideways"
L.NAMEPLATETHREAT_OFFSET_Y = "Move Up or Down"
L.NAMEPLATETHREAT_OFFSET_DESC = "Moves the percent so it doesn't cover the name or other nameplate text."
L.NAMEPLATETHREAT_OUTLINE = "Outline"
L.NAMEPLATETHREAT_OUTLINE_DESC = "Draws a dark outline around the percent so it stays readable."
L.NAMEPLATETHREAT_SHOW = "Show"
L.NAMEPLATETHREAT_SHOW_DESC = "Where the percent shows."
L.NAMEPLATETHREAT_SHOW_ALWAYS = "Everywhere"
L.NAMEPLATETHREAT_SHOW_GROUP = "Only in a group"
L.NAMEPLATETHREAT_SHOW_INSTANCE = "Only in dungeons and raids"
L.NAMEPLATETHREAT_MINIMUM = "Hide Below"
L.NAMEPLATETHREAT_MINIMUM_DESC = "Hides the percent while your threat is lower than this. 0% shows it always."
