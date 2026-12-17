local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.ITEMLEVELS_CORNER_DESC = "Which corner of the item's icon the level sits in."
L.ITEMLEVELS_SIZE_DESC = "How big the level's text is. The auction house's small icons get it a little smaller."
L.ITEMLEVELS_BAGS_DESC = "Show the level of gear in your bags."
L.ITEMLEVELS_BANK_DESC = "Show the level of gear in the bank."
L.ITEMLEVELS_MERCHANT_DESC = "Show the level of gear a merchant sells."
L.ITEMLEVELS_AUCTION_DESC = "Show the level of gear in the auction house's lists."
L.ITEMLEVELS_LOOT_DESC = "Show the level of gear in the loot window and on loot rolls."
L.ITEMLEVELS_OVER_ADDON = "In a Bag Addon's Bags Too"
L.ITEMLEVELS_OVER_ADDON_DESC = "Baganator and BetterBags show item levels in their own bags, with "
.. "their own settings for size and place, so those bags are left to them. Turn this on to show "
.. "My Forever Suite's levels there too."
