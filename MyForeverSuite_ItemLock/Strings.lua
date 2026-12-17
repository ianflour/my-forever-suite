local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.ITEMLOCK_MODIFIER = "Lock With"
L.ITEMLOCK_MODIFIER_DESC = "The key to hold while right-clicking an item to lock or unlock it."
L.ITEMLOCK_ALT = "Alt + Right-Click"
L.ITEMLOCK_CTRL = "Ctrl + Right-Click"
L.ITEMLOCK_ALTCTRL = "Alt + Ctrl + Right-Click"
L.ITEMLOCK_CHAT_DESC = "Say in chat when you lock or unlock an item."
L.ITEMLOCK_LOCKED_LINE = "Locked by Item Lock"
L.ITEMLOCK_BLOCKED = "%s is locked."
L.ITEMLOCK_NOW_LOCKED = "%s is locked: it can't be sold, destroyed, or disenchanted."
L.ITEMLOCK_NOW_UNLOCKED = "%s is unlocked."
L.ITEMLOCK_CLEAR = "Unlock All"
L.ITEMLOCK_CLEAR_BUTTON = "Unlock"
L.ITEMLOCK_CLEAR_DESC = "Unlock every item this character has locked."
