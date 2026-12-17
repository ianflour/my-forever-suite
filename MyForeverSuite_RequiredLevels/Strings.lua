local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.REQUIREDLEVELS_CORNER_DESC = "Which corner of the item's icon the required level sits in."
L.REQUIREDLEVELS_SIZE_DESC = "How big the required level's text is. The auction house's small icons get it a little smaller."
L.REQUIREDLEVELS_CONFLICT_ITEMLEVELS = "Item Levels puts its level in this corner too, so the two "
.. "overlap. Pick another corner for one of them."
L.REQUIREDLEVELS_ONLY_TOO_LOW = "Only When Too Low"
L.REQUIREDLEVELS_ONLY_TOO_LOW_DESC = "Show the required level only on items your character can't use yet. "
.. "Turn this off to see it, in gray, on every item that has one."
L.REQUIREDLEVELS_BAGS_DESC = "Show the required level of items in your bags."
L.REQUIREDLEVELS_BANK_DESC = "Show the required level of items in the bank."
L.REQUIREDLEVELS_MERCHANT_DESC = "Show the required level of items a merchant sells."
L.REQUIREDLEVELS_AUCTION_DESC = "Show the required level of items in the auction house's lists."
L.REQUIREDLEVELS_LOOT_DESC = "Show the required level of items in the loot window and on loot rolls."
