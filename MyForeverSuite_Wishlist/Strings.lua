local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.WISHLIST_TOOLTIP = "Show in Tooltips"
L.WISHLIST_TOOLTIP_DESC = "Add a line to an item's tooltip naming the characters that want it."
L.WISHLIST_TOOLTIP_LINE = "Wishlist: %s"
L.WISHLIST_OPEN = "Open Wishlist"
L.WISHLIST_OPEN_BUTTON = "Open"
L.WISHLIST_OPEN_DESC = "Show or hide the wishlist window."
L.WISHLIST_MACRO = "Macro"
L.WISHLIST_MACRO_NAME = "Wishlist - MFS"
L.WISHLIST_MACRO_DESC = "Put a macro that shows and hides the wishlist (/wishlist) on your cursor: drop it on an action bar. It's kept in your general macros as \"Wishlist - MFS\"."
L.WISHLIST_SLASH_HELP = "Show or hide the wishlist."
L.WISHLIST_ADD = "Add"
L.WISHLIST_ADD_HINT = "Shift-click an item, or type its name or ID"
L.WISHLIST_UNKNOWN = "No item found with that name or ID."
L.WISHLIST_ALREADY = "That item is already on %s's wishlist."
L.WISHLIST_LOADING = "Item %d (loading)"
L.WISHLIST_EMPTY = "Nothing on %s's wishlist yet. Shift-click an item into the box below, or drag one here."
L.WISHLIST_HAVE = "have %d"
L.WISHLIST_NOTE = "Note..."
L.WISHLIST_NOTE_PROMPT = "Note for this item:"
L.WISHLIST_MOVE = "Move To"
L.WISHLIST_UP = "Move Up"
L.WISHLIST_DOWN = "Move Down"
L.WISHLIST_REMOVE = "Remove"
L.WISHLIST_FORGET = "Remove This Character"
L.WISHLIST_FORGET_CONFIRM = "Remove %s and their wishlist? They come back, with an empty list, the next time you log in on them."
L.WISHLIST_TAB_LEVEL = "Level %d"
L.WISHLIST_TAB_COUNT = "%d items wanted"
L.WISHLIST_TAB_HINT = "Right-click to remove this character"
L.WISHLIST_DROPS = "Call Out Drops"
L.WISHLIST_DROPS_DESC = "When a wished-for item is up for a roll or in your loot window: a warning on screen and in chat with a sound, and a line on the roll saying who wants it. The Loot Log marks it too."
L.WISHLIST_DROPPED = "Wishlist item dropped: %s (for %s)"
L.WISHLIST_LOG_MARK = "|cffff80ff[Wishlist: %s]|r"
