local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.HIDEUNITFRAMES_PLAYER = "Player Frame"
L.HIDEUNITFRAMES_PLAYER_DESC = "Hide the player frame, and your pet's frame with it."
L.HIDEUNITFRAMES_TARGET = "Target Frame"
L.HIDEUNITFRAMES_TARGET_DESC = "Hide the target frame, with its buffs and debuffs and your "
.. "target's target."
L.HIDEUNITFRAMES_COMBAT = "Show in Combat"
L.HIDEUNITFRAMES_COMBAT_DESC = "Show the frames all through a fight, and hide them again a moment "
.. "after the fight ends."
L.HIDEUNITFRAMES_HURT = "Show When Hurt"
L.HIDEUNITFRAMES_HURT_DESC = "Show the player frame while your health or mana isn't full. In a "
.. "fight the game can keep them from addons, so there it goes by Show in Combat."
L.HIDEUNITFRAMES_ALPHA = "Hidden Opacity"
L.HIDEUNITFRAMES_ALPHA_DESC = "How much of a hidden frame still shows. At 0% it's out of sight "
.. "until the mouse is over it."
