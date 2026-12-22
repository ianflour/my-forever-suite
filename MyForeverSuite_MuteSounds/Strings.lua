local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.MUTESOUNDS_PETS = "Pet Sounds"
L.MUTESOUNDS_PETS_DESC = "Mute your pets and minions: their attacks, idle noises and orders (the game's own pet sounds setting)."
L.MUTESOUNDS_MOUNTS = "Mount Sounds"
L.MUTESOUNDS_MOUNTS_DESC = "Mute the noises mounts make: snorts, roars, engines and jumps (466 sound files from the game's data). Wild creatures that use the same model, such as wolves or raptors, go quiet too. Weapon swings and footsteps stay."
L.MUTESOUNDS_CRAFTING = "Crafting Sounds"
L.MUTESOUNDS_CRAFTING_DESC = "Mute the hammering, bubbling and sewing while you craft (every profession)."
