local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.CHATFILTERS_SECTION_ADDON = "This Addon"
L.CHATFILTERS_ADDON = "My Forever Suite Messages"
L.CHATFILTERS_ADDON_DESC = "Hide everything My Forever Suite's modules say in chat by themselves, all at "
.. "once. Each module's own Chat Messages checkbox stays as you set it, for when this is off. "
.. "Replies to /mfs commands still show."
