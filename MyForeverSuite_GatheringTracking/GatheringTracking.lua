local _, ns = ...
local ipairs, type, tostring, pcall = ipairs, type, tostring, pcall
local format = string.format
local C_Minimap, C_Timer = C_Minimap, C_Timer
local GetTime, UnitRace = GetTime, UnitRace
local L = ns.L
local HERBS = ns.Data.Spell("FIND_HERBS")
local MINERALS = ns.Data.Spell("FIND_MINERALS")
local TREASURE = ns.Data.Spell("FIND_TREASURE")
local OURS = { [HERBS] = true, [MINERALS] = true, [TREASURE] = true }
local SPELLS = {
both = { MINERALS, HERBS },
minerals = { MINERALS },
herbs = { HERBS },
}
local RETRY = 2
local FASTEST = 3
local module = ns.NewModule("GatheringTracking", L.GATHERINGTRACKING_DESC, {
enabled = false,
track = "both",
treasure = false,
reapply = true,
swap = false,
swapEvery = 10,
muteSwap = false,
saved = {},
announce = false,
chat = true,
})
module.presets = { developer = { options = { announce = true } } }
module.title = L.GATHERINGTRACKING_TITLE
module.category = "automation"
module.quickToggle = "gathering"
ns.Migrate(1, function(db)
local saved = db.modules or {}
local old = saved.GatherTracking
if not (old and type(old.swap) == "number") then
return
end
if old.swap >= FASTEST then
old.swapEvery = old.swap
end
old.swap = old.swap >= FASTEST
end)
local function severalChosen(db)
return db.track == "both" or db.treasure
end
module.options = {
{
key = "track",
name = L.GATHERINGTRACKING_TRACK,
description = L.GATHERINGTRACKING_TRACK_DESC,
choices = {
{ "both", L.GATHERINGTRACKING_TRACK_BOTH },
{ "minerals", L.GATHERINGTRACKING_TRACK_MINERALS },
{ "herbs", L.GATHERINGTRACKING_TRACK_HERBS },
},
},
{
key = "treasure",
name = L.GATHERINGTRACKING_TREASURE,
description = L.GATHERINGTRACKING_TREASURE_DESC,
added = "1.7.0",
shown = function()
local _, race = UnitRace("player")
return race == "Dwarf"
end,
},
{
key = "swap",
name = L.GATHERINGTRACKING_SWAP,
description = L.GATHERINGTRACKING_SWAP_DESC,
slider = "swapEvery",
changed = "0.9.0",
shown = severalChosen,
},
{
key = "swapEvery",
name = L.GATHERINGTRACKING_SWAP_EVERY_NAME,
description = L.GATHERINGTRACKING_SWAP_EVERY_DESC,
requires = "swap",
min = FASTEST, max = 30, step = 1,
format = ns.Text.Seconds,
},
{
key = "muteSwap",
name = L.GATHERINGTRACKING_MUTE_SWAP,
description = L.GATHERINGTRACKING_MUTE_SWAP_DESC,
requires = "swap",
added = "1.6.0",
shown = severalChosen,
},
{
key = "reapply",
name = L.GATHERINGTRACKING_REAPPLY,
description = L.GATHERINGTRACKING_REAPPLY_DESC,
},
{
key = "announce",
name = L.GATHERINGTRACKING_ANNOUNCE,
description = L.GATHERINGTRACKING_ANNOUNCE_DESC,
requires = "reapply",
added = "1.6.0",
},
ns.ChatOption(L.GATHERINGTRACKING_CHAT_DESC),
}
module.options[#module.options].name = L.GATHERINGTRACKING_CHAT
local function scan()
local index, ours, any, active = {}, nil, false, nil
ns.MinimapPins.EachTracking(function(info, i)
local spellID = info.spellID
local spell = spellID and spellID > 0
if spell then
index[spellID] = i
end
if info.active and (info.type == "spell" or spell) then
any = true
active = spell and spellID or active
if OURS[spellID] then
ours = spellID
end
end
end)
return index, ours, any, active
end
local function busy()
return ns.Units.PlayerBusy() ~= nil
end
local blocked = false
local last
local lastOther
local turnedOn
local function track(i)
local ok, err = pcall(C_Minimap.SetTracking, i, true)
if not ok and not blocked then
blocked = true
module:Print(format(L.GATHERINGTRACKING_FAILED, tostring(err)))
end
end
local function confirm(index, ours)
if not (turnedOn and ours == turnedOn) then
return
end
turnedOn = nil
if module.db.announce then
local info = C_Minimap.GetTrackingInfo(index[ours])
local name = type(info) == "table" and info.name
if ns.IsText(name) then
ns.Print(format(L.GATHERINGTRACKING_ANNOUNCED, name))
end
end
end
local want = false
local timer = ns.Frames.Timer(module)
local deadline = 0
local WATCH = 12
local switch = false
local function chosenSpells()
local spells = {}
for _, spellID in ipairs(SPELLS[module.db.track] or SPELLS.both) do
spells[#spells + 1] = spellID
end
if module.db.treasure then
spells[#spells + 1] = TREASURE
end
return spells
end
local function chosen(spells, spellID)
for _, id in ipairs(spells) do
if id == spellID then
return true
end
end
return false
end
local function reapply()
if not (want and (module.db.reapply or switch)) or blocked then
want, switch = false, false
return
end
if busy() then
deadline = GetTime() + WATCH
timer:Start(RETRY, reapply)
return
end
local index, ours, any, active = scan()
confirm(index, active)
local spells = chosenSpells()
if (not any and module.db.reapply) or (switch and ours and not chosen(spells, ours)) then
local first = not switch and lastOther and index[lastOther] and lastOther or nil
for _, spellID in ipairs(first and {} or spells) do
if index[spellID] then
if spellID == last then
first = spellID
break
end
first = first or spellID
end
end
if first then
turnedOn = first
track(index[first])
end
end
switch = false
if module.db.reapply and GetTime() < deadline then
timer:Start(RETRY, reapply)
else
want = false
end
end
local function request()
want = true
deadline = GetTime() + WATCH
if not timer:IsPending() then
timer:Start(1, reapply)
end
end
local ticker
local SFX = "Sound_EnableSFX"
local function swap()
if blocked or busy() then
return
end
local index, ours = scan()
local spells, other = chosenSpells(), nil
for at, spellID in ipairs(spells) do
if spellID == ours then
for step = 1, #spells - 1 do
local nextID = spells[(at + step - 1) % #spells + 1]
if index[nextID] then
other = nextID
break
end
end
break
end
end
if other then
local mute = module.db.muteSwap
if mute then
ns.CVars.Set(module.db.saved, SFX, "0")
end
track(index[other])
if mute then
ns.CVars.Restore(module.db.saved, SFX)
end
end
end
local function stopSwapping()
if ticker then
ticker:Cancel()
ticker = nil
end
end
local function startSwapping()
stopSwapping()
if module.db.swap and not blocked then
ticker = C_Timer.NewTicker(module.db.swapEvery, swap)
end
end
local function onTrackingChanged()
local index, ours, _, active = scan()
last = ours or last
if ours then
lastOther = nil
elseif active then
lastOther = active
end
confirm(index, active)
end
-- The game names the pack that ran the call (MyForeverSuite_GatheringTracking), not the core.
local function onBlocked(_, addon, action)
if ns.IsText(addon) and addon:find("^MyForeverSuite") and ns.IsText(action) and action:find("SetTracking", 1, true)
and not blocked then
blocked = true
stopSwapping()
module:Print(L.GATHERINGTRACKING_BLOCKED)
end
end
module.internal = module.internal or {}
module.internal.onBlocked = onBlocked
module.internal.IsBlocked = function() return blocked end
local REAPPLY_EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }
function module:OnEnable()
for _, event in ipairs(REAPPLY_EVENTS) do
self:On(event, request)
end
self:On("MINIMAP_UPDATE_TRACKING", onTrackingChanged)
self:On("ADDON_ACTION_BLOCKED", onBlocked)
self:On("ADDON_ACTION_FORBIDDEN", onBlocked)
ns.CVars.RestoreAll(self.db.saved)
onTrackingChanged()
startSwapping()
request()
end
function module:OnDisable()
stopSwapping()
ns.CVars.RestoreAll(self.db.saved)
end
ns.CVars.Track(module)
function module:OnOptionChanged(key)
if key == "swap" or key == "swapEvery" then
startSwapping()
elseif key == "reapply" and self.db.reapply then
request()
elseif key == "track" or key == "treasure" then
switch = true
request()
end
end
