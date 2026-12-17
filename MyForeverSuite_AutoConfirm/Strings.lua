local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTOCONFIRM_REPLACE = "Replacing an Enchant"
L.AUTOCONFIRM_REPLACE_DESC = "Confirm an enchant that replaces the one the item already has."
L.AUTOCONFIRM_BIND = "Binding the Item"
L.AUTOCONFIRM_BIND_DESC = "Confirm an enchant that binds the item to you. The item can't be "
.. "traded or sold at auction afterwards."
L.AUTOCONFIRM_TRADEBIND = "Binding in a Trade"
L.AUTOCONFIRM_TRADEBIND_DESC = "Close the warning that an enchant cast in the trade window may "
.. "bind the item, so the trade can go on."
L.AUTOCONFIRM_EQUIPBIND = "Equipping an Item That Binds"
L.AUTOCONFIRM_EQUIPBIND_DESC = "Confirm the warning that equipping an item will bind it to you, so "
.. "it goes on at once. The item binds to you without asking: it can't be traded or sold at "
.. "auction afterwards."
