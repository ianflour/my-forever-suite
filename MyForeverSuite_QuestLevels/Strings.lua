local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUESTLEVELS_COLOR = "Color by Difficulty"
L.QUESTLEVELS_COLOR_DESC = "Color the level gray through red by how it compares with yours, like "
.. "the quest log's colors."
