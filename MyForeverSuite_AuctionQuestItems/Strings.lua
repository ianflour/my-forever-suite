local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUCTIONQUESTITEMS_LIST = "Place in the Categories"
L.AUCTIONQUESTITEMS_LIST_DESC = "Where the Quest Items entry sits in the auction house's category list."
L.AUCTIONQUESTITEMS_LIST_TOP = "Top of the List"
L.AUCTIONQUESTITEMS_LIST_BOTTOM = "Bottom of the List"
L.AUCTIONQUESTITEMS_NEEDS = "Quest Items to Buy"
L.AUCTIONQUESTITEMS_NONE = "None of your quests needs an item that can be bought."
