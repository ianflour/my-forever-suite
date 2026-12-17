local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.HIDEELITEBORDER_FRAME_DESC = "Hide the elite or rare dragon on this frame."
L.HIDEELITEBORDER_PLAYER = "Player"
L.HIDEELITEBORDER_TARGET = "Target"
L.HIDEELITEBORDER_TOT = "Target of Target"
L.HIDEELITEBORDER_FOCUS = "Focus"
L.HIDEELITEBORDER_FOCUSTOT = "Focus Target"
L.HIDEELITEBORDER_BOSS = "Boss Frames"
