local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.QUICKFIX_RUN = "Fix"
L.QUICKFIX_DONE = "Quick Fix: %s done."
L.QUICKFIX_FAILED = "Quick Fix: %s isn't available on this client."
L.QUICKFIX_SLASH_HELP = "/fix: menu of quick fixes; /fix camera, graphics, windows, cursor, combatlog or chat runs one."
L.QUICKFIX_CAMERA = "Stuck Camera"
L.QUICKFIX_CAMERA_DESC = "Stops a stuck right-click mouse look and puts the camera back behind your character."
L.QUICKFIX_GRAPHICS = "Missing Textures"
L.QUICKFIX_GRAPHICS_DESC = "Restarts the graphics engine when models or textures turn invisible, green or white. The screen goes black for a moment."
L.QUICKFIX_WINDOWS = "Stuck Windows"
L.QUICKFIX_WINDOWS_DESC = "Closes every open window, including a vendor, loot, trade or quest window that won't close."
L.QUICKFIX_CURSOR = "Stuck Cursor"
L.QUICKFIX_CURSOR_DESC = "Drops an item stuck on the cursor back where it came from and cancels a stuck targeting circle."
L.QUICKFIX_COMBATLOG = "Frozen Combat Log"
L.QUICKFIX_COMBATLOG_DESC = "Clears the combat log so it starts again. Damage meters and Danger Alerts read it too."
L.QUICKFIX_CHAT = "Reset Chat Windows"
L.QUICKFIX_CHAT_DESC = "Puts the chat windows back to the game's default: General and Combat Log, in their default place. Your own tabs and their settings are removed; Settings Backup can save and restore them."
L.QUICKFIX_CHAT_CONFIRM = "Reset all chat windows to the game's default? Your own chat tabs and their settings are removed."
