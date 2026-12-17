local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.ALREADYKNOWN_PART_LOOKUP = "reading item tooltips"
L.ALREADYKNOWN_SECTION_LOOK = "Mark"
L.ALREADYKNOWN_CORNER_DESC = "Which corner of the item's icon the check sits in."
L.ALREADYKNOWN_SIZE = "Check Size"
L.ALREADYKNOWN_SIZE_DESC = "How big the check is on a bag icon. Elsewhere it keeps in proportion "
.. "to the icon, so it's smaller on the auction house's small icons."
L.ALREADYKNOWN_STYLE = "Mark Style"
L.ALREADYKNOWN_STYLE_DESC = "How an item you already know is marked: a green check on its icon, "
.. "a green tint over the icon, or both."
L.ALREADYKNOWN_STYLE_CHECK = "Green Check"
L.ALREADYKNOWN_STYLE_TINT = "Green Tint"
L.ALREADYKNOWN_STYLE_BOTH = "Check and Tint"
L.ALREADYKNOWN_MERCHANT_DESC = "Mark what a merchant sells that you already know."
L.ALREADYKNOWN_AUCTION_DESC = "Mark known items, and pets you own, in the auction house's "
.. "browse list."
L.ALREADYKNOWN_BAGS_DESC = "Mark known items in your bags."
L.ALREADYKNOWN_MAIL_DESC = "Mark mail whose attachments you already know, in the inbox and in an "
.. "open letter."
L.ALREADYKNOWN_LOOT_DESC = "Mark known items in the loot window and on loot rolls."
