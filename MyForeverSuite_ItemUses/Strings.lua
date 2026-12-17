local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.ITEMUSES_RECIPES = "Recipes"
L.ITEMUSES_RECIPES_DESC = "Name the professions whose recipes use the item, and how many. Hold Shift to list each recipe: one you know is green."
L.ITEMUSES_ONLY_MINE = "Only Your Professions"
L.ITEMUSES_ONLY_MINE_DESC = "Leave out recipes of professions you don't have."
L.ITEMUSES_SPELLS = "Spell Reagents"
L.ITEMUSES_SPELLS_DESC = "Name the class spells that use the item up, such as a druid's Rebirth."
L.ITEMUSES_WAYLAID = "Writs and Crates"
L.ITEMUSES_WAYLAID_DESC = "Name the Craftsman's Writs that want the item and the Waylaid Crates it fills."
L.ITEMUSES_REPUTATION = "Reputation Turn-ins"
L.ITEMUSES_REPUTATION_DESC = "Name the factions that take the item for reputation."
L.ITEMUSES_LINES = "Most Lines"
L.ITEMUSES_LINES_DESC = "How many lines to add at most; holding Shift shows up to 20."
L.ITEMUSES_USED_IN = "Used in"
L.ITEMUSES_REAGENT = "Reagent for"
L.ITEMUSES_WRIT = "Wanted by"
L.ITEMUSES_CRATE = "Fills"
L.ITEMUSES_REP = "Reputation"
L.ITEMUSES_COUNT = "%s (%d)"
L.ITEMUSES_MORE = "and more"
L.ITEMUSES_ITEM = "Item %d"
L.ITEMUSES_SPELL = "Spell %d"
L.ITEMUSES_TOGGLE = "Turn the Lines On or Off"
L.ITEMUSES_TOGGLE_BUTTON = "Toggle"
L.ITEMUSES_TOGGLE_DESC = "Hide the item-use lines for now, or show them again. Also /itemuses."
L.ITEMUSES_MACRO_WHAT = "turning the item-use lines on or off"
L.ITEMUSES_PAUSED = "Item uses are hidden. /itemuses shows them again."
L.ITEMUSES_RESUMED = "Item uses are shown."
L.ITEMUSES_SLASH_HELP = "turn the item-use tooltip lines on or off"
