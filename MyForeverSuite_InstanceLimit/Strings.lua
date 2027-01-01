local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.INSTANCELIMIT_PANEL = "Show Panel"
L.INSTANCELIMIT_PANEL_DESC = "The small panel with the count and your runs. Its close button turns this off; the chat warning still works without it."
L.INSTANCELIMIT_CLOSED = "Instance Limit panel closed. Turn on \"Show Panel\" in its settings to bring it back."
L.INSTANCELIMIT_HIDE_EMPTY = "Hide at 0"
L.INSTANCELIMIT_HIDE_EMPTY_DESC = "Hide the panel while no instance counts against the limit."
L.INSTANCELIMIT_LIST = "List Runs"
L.INSTANCELIMIT_LIST_DESC = "List each run that counts, with the time until it frees up (and the character, when several of yours have runs)."
L.INSTANCELIMIT_ANNOUNCE = "Warn in Chat"
L.INSTANCELIMIT_ANNOUNCE_DESC = "Say in chat when you enter your 4th and 5th instance of the hour."
L.INSTANCELIMIT_COUNT = "Instances %s%d/%d|r"
L.INSTANCELIMIT_NEXT = "next free in %s"
L.INSTANCELIMIT_INSIDE = "inside"
L.INSTANCELIMIT_NEAR = "Instances this hour: %d/%d."
