local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.WOWSIMSEXPORT_WINDOW = "WoWSims Export"
L.WOWSIMSEXPORT_OPEN = "Export to WoWSims"
L.WOWSIMSEXPORT_OPEN_BUTTON = "Export"
L.WOWSIMSEXPORT_OPEN_DESC = "Make the WoWSims import text for this character."
L.WOWSIMSEXPORT_SLASH_HELP = { usage = "", description = "Show this character's WoWSims import text." }
L.WOWSIMSEXPORT_MACRO_WHAT = "the WoWSims export"
L.WOWSIMSEXPORT_HOWTO = "Copy this, open %s, then Import > Addon and paste it."
L.WOWSIMSEXPORT_NO_PAGE = "WoWSims Forever has no sim for this spec yet; the import still works on another spec's page."
L.WOWSIMSEXPORT_NO_TALENTS = "Talents couldn't be read yet: the export has no talents. Open the talent window once and try again."
