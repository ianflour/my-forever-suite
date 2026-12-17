local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.GROUPBUFFS_SOLO = "Also When Alone"
L.GROUPBUFFS_SOLO_DESC = "Show your own missing buffs too when you're not in a group."
L.GROUPBUFFS_REFRESH = "Running Out"
L.GROUPBUFFS_REFRESH_DESC = "List a buff that has less than this many minutes left too. 0: only missing ones."
L.GROUPBUFFS_ROWS = "Rows"
L.GROUPBUFFS_ROWS_DESC = "The most names the list shows; the rest are counted below it."
L.GROUPBUFFS_CLICK = "Click: %s"
L.GROUPBUFFS_RIGHT_CLICK = "Right-click: %s (their whole group)"
L.GROUPBUFFS_MORE = "+%d more"