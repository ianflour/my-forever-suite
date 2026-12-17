local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.BULKBUY_STACK = "Stack"
L.BULKBUY_STACK_DESC = "One full stack."
L.BULKBUY_MAX = "Max"
L.BULKBUY_MAX_DESC = "As many as your money, your bag space, and the merchant's stock allow."
L.BULKBUY_NOTICE = "Only for items bought with gold."
L.BULKBUY_NOTICE_DESC = "Items that cost tokens or other items keep the game's own popup."
