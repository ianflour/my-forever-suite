local _, ns = ...
local format, tostring, select = string.format, tostring, select
local StopCinematic = StopCinematic
local C_Map, GetSubZoneText, GetInstanceInfo = C_Map, GetSubZoneText, GetInstanceInfo
local L = ns.L
local module = ns.NewModule("SkipCinematics", L.SKIPCINEMATICS_DESC, {
enabled = false,
skip = "seen",
watchKey = "shift",
noAsk = false,
chat = true,
printKeys = false,
seen = { movies = {}, cinematics = {} },
})
module.title = L.SKIPCINEMATICS_TITLE
module.category = "automation"
module.quickToggle = "npcs"
module.presets = { developer = { enabled = true } }
ns.Migrate(1, function(db)
local saved = db.modules or {}
ns.Keys.MigrateShift(saved, "SkipCinematics", "shiftWatches", "watchKey")
end)
module.options = {
{
key = "skip",
name = L.SKIPCINEMATICS_SKIP,
description = L.SKIPCINEMATICS_SKIP_DESC,
choices = {
{ "seen", L.SKIPCINEMATICS_SKIP_SEEN },
{ "all", L.SKIPCINEMATICS_SKIP_ALL },
},
},
ns.Keys.Option("watchKey", L.SKIPCINEMATICS_KEY, L.SKIPCINEMATICS_KEY_DESC, nil, "0.9.0"),
{ key = "noAsk", name = L.SKIPCINEMATICS_NOASK, description = L.SKIPCINEMATICS_NOASK_DESC, added = "1.10.0" },
ns.ChatOption(L.SKIPCINEMATICS_CHAT_DESC),
{
key = "printKeys",
name = L.SKIPCINEMATICS_PRINT,
description = L.SKIPCINEMATICS_PRINT_DESC,
debug = true,
section = L.DEBUG_SECTION_LOGGING,
},
}
local function forgetSeen()
module.db.seen = { movies = {}, cinematics = {} }
ns.Print(L.SKIPCINEMATICS_RESET_DONE)
end
module.actions = {
{
name = L.SKIPCINEMATICS_RESET,
button = L.SKIPCINEMATICS_RESET_BUTTON,
description = L.SKIPCINEMATICS_RESET_DESC,
confirm = L.SKIPCINEMATICS_RESET_CONFIRM,
fn = forgetSeen,
},
}
local function cinematicKey()
local map = C_Map.GetBestMapForUnit("player")
if not map then
map = "i" .. tostring(select(8, GetInstanceInfo()))
end
return format("%s:%s", tostring(map), GetSubZoneText() or "")
end
local function shouldSkip(list, key)
local skip
if ns.Keys.IsDown(module.db.watchKey) then
skip = false
else
skip = module.db.skip == "all" or list[key] == true
end
if module.db.printKeys then
ns.Print(format(L.SKIPCINEMATICS_PRINT_LINE, tostring(key), tostring(list[key] == true),
tostring(skip)))
end
if not skip then
list[key] = true
end
return skip
end
local movieFrame
local function onPlayMovie(frame, movieID)
if not movieID or frame.movieID ~= movieID then
return
end
movieFrame = frame
if shouldSkip(module.db.seen.movies, movieID) then
frame:FinishMovie()
module:Print(L.SKIPCINEMATICS_SKIPPED_MOVIE)
end
end
local stopTimer = ns.Frames.Timer(module)
local cancellable = false
local function onCinematicEvent(_, event, canBeCancelled)
if event == "CINEMATIC_STOP" then
cancellable = false
end
if event ~= "CINEMATIC_START" then
return
end
cancellable = canBeCancelled and true or false
if not canBeCancelled then
return
end
if shouldSkip(module.db.seen.cinematics, cinematicKey()) then
stopTimer:Start(0, StopCinematic)
module:Print(L.SKIPCINEMATICS_SKIPPED_CINEMATIC)
end
end
local askTimer = ns.Frames.Timer(module)
local function onCinematicDialog()
if not (module.db.noAsk and cancellable) then
return
end
askTimer:Start(0, function()
if cancellable then
StopCinematic()
end
end)
end
local function onMovieDialog()
if not module.db.noAsk then
return
end
askTimer:Start(0, function()
if movieFrame and movieFrame.movieID then
movieFrame:FinishMovie()
end
end)
end
function module:OnEnable()
self:Hook(MovieFrame, "PlayMovie", onPlayMovie)
self:HookScript(CinematicFrame, "OnEvent", onCinematicEvent)
self:HookScript(CinematicFrame.closeDialog, "OnShow", onCinematicDialog)
self:HookScript(MovieFrame.CloseDialog, "OnShow", onMovieDialog)
end
function module:OnDisable()
cancellable = false
end
