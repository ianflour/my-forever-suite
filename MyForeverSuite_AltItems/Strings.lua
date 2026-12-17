local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.ALTITEMS_TOOLTIP = "Counts in Tooltips"
L.ALTITEMS_TOOLTIP_DESC = "Name in item tooltips which of your characters have the item, how many, and where."
L.ALTITEMS_CURRENT = "Include This Character"
L.ALTITEMS_CURRENT_DESC = "Count the character you're playing too, not just the others."
L.ALTITEMS_BAGS = "bags"
L.ALTITEMS_BANK = "bank"
L.ALTITEMS_MAIL = "mail"
L.ALTITEMS_WORN = "worn"
L.ALTITEMS_TOTAL = "All characters"
L.ALTITEMS_MAIL_BUTTON = "Mail to Banker"
L.ALTITEMS_MAIL_SUBJECT = "For the bank"
L.ALTITEMS_MAILED = "Attached %d items for %s: press Send."
L.ALTITEMS_NOTHING_TO_MAIL = "Nothing in your bags belongs with a banker."
L.ALTITEMS_SEARCH_HINT = "Type to find an item on any of your characters."
L.ALTITEMS_NONE_FOUND = "None of your characters has it."
L.ALTITEMS_BANKERS = "Bankers:"
L.ALTITEMS_KINDS = "Kinds: %s. /alts banker <kind> <name>"
L.ALTITEMS_BANKER_SET = "%s now goes to %s."
L.ALTITEMS_BANKER_CLEARED = "%s has no banker now."
L.ALTITEMS_OPEN = "Alt Items Window"
L.ALTITEMS_OPEN_BUTTON = "Open"
L.ALTITEMS_OPEN_DESC = "Find an item on any of your characters. Also /alts <name>; /alts banker <kind> <character> picks a banker."
L.ALTITEMS_MACRO_WHAT = "the alt items window"
L.ALTITEMS_FORGET = "Forget Other Characters"
L.ALTITEMS_FORGET_BUTTON = "Forget"
L.ALTITEMS_FORGET_DESC = "Clear what was saved for your other characters; each is saved again when you log in on it."
L.ALTITEMS_FORGET_CONFIRM = "Forget the items saved for your other characters?"
L.ALTITEMS_SLASH_HELP = "find an item on your characters; banker <kind> <name> picks a banker"
