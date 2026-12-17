local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.GROUPFINDERFILTERS_DIM = "Dim Others To"
L.GROUPFINDERFILTERS_DIM_DESC = "How visible a listing that doesn't match stays (0% hides it from view)."
L.GROUPFINDERFILTERS_CLICKS = "Alt-Click to Whisper, Ctrl-Click to Invite"
L.GROUPFINDERFILTERS_CLICKS_DESC = "Alt-click a listing to whisper its leader; Ctrl-click a player's listing to invite them."
L.GROUPFINDERFILTERS_FILTERS = "Filters"
L.GROUPFINDERFILTERS_NEEDS = "Groups needing"
L.GROUPFINDERFILTERS_OFFERS = "Players offering"
L.GROUPFINDERFILTERS_CLASSES = "Players of class"
L.GROUPFINDERFILTERS_COUNT = "%d of %d listings match"
L.GROUPFINDERFILTERS_CLEAR = "Clear"
L.GROUPFINDERFILTERS_MACRO_WHAT = "the Group Finder with its filters"
