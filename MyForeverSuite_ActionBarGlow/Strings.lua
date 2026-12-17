local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.ACTIONBARGLOW_BUFFS = "Missing Buffs"
L.ACTIONBARGLOW_BUFFS_DESC = "Glow yellow on a self buff you don't have up, such as Arcane Intellect, Inner Fire, Battle Shout or a paladin aura."
L.ACTIONBARGLOW_WEAPON = "Weapon Buffs"
L.ACTIONBARGLOW_WEAPON_DESC = "Glow orange on Rockbiter, Flametongue, Frostbrand and Windfury Weapon, poisons, oils and sharpening stones while your main-hand weapon has nothing on it."
L.ACTIONBARGLOW_REAGENTS = "Low Reagents"
L.ACTIONBARGLOW_REAGENTS_DESC = "Glow red on a spell or item whose reagent or stack is running low."
L.ACTIONBARGLOW_LOW = "Low Means"
L.ACTIONBARGLOW_LOW_DESC = "How many left counts as running low."
L.ACTIONBARGLOW_RANKS = "Old Ranks"
L.ACTIONBARGLOW_RANKS_DESC = "Glow purple on a spell on a lower rank than your best. (Spell Ranks can mark or replace these too.)"
L.ACTIONBARGLOW_READY = "Ready Again"
L.ACTIONBARGLOW_READY_DESC = "Glow green for a few seconds when a long cooldown comes back."
L.ACTIONBARGLOW_READY_LONG = "Long Cooldown"
L.ACTIONBARGLOW_READY_LONG_DESC = "The shortest cooldown that glows when it comes back."
L.ACTIONBARGLOW_SECONDS = "%d sec"
L.ACTIONBARGLOW_COMBAT = "Glow in Combat"
L.ACTIONBARGLOW_COMBAT_DESC = "Keep glowing while you fight; off, the glows wait until combat ends."
L.ACTIONBARGLOW_TOGGLE = "Turn the Glows On or Off"
L.ACTIONBARGLOW_TOGGLE_BUTTON = "Toggle"
L.ACTIONBARGLOW_TOGGLE_DESC = "Stop the glows for now, or start them again. Also /barglow."
L.ACTIONBARGLOW_MACRO_WHAT = "turning the action bar glows on or off"
L.ACTIONBARGLOW_PAUSED = "Action bar glows are off. /barglow turns them on again."
L.ACTIONBARGLOW_RESUMED = "Action bar glows are on."
L.ACTIONBARGLOW_SLASH_HELP = "turn the action bar glows on or off"
