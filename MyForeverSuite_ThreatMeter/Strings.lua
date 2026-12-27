local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.THREATMETER_ROWS = "Rows"
L.THREATMETER_ROWS_DESC = "How many players the list shows at most."
L.THREATMETER_WIDTH = "Width"
L.THREATMETER_WIDTH_DESC = "How wide the list is."
L.THREATMETER_COMBAT = "Only in Combat"
L.THREATMETER_COMBAT_DESC = "Hide the list while you're out of combat."
L.THREATMETER_GROUP = "Only in a Group"
L.THREATMETER_GROUP_DESC = "Hide the list while you play alone."
L.THREATMETER_PETS = "Pets"
L.THREATMETER_PETS_DESC = "List pets too."
L.THREATMETER_WARN = "Warn At"
L.THREATMETER_WARN_DESC = "As damage dealer or healer, warn you once your threat reaches this share of the tank's. You pull at 110% in melee range and 130% at range. 0: no warning."
L.THREATMETER_SOUND_DESC = "The sound of the warning."
L.THREATMETER_FLASH = "Flash"
L.THREATMETER_FLASH_DESC = "Flash the list red with the warning."
L.THREATMETER_PULL = "You pull at %d%%. You're at %d%%."
L.THREATMETER_HIDDEN = "The game hides threat here."
L.THREATMETER_TANKWARN = "Warn as a Tank Too"
L.THREATMETER_TANKWARN_DESC = "Off: no warning and no pull line while you tank: a tank spec or group role, Defensive Stance, Bear Form or Righteous Fury. The list still shows."
