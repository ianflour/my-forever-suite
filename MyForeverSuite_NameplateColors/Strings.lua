local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.NAMEPLATECOLORS_BOSS = "Bosses"
L.NAMEPLATECOLORS_BOSS_DESC = "The color for world and raid bosses."
L.NAMEPLATECOLORS_RARE = "Rares"
L.NAMEPLATECOLORS_RARE_DESC = "The color for rare and rare elite mobs."
L.NAMEPLATECOLORS_ELITE = "Elites"
L.NAMEPLATECOLORS_ELITE_DESC = "The color for elite mobs. A dungeon's bosses are elites to the game."
L.NAMEPLATECOLORS_CASTER = "Casters"
L.NAMEPLATECOLORS_CASTER_DESC = "The color for mobs with mana that are none of the above. Some that only "
.. "fight in melee have mana too."
L.NAMEPLATECOLORS_OFF = "Off"
L.NAMEPLATECOLORS_LIGHT_BLUE = "Light Blue"
L.NAMEPLATECOLORS_THREAT = "The game's own colors come first."
L.NAMEPLATECOLORS_THREAT_DESC = "A mob another player tapped stays gray, and a mob you have threat on "
.. "keeps the game's threat color while you're in a group, when Health Bar Color is on under "
.. "Aggro Display in the game's Nameplates options."
L.NAMEPLATECOLORS_PREVIEW = "Show All Mobs As"
L.NAMEPLATECOLORS_PREVIEW_DESC = "Color every enemy NPC's nameplate as the one kind picked here, whatever "
.. "it is, to see that kind's color without finding one. A kind set to Off shows in the color it "
.. "starts with."
L.NAMEPLATECOLORS_PRINT = "Mob Type of Target"
L.NAMEPLATECOLORS_PRINT_BUTTON = "Print"
L.NAMEPLATECOLORS_PRINT_DESC = "Print what the game says about your target, with \"secret\" for what it "
.. "won't let an addon read, and the kind Mob Type Nameplate Colors makes of it. For checking in a "
.. "dungeon and in combat."
L.NAMEPLATECOLORS_PRINT_LINE = "Target: classification %s, boss %s, mana %s, tapped %s, attackable %s, "
.. "player %s, threat color %s, kind %s"
L.NAMEPLATECOLORS_PRINT_NONE = "No target."
