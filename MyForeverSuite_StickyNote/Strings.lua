local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.STICKYNOTE_TITLE = "Sticky Note"
L.STICKYNOTE_SLASH_HELP = "open or close the Sticky Note"
L.STICKYNOTE_OPEN_BUTTON = "Open"
L.STICKYNOTE_OPEN_DESC = "Open or close the note."
L.STICKYNOTE_MACRO = "Macro"
L.STICKYNOTE_MACRO_NAME = "Note - MFS"
L.STICKYNOTE_MACRO_DESC = "Put a macro that opens and closes the note (/note) on your cursor: drop it on an action bar. It's kept in your general macros as \"Note - MFS\"."
