local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.SETTINGSBACKUP_BINDS = "Key Bindings"
L.SETTINGSBACKUP_MACROS = "Macros"
L.SETTINGSBACKUP_CHAT = "Chat Windows"
L.SETTINGSBACKUP_ALL = "Everything"
L.SETTINGSBACKUP_SAVE = "Save a Backup Now"
L.SETTINGSBACKUP_SAVE_BUTTON = "Save"
L.SETTINGSBACKUP_SAVE_DESC = "Save this character's key bindings, macros (account and character) and chat windows (names, chat types, channels, font size and colour). The newest 10 backups are kept, for every character on the account."
L.SETTINGSBACKUP_RESTORE = "Restore a Backup"
L.SETTINGSBACKUP_RESTORE_BUTTON = "Restore..."
L.SETTINGSBACKUP_RESTORE_DESC = "Pick a backup, then everything or one part of it. Nothing is deleted: macros with the same name are updated and missing ones created, chat windows are set up again and missing ones opened, key bindings become the backup's."
L.SETTINGSBACKUP_DELETE = "Delete This Backup"
L.SETTINGSBACKUP_NONE = "No backups yet"
L.SETTINGSBACKUP_COMBAT = "Settings Backup: not in combat; try again afterwards."
L.SETTINGSBACKUP_SAVED = "Settings Backup: saved %d key bindings, %d macros and %d chat windows."
L.SETTINGSBACKUP_CONFIRM = "Restore %s from the backup %s?"
L.SETTINGSBACKUP_BINDS_DONE = "Settings Backup: %d key bindings restored."
L.SETTINGSBACKUP_MACROS_DONE = "Settings Backup: macros: %d updated, %d created, %d couldn't be (macro slots full?)."
L.SETTINGSBACKUP_CHAT_DONE = "Settings Backup: %d chat windows set up, %d opened."
L.SETTINGSBACKUP_SLASH_HELP = "/backup: save or restore key bindings, macros and chat windows; /backup save saves now."
