local _, ns = ...
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTOGOSSIP_ONLY_OPTION = "Pick the Only Option"
L.AUTOGOSSIP_ONLY_OPTION_DESC = "When an NPC has no quests and just one thing to say, choose it, such as a "
.. "flight master's route list or a vendor's goods."
L.AUTOGOSSIP_REMEMBER = "Remember Choices"
L.AUTOGOSSIP_REMEMBER_DESC = "Hold the Remember key while choosing an option to choose it for you at that "
.. "NPC from then on. Do it again to forget it. Options that ask you to confirm, such as ones that cost "
.. "gold, are never remembered, and setting your hearthstone at an innkeeper is never chosen for you."
L.AUTOGOSSIP_REMEMBER_KEY = "Remember Key"
L.AUTOGOSSIP_REMEMBER_KEY_DESC = "Hold this key while clicking an NPC's option to remember or forget it."
L.AUTOGOSSIP_PAUSE = "Pause Key"
L.AUTOGOSSIP_PAUSE_DESC = "Hold this key while talking to an NPC to see all its options and choose yourself."
L.AUTOGOSSIP_CHAT_DESC = "Say in chat when a choice is remembered or forgotten."
L.AUTOGOSSIP_REMEMBERED = "Will choose \"%s\" at this NPC from now on. Hold the Pause key when talking to "
.. "them to choose yourself."
L.AUTOGOSSIP_NO_HEARTHSTONE = "Setting your hearthstone is never chosen for you, so it isn't remembered."
L.AUTOGOSSIP_FORGOTTEN = "Forgot the choice for this NPC."
L.AUTOGOSSIP_CONFIRM_FORGOTTEN = "That option asks you to confirm, so it won't be chosen for you."
L.AUTOGOSSIP_FORGET_ALL = "Remembered Choices"
L.AUTOGOSSIP_FORGET_ALL_BUTTON = "Forget All"
L.AUTOGOSSIP_FORGET_ALL_DESC = "Forget every NPC option you asked to have chosen for you."
L.AUTOGOSSIP_FORGET_ALL_CONFIRM = "Forget every remembered NPC choice?"
L.AUTOGOSSIP_FORGOT_ALL = "Forgot all remembered NPC choices."
L.AUTOGOSSIP_NONE = "No NPC choices are remembered."
