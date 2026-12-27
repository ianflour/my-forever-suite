local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AIEXPORT_WINDOW = "AI Export"
L.AIEXPORT_OPEN = "Export for an AI"
L.AIEXPORT_OPEN_BUTTON = "Export"
L.AIEXPORT_OPEN_DESC = "Make a text of this character for ChatGPT, Claude or another AI assistant."
L.AIEXPORT_SLASH_HELP = { usage = "[question]", description = "Show this character as text for an AI assistant; a question is added at the end." }
L.AIEXPORT_MACRO_WHAT = "the AI export"
L.AIEXPORT_HINT = "Ctrl+C, then paste it into your AI assistant and ask your question below it."
L.AIEXPORT_STATS = "Stats"
L.AIEXPORT_BAGS = "Bag Items"
L.AIEXPORT_BAGS_DESC = "Also list usable gear in your bags (possible swaps)."
L.AIEXPORT_IDS = "Item IDs"
L.AIEXPORT_IDS_DESC = "Add each item's ID, so an assistant can look it up exactly."
