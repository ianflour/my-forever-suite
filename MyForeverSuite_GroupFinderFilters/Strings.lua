local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.GROUPFINDERFILTERS_DIM = "Dim Others To"
L.GROUPFINDERFILTERS_DIM_DESC = "With Show Only Matching off: how visible a listing that doesn't match stays in the game's list (0% hides it from view)."
L.GROUPFINDERFILTERS_ONLY = "Show Only Matching"
L.GROUPFINDERFILTERS_ONLY_DESC = "While a filter is on, a list of the suite's own covers the game's list and shows only the matching listings, each with a whisper button and, for players, an invite button. The game's list stays as it is underneath."
L.GROUPFINDERFILTERS_SECTIONS = "Collapsible Groups and Players"
L.GROUPFINDERFILTERS_SECTIONS_DESC = "Split the suite's list into a Groups and a Players section; click a section's header to fold it away or open it again. Folded sections stay folded. With this on, the suite's list is shown even without a filter."
L.GROUPFINDERFILTERS_NONE = "No listings match your filters."
L.GROUPFINDERFILTERS_RANGE = "%d-%d of %d, scroll for more"
L.GROUPFINDERFILTERS_CLICKS = "Alt-Click to Whisper, Ctrl-Click to Invite"
L.GROUPFINDERFILTERS_CLICKS_DESC = "Alt-click a listing to whisper its leader; Ctrl-click a player's listing to invite them."
L.GROUPFINDERFILTERS_FILTERS = "Filters"
L.GROUPFINDERFILTERS_NEEDS = "Groups needing"
L.GROUPFINDERFILTERS_OFFERS = "Players offering"
L.GROUPFINDERFILTERS_CLASSES = "Players of class"
L.GROUPFINDERFILTERS_COUNT = "%d of %d listings match"
L.GROUPFINDERFILTERS_CLEAR = "Clear"
L.GROUPFINDERFILTERS_MACRO_WHAT = "the Group Finder with its filters"
