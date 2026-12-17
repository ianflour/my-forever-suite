local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.BESTQUESTREWARD_CORNER_DESC = "Which corner of the reward's icon the gold coin sits on."
L.BESTQUESTREWARD_CONFLICT_ARROW = "Upgrade Arrows puts its arrow in this corner of quest rewards "
.. "too, so the two overlap. Pick another corner for one of them."
