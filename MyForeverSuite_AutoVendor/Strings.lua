local _, ns = ...
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTOVENDOR_SELL_JUNK = "Sell Junk"
L.AUTOVENDOR_SELL_JUNK_DESC = "Sell your gray items when you open a vendor. Items locked with Item Lock are "
.. "kept."
L.AUTOVENDOR_REPAIR = "Repair"
L.AUTOVENDOR_REPAIR_DESC = "Repair all your gear when you open a vendor that can repair."
L.AUTOVENDOR_GUILD_REPAIR = "Use Guild Funds"
L.AUTOVENDOR_GUILD_REPAIR_DESC = "Pay for repairs from the guild bank when your guild lets you, and from "
.. "your own money when it doesn't."
L.AUTOVENDOR_PAUSE = "Skip Key"
L.AUTOVENDOR_PAUSE_DESC = "Hold this key while opening a vendor to neither sell nor repair."
L.AUTOVENDOR_CHAT_DESC = "Say in chat what was sold and what repairs cost."
L.AUTOVENDOR_SOLD = "Sold %d junk items for %s."
L.AUTOVENDOR_REPAIRED = "Repaired your gear for %s."
L.AUTOVENDOR_REPAIRED_GUILD = "Repaired your gear for %s from guild funds."
L.AUTOVENDOR_CANT_AFFORD = "Repairs cost %s, more than you have."
