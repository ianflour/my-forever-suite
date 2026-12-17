local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.ADDONSLIST_ENABLEDFIRST = "Enabled First"
L.ADDONSLIST_ENABLEDFIRST_DESC = "List the addons you have enabled above the disabled ones."
L.ADDONSLIST_UNGROUP = "Ungroup Disabled"
L.ADDONSLIST_UNGROUP_DESC = "Move disabled addons out of their group to the disabled part of the "
.. "list, so a group only shows the addons that are on."
L.ADDONSLIST_NOTES = "Search Notes"
L.ADDONSLIST_NOTES_DESC = "Let the search box also find words in an addon's notes."
L.ADDONSLIST_SETS = "AddOn Sets"
L.ADDONSLIST_SETS_DESC = "Add a Sets dropdown beside Disable All, to save which addons are on "
.. "under a name and turn that set back on later, for the character the list shows. My Forever Suite "
.. "stays on. Press Okay to reload with the set."
L.ADDONSLIST_SETS_BUTTON = "Sets"
L.ADDONSLIST_SETS_NONE = "No saved sets"
L.ADDONSLIST_SETS_SAVE = "Save Current Set..."
L.ADDONSLIST_SETS_SAVE_PROMPT = "Save the addons that are on now as a set named:"
L.ADDONSLIST_SETS_REPLACE_CONFIRM = "Replace the AddOn set \"%s\" with the addons that are on now?"
L.ADDONSLIST_SETS_DELETE = "Delete Set"
L.ADDONSLIST_SETS_DELETE_CONFIRM = "Delete the AddOn set \"%s\"?"
L.ADDONSLIST_SETS_SAVED = "Saved the AddOn set %s."
L.ADDONSLIST_SETS_MISSING = "Addons in the AddOn set %s that aren't installed: %d."
L.ADDONSLIST_CHAT_DESC = "Say in chat when a set is saved, and how many of a set's addons aren't "
.. "installed when you turn it on."
