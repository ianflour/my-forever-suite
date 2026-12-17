local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.APPEARANCEICONS_PART_LOOKUP = "reading item tooltips"
L.APPEARANCEICONS_SECTION_ICON = "Icon"
L.APPEARANCEICONS_CORNER_DESC = "Which corner of the item's icon the transmogrifier icon sits in."
L.APPEARANCEICONS_CONFLICT_KNOWN = "Already Known puts its check in this corner too, so the two "
.. "overlap. Pick another corner, or its Green Tint."
L.APPEARANCEICONS_SIZE = "Icon Size"
L.APPEARANCEICONS_SIZE_DESC = "How big the icon is on a bag icon. Elsewhere it keeps in proportion "
.. "to the item's icon, so it's smaller on the auction house's small icons."
L.APPEARANCEICONS_BAGS_DESC = "Mark gear in your bags."
L.APPEARANCEICONS_BANK_DESC = "Mark gear in the bank."
L.APPEARANCEICONS_MERCHANT_DESC = "Mark gear a merchant sells."
L.APPEARANCEICONS_AUCTION_DESC = "Mark gear in the auction house's lists."
L.APPEARANCEICONS_LOOT_DESC = "Mark gear in the loot window and on loot rolls."
L.APPEARANCEICONS_PROFESSIONS_DESC = "Mark a recipe in the professions window when the gear it makes "
.. "has an appearance you haven't collected."
L.APPEARANCEICONS_RECIPE_SPOT = "Recipe Icon"
L.APPEARANCEICONS_RECIPE_SPOT_DESC = "Where on a recipe's row the icon sits: at the right end, before "
.. "the name (left of the skill-up arrow when there is one), or right after the name."
L.APPEARANCEICONS_RECIPE_SPOT_RIGHT = "Right Edge"
L.APPEARANCEICONS_RECIPE_SPOT_BEFORE = "Before Name"
L.APPEARANCEICONS_RECIPE_SPOT_AFTER = "After Name"
L.APPEARANCEICONS_SECTION_TOOLTIP = "Tooltip"
L.APPEARANCEICONS_HIDE_LINE = "Hide Tooltip Line"
L.APPEARANCEICONS_HIDE_LINE_DESC = "Leave \"You haven't collected this appearance\" out of item "
.. "tooltips, since the icon already says so."
