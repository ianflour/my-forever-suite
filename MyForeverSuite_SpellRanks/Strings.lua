local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.SPELLRANKS_PART_SCAN = "scanning the spellbook"
L.SPELLRANKS_STYLE = "Mark Style"
L.SPELLRANKS_STYLE_DESC = "How an action button with an outdated spell rank is marked."
L.SPELLRANKS_STYLE_BADGE = "Warning Badge"
L.SPELLRANKS_STYLE_TINT = "Red Tint"
L.SPELLRANKS_CORNER_DESC = "Which corner of the action button the warning badge sits in."
L.SPELLRANKS_SIZE = "Badge Size"
L.SPELLRANKS_SIZE_DESC = "How big the warning badge is on a standard action button. On smaller or "
.. "bigger buttons it keeps in proportion."
L.SPELLRANKS_TOOLTIP = "Tooltip Line"
L.SPELLRANKS_TOOLTIP_DESC = "Add the best rank you know to the tooltip of a spell that has a "
.. "higher rank."
L.SPELLRANKS_REPLACE = "Use Highest Rank"
L.SPELLRANKS_REPLACE_DESC = "When you learn a spell, and when you turn this on, put the highest "
.. "rank you know on your action bars in place of every lower one. Out of combat, and not for "
.. "macros. Leave it off if you keep lower ranks on your bars on purpose."
L.SPELLRANKS_REPLACED = {
"Put the highest rank of %d spell on your action bars.",
"Put the highest rank of %d spells on your action bars.",
}
L.SPELLRANKS_CHAT_DESC = "Say in chat how many action bar spells have a higher rank after you "
.. "learn new spells or level up, and how many Use Highest Rank replaced."
L.SPELLRANKS_BEST = "Higher Rank Known:"
L.SPELLRANKS_BEST_RANK = "Rank %d"
L.SPELLRANKS_FOUND = {
"%d action bar spell has a higher rank. /mfs ranks lists it.",
"%d action bar spells have a higher rank. /mfs ranks lists them.",
}
L.SPELLRANKS_COMMAND = "list the action bar spells that have a higher rank"
L.SPELLRANKS_OFF = "Spell Ranks is off."
L.SPELLRANKS_NONE = "Every spell on your action bars is its highest rank."
L.SPELLRANKS_LINE = "Bar %d, slot %d: %s is Rank %d, and Rank %d is known."
