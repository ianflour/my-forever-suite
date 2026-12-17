local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.DANGERALERTS_GROUND = "Ground Effects"
L.DANGERALERTS_GROUND_DESC = "Damage that keeps ticking from a spell that isn't a debuff on you: a fire patch, a poison cloud, a blizzard. Move!"
L.DANGERALERTS_ENVIRONMENT = "Fire, Lava and Slime"
L.DANGERALERTS_ENVIRONMENT_DESC = "Standing in fire, lava or slime."
L.DANGERALERTS_FRIENDLY = "Friendly Fire"
L.DANGERALERTS_FRIENDLY_DESC = "Damage from someone in your group, for example while mind-controlled."
L.DANGERALERTS_MINIMUM = "Ignore Small Hits"
L.DANGERALERTS_MINIMUM_DESC = "Stay quiet for hits smaller than this share of your health. 0: every hit counts."
L.DANGERALERTS_FLASH = "Flash"
L.DANGERALERTS_FLASH_DESC = "Flash the edges of the screen with the ground and fire alerts."
L.DANGERALERTS_IGNORE = "Last Alert"
L.DANGERALERTS_IGNORE_BUTTON = "Ignore"
L.DANGERALERTS_IGNORE_DESC = "Never alert again for the spell of the last alert, if it was a false alarm."
L.DANGERALERTS_UNIGNORE = "Ignored Spells"
L.DANGERALERTS_UNIGNORE_BUTTON = "Clear"
L.DANGERALERTS_UNIGNORE_DESC = "Alert again for every spell you ignored."
L.DANGERALERTS_SAMPLE_DESC = "Play the ground effect alert."
L.DANGERALERTS_NOTHING = "No alert for a spell yet."
L.DANGERALERTS_IGNORED = "Ignoring %s from now on."
L.DANGERALERTS_CLEARED = "No spells are ignored now."
