local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.ACTIONBARSAVER_AUTO = "Restore When Changing Spec"
L.ACTIONBARSAVER_AUTO_DESC = "Put the new spec's saved bars back when you change spec (after combat). Off: bars are still saved per spec, and /barsaver restore puts them back."
L.ACTIONBARSAVER_CLEAR = "Empty Slots Too"
L.ACTIONBARSAVER_CLEAR_DESC = "Slots that were empty in the saved layout are emptied when it's restored. Off: they keep whatever is on them."
L.ACTIONBARSAVER_ANNOUNCE = "Report in Chat"
L.ACTIONBARSAVER_ANNOUNCE_DESC = "Say in chat how many slots changed, and name anything that couldn't be put back."
L.ACTIONBARSAVER_RESTORED = "Action bars for spec %d restored (%d slots changed)."
L.ACTIONBARSAVER_MISSING = "Not put back (not known or not in your bags): %s"
L.ACTIONBARSAVER_SAVED = "Action bars saved for spec %d."
L.ACTIONBARSAVER_STATUS = "Spec %d: %d slots saved%s"
L.ACTIONBARSAVER_ACTIVE = " (active)"
L.ACTIONBARSAVER_SAVE = "Save Bars Now"
L.ACTIONBARSAVER_SAVE_BUTTON = "Save"
L.ACTIONBARSAVER_SAVE_DESC = "Save your bars for the spec you're in now. They're also saved by themselves whenever you change them."
L.ACTIONBARSAVER_RESTORE = "Restore Bars"
L.ACTIONBARSAVER_RESTORE_BUTTON = "Restore"
L.ACTIONBARSAVER_RESTORE_DESC = "Put this spec's saved bars back now."
L.ACTIONBARSAVER_SLASH_HELP = "show saved bars per spec; save or restore them"