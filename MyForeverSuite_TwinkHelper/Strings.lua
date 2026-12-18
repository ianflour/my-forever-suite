local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.TWINKHELPER_CAP = "Bracket Cap"
L.TWINKHELPER_CAP_DESC = "The level this character stays at. Automatic takes the bracket you're in."
L.TWINKHELPER_CAP_AUTO = "Automatic"
L.TWINKHELPER_CAP_OFF = "Off: not a twink"
L.TWINKHELPER_QUESTS = "Warn on Quest Rewards"
L.TWINKHELPER_QUESTS_DESC = "Warn when the quest you're handing in gives enough experience to take you past your cap."
L.TWINKHELPER_FILL = "Warn From"
L.TWINKHELPER_FILL_DESC = "At your cap, warn once your experience bar is this full, and again every 5% more (0% never)."
L.TWINKHELPER_TOOLTIP = "Gear in Tooltips"
L.TWINKHELPER_TOOLTIP_DESC = "Name in an item's tooltip the builds for your class and bracket that use it."
L.TWINKHELPER_TOOLTIP_LINE = "Twink %d"
L.TWINKHELPER_QUEST_WARN = "This quest gives %d experience: it would take you to level %d!"
L.TWINKHELPER_FILL_WARN = "Your experience bar is %d%% full at your cap of %d."
L.TWINKHELPER_NO_BUILDS = "No builds for your class in this bracket."
L.TWINKHELPER_SPECS = "PvP talent specs"
L.TWINKHELPER_NOTE = "About this class here (pre-launch forum notes, untested)"
L.TWINKHELPER_BRACKET = "Bracket %d"
L.TWINKHELPER_LEVEL = ", level %d"
L.TWINKHELPER_OPEN = "Twink Gear Window"
L.TWINKHELPER_OPEN_BUTTON = "Open"
L.TWINKHELPER_OPEN_DESC = "Show the gear builds and PvP talent specs for your class and bracket; what you have is green. Also /twink."
L.TWINKHELPER_MACRO_WHAT = "the twink gear window"
L.TWINKHELPER_SLASH_HELP = "show the twink gear for your bracket"
