local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.AUTORELEASE_DELAY = "Delay"
L.AUTORELEASE_DELAY_DESC = "How long after dying to wait before releasing."
L.AUTORELEASE_NOW = "Right Away"
L.AUTORELEASE_KEY_DESC = "Hold this key while you're dead to stay where you fell."
L.AUTORELEASE_CHAT_DESC = "Say in chat when your spirit was released, or why it wasn't."
L.AUTORELEASE_RELEASED = "Released your spirit."
L.AUTORELEASE_SELF_RES = "Didn't release: you can resurrect yourself."
L.AUTORELEASE_RES_OFFER = "Didn't release: someone is resurrecting you."
L.SKIP_KEY = "Skip Key"
