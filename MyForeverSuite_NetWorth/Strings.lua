local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.NETWORTH_ACCOUNT = "Account Total"
L.NETWORTH_ACCOUNT_DESC = "Also show the total of every character you've logged in with this on."
L.NETWORTH_GOLD = "Gold"
L.NETWORTH_BAGS = "Bags (vendor value)"
L.NETWORTH_TOTAL = "Total"
L.NETWORTH_ACCOUNT_TOTAL = "Account (%d characters)"
L.NETWORTH_PRINT = "Print Net Worth"
L.NETWORTH_PRINT_BUTTON = "Print"
L.NETWORTH_PRINT_DESC = "Say this character's net worth in chat."
L.NETWORTH_LINE = "Gold %s + bags %s = %s"
