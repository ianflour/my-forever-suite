local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.CONTROLLERMODE_NOTE = "Pick what each interface uses. When this character logs in on the other one, "
.. "My Forever Suite switches to its profile and Edit Mode layout, and asks to reload only when the addons "
.. "loaded aren't its set. What you change by hand stays until the interface changes again. These "
.. "choices are shared by every profile, and a profile picked here has Controller Mode turned on."
L.CONTROLLERMODE_NOW = "The game is showing: %s"
L.CONTROLLERMODE_GAMEPAD = "Controller"
L.CONTROLLERMODE_MKB = "Keyboard and Mouse"
L.CONTROLLERMODE_NO_CHANGE = "Don't Change"
L.CONTROLLERMODE_PROFILE = "My Forever Suite Profile"
L.CONTROLLERMODE_PROFILE_DESC = "The profile this character switches to on this interface."
L.CONTROLLERMODE_LAYOUT = "Edit Mode Layout"
L.CONTROLLERMODE_LAYOUT_DESC = "The Edit Mode layout to use on this interface. The game offers a layout "
.. "only on the interface it was made for."
L.CONTROLLERMODE_ADDONS_NONE = "Don't Change"
L.CONTROLLERMODE_ADDONS_SAVED = "%d addons on"
L.CONTROLLERMODE_ADDONS_SAVE = "Use Current"
L.CONTROLLERMODE_ADDONS_SAVE_DESC = "Save which addons this character has on now as this interface's "
.. "set. An addon you install later is left alone until you save again."
L.CONTROLLERMODE_ADDONS_CLEAR = "Clear"
L.CONTROLLERMODE_ADDONS_CLEAR_DESC = "Forget this interface's set, so its addons are left alone."
L.CONTROLLERMODE_APPLY = "Set Up Now"
L.CONTROLLERMODE_APPLY_DESC = "Switch to the setup of the interface the game is showing now."
L.CONTROLLERMODE_NOTHING = "Nothing to change for %s."
L.CONTROLLERMODE_RELOAD = "My Forever Suite Controller Mode: your addons aren't the set saved for %s."
L.CONTROLLERMODE_RELOAD_ON = "Turn on: %s"
L.CONTROLLERMODE_RELOAD_OFF = "Turn off: %s"
L.CONTROLLERMODE_RELOAD_ASK = "Change them and reload now?"
L.CONTROLLERMODE_AND_MORE = "%s, and %d more"
