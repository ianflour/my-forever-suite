local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.SKIPCINEMATICS_SKIP = "Skip"
L.SKIPCINEMATICS_SKIP_DESC = "Which cinematics and movies to skip. Seen ones count across all your "
.. "characters."
L.SKIPCINEMATICS_SKIP_SEEN = "Only Seen"
L.SKIPCINEMATICS_SKIP_ALL = "All"
L.SKIPCINEMATICS_KEY = "Watch Key"
L.SKIPCINEMATICS_KEY_DESC = "Hold this key as a cinematic or movie starts to let it play."
L.SKIPCINEMATICS_NOASK = "Skip Without Asking"
L.SKIPCINEMATICS_NOASK_DESC = "When you press Escape (or Space in a movie) to skip what's playing, "
.. "skip it at once, without the game asking if you're sure."
L.SKIPCINEMATICS_CHAT_DESC = "Say in chat when a cinematic or movie is skipped."
L.SKIPCINEMATICS_SKIPPED_CINEMATIC = "Skipped a cinematic."
L.SKIPCINEMATICS_SKIPPED_MOVIE = "Skipped a movie."
L.SKIPCINEMATICS_RESET = "Seen Cinematics"
L.SKIPCINEMATICS_RESET_BUTTON = "Clear"
L.SKIPCINEMATICS_RESET_DESC = "Forget which cinematics and movies you've seen, so each plays once "
.. "more."
L.SKIPCINEMATICS_RESET_CONFIRM = "Forget which cinematics and movies you've seen?"
L.SKIPCINEMATICS_RESET_DONE = "Seen cinematics cleared."
L.SKIPCINEMATICS_PRINT = "Print Cinematic Keys"
L.SKIPCINEMATICS_PRINT_DESC = "Print each cinematic's or movie's key in chat as it starts, with "
.. "whether it was seen and skipped."
L.SKIPCINEMATICS_PRINT_LINE = "Cinematic %s: seen=%s skip=%s"
