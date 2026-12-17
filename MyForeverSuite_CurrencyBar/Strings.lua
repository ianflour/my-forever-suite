local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.CURRENCYBAR_HINT = "Track currencies by ticking Show on Backpack in the Currency tab."
L.CURRENCYBAR_MONEY = "Gold"
L.CURRENCYBAR_MONEY_DESC = "Show how much gold, silver, and copper you carry."
L.CURRENCYBAR_PER_HOUR = "Gold per Hour"
L.CURRENCYBAR_PER_HOUR_DESC = "Show in the tooltip how much you've earned per hour this session, "
.. "in green, or lost, in red. It shows after the first minute."
L.CURRENCYBAR_PER_HOUR_LINE = "Per Hour"
L.CURRENCYBAR_PER_HOUR_VALUE = "%s/h"
L.CURRENCYBAR_CURRENCIES = "Currencies"
L.CURRENCYBAR_TOOLTIP = "Tooltip"
L.CURRENCYBAR_TOOLTIP_DESC = "Show your gold and tracked currencies when you hover the box."
L.CURRENCYBAR_SESSION = "Session"
L.CURRENCYBAR_SESSION_DESC = "Show what you gained or spent this session in the tooltip."
L.CURRENCYBAR_CURRENCIES_DESC ="Show the currencies you have ticked Show on Backpack in the "
.. "Currency tab."
L.CURRENCYBAR_VERTICAL = "Vertical"
L.CURRENCYBAR_VERTICAL_DESC = "Stack the gold and currencies in a column instead of a row."
L.CURRENCYBAR_MOUSEOVER = "Show on Mouseover"
L.CURRENCYBAR_MOUSEOVER_DESC = "Hide the box until the mouse is over where it sits. It still shows "
.. "in Edit Mode."
