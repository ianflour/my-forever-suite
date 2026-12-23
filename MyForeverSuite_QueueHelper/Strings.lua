local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUEUEHELPER_SHOW = "Queue Panel"
L.QUEUEHELPER_SHOW_DESC = "Show your queues on screen: the time waited, the game's estimate and your usual wait, then the time left to enter."
L.QUEUEHELPER_SOUND = "Sounds"
L.QUEUEHELPER_SOUND_DESC = "Play a sound when a battleground is ready, and again before the invite runs out. They play even with game sounds turned off."
L.QUEUEHELPER_FLASH = "Flash the Taskbar"
L.QUEUEHELPER_FLASH_DESC = "Flash the game's icon in the taskbar when a battleground is ready, for when you're in another window."
L.QUEUEHELPER_WARN = "Warn Before It Runs Out"
L.QUEUEHELPER_WARN_DESC = "A second sound when this many seconds are left to enter (0: none)."
L.QUEUEHELPER_WAITED = "waited %s"
L.QUEUEHELPER_ESTIMATE = "game says %s"
L.QUEUEHELPER_USUAL = "your usual %s"
L.QUEUEHELPER_READY = "|cff40ff40%s is ready|r  ·  enter within %s%s|r"
L.QUEUEHELPER_READY_NOW = "|cff40ff40%s is ready|r"
