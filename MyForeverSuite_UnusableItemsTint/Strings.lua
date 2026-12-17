local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.UNUSABLEITEMSTINT_PART_LOOKUP = "reading item tooltips"
L.UNUSABLEITEMSTINT_BAGS_DESC = "Tint items you can't use in your bags."
L.UNUSABLEITEMSTINT_BANK_DESC = "Tint items you can't use in the bank."
L.UNUSABLEITEMSTINT_MERCHANT_DESC = "Tint items a merchant sells that you can't use, where the "
.. "merchant doesn't already, such as gear above your level."
L.UNUSABLEITEMSTINT_AUCTION_DESC = "Tint items you can't use in the auction house's search results."
L.UNUSABLEITEMSTINT_LOOT_DESC = "Tint items you can't use in the loot window and on loot rolls."
